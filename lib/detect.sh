#!/usr/bin/env bash
# detect.sh - Language auto-detection

set -euo pipefail

# Detect languages present in the scan path
# Returns comma-separated list of detected languages
detect_languages() {
	local scan_path="$1"
	local detected=()
	local found=" "
	local lang marker file ext
	local has_unsupported_swift=false

	# Build the find -name expression and the marker checks from the registry.
	local exts=()
	local markers=()
	local name_expr=()
	for lang in "${SUPPORTED_LANGUAGES[@]}"; do
		IFS=' ' read -ra exts <<<"$(lang_extensions "$lang")"
		for ext in "${exts[@]+"${exts[@]}"}"; do
			if [[ ${#name_expr[@]} -gt 0 ]]; then
				name_expr+=(-o)
			fi
			name_expr+=(-name "*.$ext")
		done
	done
	# Swift is recognised only to tell the user it is not scanned.
	name_expr+=(-o -name '*.swift')

	# Check marker files without walking the scan path. A marker may be a glob
	# (for example *.csproj); glob markers use compgen, exact ones use -f.
	for lang in "${SUPPORTED_LANGUAGES[@]}"; do
		IFS=' ' read -ra markers <<<"$(lang_markers "$lang")"
		for marker in "${markers[@]+"${markers[@]}"}"; do
			if [[ "$marker" == *'*'* ]]; then
				if compgen -G "$scan_path/$marker" >/dev/null; then
					found="$found$lang "
				fi
			elif [[ -f "$scan_path/$marker" ]]; then
				found="$found$lang "
			fi
		done
	done

	# Fast path: the depth-3 walk below covers most repos without walking their
	# whole tree. If it finds nothing, a second unbounded walk looks deeper.
	# Both passes prune build and dependency directories so their contents never
	# count as detected source.
	local pass find_expr
	local prune_expr=(-mindepth 1 \( -name vendor -o -name .git -o -name node_modules -o -name testdata
		-o -name target -o -name build -o -name venv -o -name .venv
		-o -name __pycache__ -o -name .gradle -o -name .cargo \) -prune -o)
	for pass in fast full; do
		if [[ "$pass" == "fast" ]]; then
			find_expr=(-maxdepth 3 "${prune_expr[@]}")
		else
			find_expr=("${prune_expr[@]}")
		fi

		while IFS= read -r -d '' file; do
			if [[ "$file" == *.swift ]]; then
				has_unsupported_swift=true
				continue
			fi
			ext="${file##*.}"
			lang=$(lang_for_extension "$ext") || continue
			if [[ "$found" != *" $lang "* ]]; then
				found="$found$lang "
			fi
		done < <(find "$scan_path" "${find_expr[@]+"${find_expr[@]}"}" -type f \( \
			"${name_expr[@]}" \) -print0 2>/dev/null)

		# A supported language found by the fast path (marker or shallow file)
		# makes the unbounded walk unnecessary.
		if [[ "$pass" == "fast" && "$found" != " " ]]; then
			break
		fi
	done

	for lang in "${SUPPORTED_LANGUAGES[@]}"; do
		if [[ "$found" == *" $lang "* ]]; then
			detected+=("$lang")
		fi
	done

	if $has_unsupported_swift; then
		log_msg "Note: detected unsupported language(s): Swift (not scanned)"
	fi

	if [[ ${#detected[@]} -eq 0 ]]; then
		log_msg "No supported languages detected in $scan_path"
		echo ""
		return 0
	fi

	local result
	result=$(
		IFS=','
		echo "${detected[*]}"
	)
	log_msg "Detected languages: $result"
	echo "$result"
}
