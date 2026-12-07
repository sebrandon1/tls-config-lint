#!/usr/bin/env bash
# config.sh - Config file parser (pure bash, no yq dependency)

set -euo pipefail

# Known config keys for typo detection
_VALID_KEYS="severity-threshold languages exclude-dirs exclude-patterns exceptions severity-overrides extra-patterns baseline changed-files-only base-ref head-ref"

_warn_unknown_key() {
	local key="$1"
	local best="" best_len=0
	for valid in $_VALID_KEYS; do
		# Find longest common prefix length
		local i=0 len=${#key}
		[[ ${#valid} -lt $len ]] && len=${#valid}
		while [[ $i -lt $len ]] && [[ "${key:$i:1}" == "${valid:$i:1}" ]]; do
			i=$((i + 1))
		done
		if [[ $i -gt $best_len ]]; then
			best_len=$i
			best="$valid"
		fi
	done
	if [[ $best_len -ge 3 ]]; then
		log_warning "Unknown config key '$key' — did you mean '$best'?"
	else
		log_warning "Unknown config key '$key' (valid keys: $_VALID_KEYS)"
	fi
}

_flush_extra_pattern() {
	if [[ "${extra_pattern_active:-false}" != "true" ]]; then
		return 0
	fi
	if [[ -z "${extra_pattern_id:-}" || -z "${extra_pattern_severity:-}" || -z "${extra_pattern_name:-}" || -z "${extra_pattern_description:-}" || -z "${extra_pattern_regex:-}" ]]; then
		log_error "Invalid extra-patterns entry: id, severity, name, description, and regex are required"
		CFG_EXTRA_PATTERNS_ERROR=true
	else
		if [[ -n "$CFG_EXTRA_PATTERNS" ]]; then
			CFG_EXTRA_PATTERNS+=$'\n'
		fi
		CFG_EXTRA_PATTERNS+="$extra_pattern_id"$'\t'"$extra_pattern_severity"$'\t'"$extra_pattern_name"$'\t'"$extra_pattern_description"$'\t'"$extra_pattern_regex"$'\t'"${extra_pattern_languages:-}"
	fi
	extra_pattern_active=false
	extra_pattern_id=""
	extra_pattern_severity=""
	extra_pattern_name=""
	extra_pattern_description=""
	extra_pattern_regex=""
	extra_pattern_languages=""
}

# Remove a trailing comment from a scalar value without cutting inside quotes.
# A quoted value keeps its contents (including '#'); anything after the closing
# quote is ignored.
_strip_inline_comment() {
	local value="$1"
	local trimmed="${value#"${value%%[![:space:]]*}"}"

	if [[ "$trimmed" == \[* ]]; then
		# Inline list: keep everything through the closing bracket so a '#'
		# inside a quoted item survives; trailing comments are dropped here.
		local inside="${trimmed#\[}"
		echo "[${inside%%]*}]"
		return 0
	fi
	if [[ "$trimmed" == \"* || "$trimmed" == \'* ]]; then
		local quote="${trimmed:0:1}"
		local rest="${trimmed:1}"
		echo "${rest%%"$quote"*}"
		return 0
	fi
	echo "${value%%#*}"
}

# Append a trimmed item to a comma-separated config list.
_append_list_value() {
	local key="$1"
	local value="$2"
	value="${value#"${value%%[![:space:]]*}"}"
	value="${value%"${value##*[![:space:]]}"}"
	[[ -n "$value" ]] || return 0

	local var
	case "$key" in
		languages) var="CFG_LANGUAGES" ;;
		exclude-dirs) var="CFG_EXCLUDE_DIRS" ;;
		exclude-patterns) var="CFG_EXCLUDE_PATTERNS" ;;
		exceptions) var="CFG_EXCEPTIONS" ;;
		severity-overrides) var="CFG_SEVERITY_OVERRIDES" ;;
		*) return 0 ;;
	esac

	if [[ -n "${!var}" ]]; then
		printf -v "$var" '%s,%s' "${!var}" "$value"
	else
		printf -v "$var" '%s' "$value"
	fi
}

# Parse the inline list form ("[a, b, c]") into the same accumulation as "- a".
_parse_inline_list() {
	local key="$1"
	local value="$2"
	local item
	local items=()
	value="${value#[}"
	value="${value%]}"
	IFS=',' read -ra items <<<"$value"
	for item in "${items[@]+"${items[@]}"}"; do
		_append_list_value "$key" "$(_strip_inline_comment "$item")"
	done
}

_clean_extra_pattern_value() {
	local value
	value=$(_strip_inline_comment "$1")
	value="${value%"${value##*[![:space:]]}"}"
	echo "$value"
}

# Parse .tls-config-lint.yml config file
# Sets global variables: CFG_SEVERITY_THRESHOLD, CFG_LANGUAGES, CFG_EXCLUDE_DIRS,
# CFG_EXCLUDE_PATTERNS, CFG_EXCEPTIONS, CFG_SEVERITY_OVERRIDES
parse_config_file() {
	local config_file="$1"

	# Initialize config defaults (empty = not set in config)
	CFG_SEVERITY_THRESHOLD=""
	CFG_LANGUAGES=""
	CFG_EXCLUDE_DIRS=""
	CFG_EXCLUDE_PATTERNS=""
	CFG_EXCEPTIONS=""
	CFG_SEVERITY_OVERRIDES=""
	CFG_EXTRA_PATTERNS=""
	CFG_EXTRA_PATTERNS_ERROR=false
	CFG_BASELINE=""
	CFG_CHANGED_FILES_ONLY=""
	CFG_BASE_REF=""
	CFG_HEAD_REF=""

	if [[ ! -f "$config_file" ]]; then
		log_debug "No config file found at $config_file"
		CONFIG_FILE_USED=""
		return 0
	fi

	# shellcheck disable=SC2034  # Used by summary.sh
	CONFIG_FILE_USED="$config_file"
	log_msg "Reading config from $config_file"

	local current_key=""
	local extra_pattern_active=false extra_pattern_id="" extra_pattern_severity=""
	local extra_pattern_name="" extra_pattern_description="" extra_pattern_regex="" extra_pattern_languages=""
	while IFS= read -r line || [[ -n "$line" ]]; do
		# Skip comments and empty lines
		[[ "$line" =~ ^[[:space:]]*# ]] && continue
		[[ -z "${line// /}" ]] && continue

		# Parse the supported list-of-maps subset under extra-patterns.
		if [[ "$current_key" == "extra-patterns" ]]; then
			if [[ "$line" =~ ^[[:space:]]*-[[:space:]]+(.*) ]]; then
				_flush_extra_pattern
				local extra_item="${BASH_REMATCH[1]}"
				if [[ "$extra_item" =~ ^id:[[:space:]]*(.*) ]]; then
					extra_pattern_id=$(_clean_extra_pattern_value "${BASH_REMATCH[1]}")
					extra_pattern_active=true
				else
					log_error "Invalid extra-patterns entry: each list item must start with id"
					CFG_EXTRA_PATTERNS_ERROR=true
				fi
				continue
			fi
			if [[ "$line" =~ ^[[:space:]]+([a-z-]+):[[:space:]]*(.*) ]]; then
				local extra_field="${BASH_REMATCH[1]}"
				local extra_value
				extra_value=$(_clean_extra_pattern_value "${BASH_REMATCH[2]}")
				case "$extra_field" in
					id) extra_pattern_id="$extra_value" ;;
					severity) extra_pattern_severity="$extra_value" ;;
					name) extra_pattern_name="$extra_value" ;;
					description) extra_pattern_description="$extra_value" ;;
					regex) extra_pattern_regex="$extra_value" ;;
					languages)
						extra_value="${extra_value#[}"
						extra_value="${extra_value%]}"
						extra_pattern_languages="${extra_value// /}"
						;;
					*)
						log_error "Unknown extra-patterns field '$extra_field'"
						CFG_EXTRA_PATTERNS_ERROR=true
						;;
				esac
				continue
			fi
			if [[ ! "$line" =~ ^[[:space:]] ]]; then
				_flush_extra_pattern
			fi
		fi

		# Detect list items (lines starting with "  - ")
		if [[ "$line" =~ ^[[:space:]]*-[[:space:]]+(.*) ]]; then
			local value
			value=$(_strip_inline_comment "${BASH_REMATCH[1]}")
			_append_list_value "$current_key" "$value"
			continue
		fi

		# Detect key: value pairs
		if [[ "$line" =~ ^([a-z-]+):[[:space:]]*(.*) ]]; then
			current_key="${BASH_REMATCH[1]}"
			local value
			value=$(_strip_inline_comment "${BASH_REMATCH[2]}")
			# Trim trailing whitespace
			value="${value%"${value##*[![:space:]]}"}"

			case "$current_key" in
				severity-threshold)
					if [[ -n "$value" ]]; then
						CFG_SEVERITY_THRESHOLD="$value"
					fi
					;;
				extra-patterns)
					# Map entries are parsed above; retain this key as the nested context.
					;;
				baseline)
					CFG_BASELINE="$value"
					;;
				changed-files-only)
					CFG_CHANGED_FILES_ONLY="$value"
					;;
				base-ref)
					CFG_BASE_REF="$value"
					;;
				head-ref)
					CFG_HEAD_REF="$value"
					;;
				languages | exclude-dirs | exclude-patterns | exceptions | severity-overrides)
					# Same-line value: an inline list ("[a, b]") or a single item.
					if [[ "$value" == \[*\] ]]; then
						_parse_inline_list "$current_key" "$value"
					elif [[ -n "$value" ]]; then
						_append_list_value "$current_key" "$value"
					fi
					;;
				*)
					_warn_unknown_key "$current_key"
					current_key=""
					;;
			esac
		fi
	done <"$config_file"
	_flush_extra_pattern
}

