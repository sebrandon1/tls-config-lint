#!/usr/bin/env bash
# test_languages.sh - Language registry parity tests

# Source library modules
source "$ROOT_DIR/lib/languages.sh"
source "$ROOT_DIR/lib/utils.sh"
source "$ROOT_DIR/lib/scanner.sh"

echo "  --- Language Registry Tests ---"

for registry_lang in "${SUPPORTED_LANGUAGES[@]}"; do
	# Every language has a patterns file whose array is non-empty.
	registry_pattern_file="$ROOT_DIR/patterns/$registry_lang.sh"
	if [[ -f "$registry_pattern_file" ]]; then
		assert_equals "$registry_lang: patterns file exists" "true" "true"
	else
		assert_equals "$registry_lang: patterns file exists" "true" "false"
		continue
	fi

	# The patterns variable is declared by the registry and populated by the file.
	registry_patterns_var=$(lang_patterns_var "$registry_lang")
	if [[ -n "$registry_patterns_var" ]]; then
		assert_equals "$registry_lang: defines a patterns variable" "true" "true"
	else
		assert_equals "$registry_lang: defines a patterns variable" "true" "false"
		continue
	fi

	# shellcheck source=/dev/null
	source "$registry_pattern_file"
	if declare -p "$registry_patterns_var" >/dev/null 2>&1; then
		eval "registry_pattern_count=\${#${registry_patterns_var}[@]}"
	else
		registry_pattern_count=0
	fi
	assert_greater_than "$registry_lang: patterns array is non-empty" 0 "$registry_pattern_count"

	# The include flags and the file-match helper agree on every extension.
	registry_exts=()
	IFS=' ' read -ra registry_exts <<<"$(lang_extensions "$registry_lang")"
	assert_greater_than "$registry_lang: declares source extensions" 0 "${#registry_exts[@]}"
	for registry_ext in "${registry_exts[@]+"${registry_exts[@]}"}"; do
		registry_sample="sample.$registry_ext"
		assert_contains "$registry_lang: include flags cover $registry_sample" \
			"--include=*.$registry_ext" "$(build_include_flags "$registry_lang")"
		if file_matches_language "$registry_lang" "$registry_sample"; then
			registry_matched=true
		else
			registry_matched=false
		fi
		assert_equals "$registry_lang: file match agrees on $registry_sample" "true" "$registry_matched"
		assert_equals "$registry_lang: extension lookup resolves $registry_ext" \
			"$registry_lang" "$(lang_for_extension "$registry_ext" || true)"
	done
	registry_first_ext="${registry_exts[0]}"

	# The test-exclude flags and the test-file helper agree on every glob.
	registry_globs=()
	IFS=' ' read -ra registry_globs <<<"$(lang_test_globs "$registry_lang")"
	assert_greater_than "$registry_lang: declares test-file globs" 0 "${#registry_globs[@]}"
	for registry_glob in "${registry_globs[@]+"${registry_globs[@]}"}"; do
		assert_contains "$registry_lang: test exclude flags cover $registry_glob" \
			"--exclude=$registry_glob" "$(build_test_exclude_flags "$registry_lang")"
		registry_test_name="${registry_glob//\*/sample}"
		if file_matches_test_exclusion "$registry_lang" "$registry_test_name"; then
			registry_matched=true
		else
			registry_matched=false
		fi
		assert_equals "$registry_lang: test filter honors $registry_glob" "true" "$registry_matched"
	done

	# The exclude-dir flags and the excluded-dir helper agree on every directory.
	registry_dirs=()
	IFS=' ' read -ra registry_dirs <<<"$(lang_exclude_dirs "$registry_lang")"
	for registry_dir in "${registry_dirs[@]+"${registry_dirs[@]}"}"; do
		assert_contains "$registry_lang: exclude flags cover $registry_dir" \
			"--exclude-dir=$registry_dir" "$(build_lang_exclude_dirs "$registry_lang")"
		if file_matches_excluded_dir "$registry_lang" "$registry_dir/sample.$registry_first_ext" ""; then
			registry_matched=true
		else
			registry_matched=false
		fi
		assert_equals "$registry_lang: dir filter honors $registry_dir" "true" "$registry_matched"
	done

	# Metadata used by detection and docs is present for every language.
	assert_true "$registry_lang: is a supported language" is_supported_language "$registry_lang"
	assert_greater_than "$registry_lang: declares marker files" 0 "$(lang_markers "$registry_lang" | wc -w | tr -d ' ')"
	if [[ -n "$(lang_display_name "$registry_lang")" ]]; then
		assert_equals "$registry_lang: has a display name" "true" "true"
	else
		assert_equals "$registry_lang: has a display name" "true" "false"
	fi
done

# Unknown languages are rejected everywhere the registry is consulted.
assert_false "is_supported_language rejects unknown language" is_supported_language "cobol"
assert_equals "include flags are empty for unknown language" "" "$(build_include_flags "cobol")"
assert_equals "test exclude flags are empty for unknown language" "" "$(build_test_exclude_flags "cobol")"
assert_equals "language exclude dirs are empty for unknown language" "" "$(build_lang_exclude_dirs "cobol")"
assert_equals "patterns variable is empty for unknown language" "" "$(lang_patterns_var "cobol")"
assert_equals "extension lookup fails for unknown extension" "" "$(lang_for_extension "zzz" || true)"