# Resolve one setting: provided input > config file value > documented default.
resolve_setting() {
	if [[ -n "$1" ]]; then
		echo "$1"
	elif [[ -n "$2" ]]; then
		echo "$2"
	else
		echo "$3"
	fi
}

# Merge inputs with config file values
# Precedence: action inputs > config file > defaults
merge_config() {
	# Empty means "not provided": the runner always exports INPUT_* for a
	# composite action, so an input's documented default is resolved below.
	local input_severity="${INPUT_SEVERITY_THRESHOLD:-}"
	local input_languages="${INPUT_LANGUAGES:-}"
	local input_exclude_dirs="${INPUT_EXCLUDE_DIRS:-}"
	local input_exclude_patterns="${INPUT_EXCLUDE_PATTERNS:-}"
	local input_config_file="${INPUT_CONFIG_FILE:-.tls-config-lint.yml}"
	local input_scan_path="${INPUT_SCAN_PATH:-.}"
	local input_fail_on_findings="${INPUT_FAIL_ON_FINDINGS:-true}"
	local input_sarif_output="${INPUT_SARIF_OUTPUT:-}"
	local input_report_output="${INPUT_REPORT_OUTPUT:-}"
	local input_baseline="${INPUT_BASELINE:-}"
	local input_changed_files_only="${INPUT_CHANGED_FILES_ONLY:-}"
	local input_base_ref="${INPUT_BASE_REF:-}"
	local input_head_ref="${INPUT_HEAD_REF:-}"

	# Parse config file
	parse_config_file "$input_config_file"

	SEVERITY_THRESHOLD=$(resolve_setting "$input_severity" "${CFG_SEVERITY_THRESHOLD:-}" "high")
	LANGUAGES=$(resolve_setting "$input_languages" "${CFG_LANGUAGES:-}" "auto")

	# Merge exclude dirs (union of input + config)
	EXCLUDE_DIRS=""
	if [[ -n "$input_exclude_dirs" ]] && [[ -n "$CFG_EXCLUDE_DIRS" ]]; then
		EXCLUDE_DIRS="$input_exclude_dirs,$CFG_EXCLUDE_DIRS"
	elif [[ -n "$input_exclude_dirs" ]]; then
		EXCLUDE_DIRS="$input_exclude_dirs"
	elif [[ -n "$CFG_EXCLUDE_DIRS" ]]; then
		EXCLUDE_DIRS="$CFG_EXCLUDE_DIRS"
	fi

	# Merge exclude patterns (union of input + config)
	EXCLUDE_PATTERNS=""
	if [[ -n "$input_exclude_patterns" ]] && [[ -n "$CFG_EXCLUDE_PATTERNS" ]]; then
		EXCLUDE_PATTERNS="$input_exclude_patterns,$CFG_EXCLUDE_PATTERNS"
	elif [[ -n "$input_exclude_patterns" ]]; then
		EXCLUDE_PATTERNS="$input_exclude_patterns"
	elif [[ -n "$CFG_EXCLUDE_PATTERNS" ]]; then
		EXCLUDE_PATTERNS="$CFG_EXCLUDE_PATTERNS"
	fi

	SCAN_PATH="$input_scan_path"
	FAIL_ON_FINDINGS="$input_fail_on_findings"
	SARIF_OUTPUT="$input_sarif_output"
	REPORT_OUTPUT="$input_report_output"
	if [[ -n "$input_baseline" ]]; then
		BASELINE="$input_baseline"
	else
		BASELINE="${CFG_BASELINE:-}"
	fi
	CHANGED_FILES_ONLY=$(resolve_setting "$input_changed_files_only" "${CFG_CHANGED_FILES_ONLY:-}" "false")
	BASE_REF=$(resolve_setting "$input_base_ref" "${CFG_BASE_REF:-}" "HEAD~1")
	HEAD_REF=$(resolve_setting "$input_head_ref" "${CFG_HEAD_REF:-}" "HEAD")
	EXCEPTIONS="${CFG_EXCEPTIONS:-}"
	SEVERITY_OVERRIDES="${CFG_SEVERITY_OVERRIDES:-}"
	EXTRA_PATTERNS="${CFG_EXTRA_PATTERNS:-}"

	# Export for use in other scripts
	export SEVERITY_THRESHOLD LANGUAGES EXCLUDE_DIRS EXCLUDE_PATTERNS
	export SCAN_PATH FAIL_ON_FINDINGS SARIF_OUTPUT REPORT_OUTPUT BASELINE
	export CHANGED_FILES_ONLY BASE_REF HEAD_REF
	export EXCEPTIONS SEVERITY_OVERRIDES EXTRA_PATTERNS

	# Validate merged configuration
	validate_config
}

# Validate configuration values
validate_config() {
	local valid=true

	# Validate severity-threshold
	case "$(normalize_severity "$SEVERITY_THRESHOLD")" in
		critical | high | medium | info) ;;
		*)
			log_error "Invalid severity-threshold: '$SEVERITY_THRESHOLD' (must be critical, high, medium, or info)"
			valid=false
			;;
	esac

	# Validate languages
	if [[ "$LANGUAGES" != "auto" ]]; then
		IFS=',' read -ra lang_list <<<"$LANGUAGES"
		local invalid_langs=()
		for lang in "${lang_list[@]}"; do
			lang="${lang// /}"
			case "$lang" in
				go | python | nodejs | cpp | java | rust | ruby | php | csharp | kotlin) ;;
				*)
					invalid_langs+=("$lang")
					;;
			esac
		done
		if [[ ${#invalid_langs[@]} -gt 0 ]]; then
			log_error "Invalid language(s): ${invalid_langs[*]} (supported: go, python, nodejs, cpp, java, rust, ruby, php, csharp, kotlin)"
			valid=false
		fi
	fi

	# Validate fail-on-findings
	case "$FAIL_ON_FINDINGS" in
		true | false) ;;
		*)
			log_error "Invalid fail-on-findings: '$FAIL_ON_FINDINGS' (must be true or false)"
			valid=false
			;;
	esac

	# Validate incremental scan settings
	case "$CHANGED_FILES_ONLY" in
		true | false) ;;
		*)
			log_error "Invalid changed-files-only: '$CHANGED_FILES_ONLY' (must be true or false)"
			valid=false
			;;
	esac
	if [[ "$CHANGED_FILES_ONLY" == "true" ]]; then
		if [[ -z "$BASE_REF" || -z "$HEAD_REF" ]]; then
			log_error "base-ref and head-ref are required when changed-files-only is true"
			valid=false
		fi
	fi

	# Validate severity-overrides
	if [[ -n "${SEVERITY_OVERRIDES:-}" ]]; then
		IFS=',' read -ra ovr_list <<<"$SEVERITY_OVERRIDES"
		for ovr in "${ovr_list[@]}"; do
			ovr="${ovr// /}"
			local ovr_sev="${ovr#*:}"
			case "$(normalize_severity "$ovr_sev")" in
				critical | high | medium | info) ;;
				*)
					log_error "Invalid severity in severity-overrides: '$ovr' (severity must be critical, high, medium, or info)"
					valid=false
					;;
			esac
		done
	fi

	# Validate custom pattern records and their language scope.
	if [[ "${CFG_EXTRA_PATTERNS_ERROR:-false}" == "true" ]]; then
		valid=false
	fi
	local seen_custom_ids=""
	while IFS=$'\t' read -r custom_id custom_severity custom_name custom_description custom_regex custom_languages; do
		[[ -z "$custom_id" ]] && continue
		if [[ ! "$custom_id" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
			log_error "Invalid extra-patterns id '$custom_id' (use letters, numbers, '.', '_' or '-')"
			valid=false
		fi
		if [[ ",$seen_custom_ids," == *",$custom_id,"* ]]; then
			log_error "Duplicate extra-patterns id: '$custom_id'"
			valid=false
		fi
		seen_custom_ids="${seen_custom_ids:+$seen_custom_ids,}$custom_id"
		case "$(normalize_severity "$custom_severity")" in
			critical | high | medium | info) ;;
			*)
				log_error "Invalid severity for extra pattern '$custom_id': '$custom_severity'"
				valid=false
				;;
		esac
		if [[ "$custom_id$custom_name$custom_description$custom_regex$custom_languages" == *$'\t'* ]]; then
			log_error "Extra pattern '$custom_id' contains an unsupported tab character"
			valid=false
		fi
		if [[ "$custom_regex" == *"|"* || "$custom_regex" == *$'\n'* ]]; then
			log_error "Extra pattern '$custom_id' regex cannot contain pipe or newline characters"
			valid=false
		fi
		if [[ -n "$custom_languages" ]]; then
			IFS=',' read -ra custom_lang_list <<<"$custom_languages"
			for custom_lang in "${custom_lang_list[@]}"; do
				case "$custom_lang" in
					go | python | nodejs | cpp | java | rust | ruby | php | csharp | kotlin) ;;
					*)
						log_error "Unsupported language '$custom_lang' for extra pattern '$custom_id'"
						valid=false
						;;
				esac
			done
		fi
	done <<<"${EXTRA_PATTERNS:-}"

	# Validate report-output extension
	if [[ -n "${REPORT_OUTPUT:-}" ]]; then
		case "$REPORT_OUTPUT" in
			*.json | *.csv) ;;
			*)
				log_error "Invalid report-output: '$REPORT_OUTPUT' (must have .json or .csv extension)"
				valid=false
				;;
		esac
	fi

	# Validate scan-path exists and stays inside the containment root.
	# Resolve symlinks and reject anything that escapes the repository: a
	# symlink pointing inside the root is fine, one pointing outside is not.
	# Containment root: GITHUB_WORKSPACE when set, else the git repository
	# root, else the current working directory (never the scan path's own
	# parent, which would make an absolute path trivially "inside").
	if [[ ! -d "$SCAN_PATH" ]]; then
		log_error "Scan path does not exist: '$SCAN_PATH'"
		valid=false
	else
		local scan_real containment_root root_real
		if command -v realpath >/dev/null 2>&1; then
			scan_real=$(realpath "$SCAN_PATH" 2>/dev/null) || scan_real=""
		else
			# macOS bash 3.2 has no realpath builtin; cd+pwd -P resolves symlinks.
			scan_real=$(cd "$SCAN_PATH" 2>/dev/null && pwd -P) || scan_real=""
		fi
		containment_root="${GITHUB_WORKSPACE:-}"
		if [[ -z "$containment_root" || ! -d "$containment_root" ]]; then
			containment_root=$(git rev-parse --show-toplevel 2>/dev/null) || containment_root=""
		fi
		if [[ -z "$containment_root" ]]; then
			containment_root="$(pwd -P)"
		fi
		root_real=$(cd "$containment_root" 2>/dev/null && pwd -P) || root_real="$containment_root"
		root_real="${root_real%/}"
		case "$scan_real" in
			"$root_real" | "$root_real"/*) ;;
			*)
				log_error "Scan path escapes repository root: '$SCAN_PATH' resolves to '$scan_real', outside '$root_real'"
				valid=false
				;;
		esac
	fi

	# Validate baseline path when configured
	if [[ -n "$BASELINE" && ! -f "$BASELINE" ]]; then
		log_error "Baseline file does not exist: '$BASELINE'"
		valid=false
	fi

	if [[ "$valid" != "true" ]]; then
		return 1
	fi
}
