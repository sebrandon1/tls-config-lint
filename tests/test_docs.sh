#!/usr/bin/env bash
# test_docs.sh - Documentation consistency tests

echo "  --- Documentation Consistency Tests ---"

# Assert against the extracted anchor inventory, not the full document, so a
# failure prints the anchor list instead of the whole patterns.md.
anchors_blob="$(grep -o '<a id="[^"]*"></a>' "$ROOT_DIR/docs/patterns.md")"

# Test: Every registered pattern has a remediation anchor in docs/patterns.md.
# Anchors keep the language prefix because pattern IDs repeat across languages.
total_patterns=0
for pattern_file in "$ROOT_DIR"/patterns/*.sh; do
	# shellcheck source=/dev/null
	source "$pattern_file"
	lang="${pattern_file##*/}"
	lang="${lang%.sh}"
	array_name="$(echo "$lang" | tr '[:lower:]' '[:upper:]')_PATTERNS"
	eval "entries=(\"\${${array_name}[@]}\")"
	# shellcheck disable=SC2154  # Assigned by the eval above
	for entry in "${entries[@]}"; do
		pattern_id="${entry%%|*}"
		total_patterns=$((total_patterns + 1))
		assert_contains "Docs anchor for ${lang}/${pattern_id}" "<a id=\"${lang}-${pattern_id}\"></a>" "$anchors_blob"
	done
done

# Test: Documented pattern counts match the registry total
readme_content=$(cat "$ROOT_DIR/README.md")
readme_count=$(printf '%s\n' "$readme_content" | sed -n 's/.*\*\*\([0-9]*\) TLS Anti-Patterns\*\*.*/\1/p')
assert_equals "README feature count matches registry" "$total_patterns" "$readme_count"

readme_guide_count=$(printf '%s\n' "$readme_content" | sed -n 's/.*All \([0-9]*\) patterns.*/\1/p')
assert_equals "README guide count matches registry" "$total_patterns" "$readme_guide_count"

docs_intro_count=$(sed -n 's/.*detects \([0-9]*\) TLS anti-patterns.*/\1/p' "$ROOT_DIR/docs/patterns.md")
assert_equals "Patterns doc intro count matches registry" "$total_patterns" "$docs_intro_count"

# Test: Both SARIF Code Scanning examples grant the permission the upload needs.
# upload-sarif fails with "Resource not accessible by integration" without it.
# Match the indented YAML key, not the prose sentence that also names it.
readme_permission=$(printf '%s\n' "$readme_content" | grep -E '^[[:space:]]+security-events: write$' || true)
config_permission=$(grep -E '^[[:space:]]+security-events: write$' "$ROOT_DIR/docs/configuration.md" || true)
assert_contains "README SARIF example grants security-events: write" "security-events: write" "$readme_permission"
assert_contains "Configuration doc SARIF example grants security-events: write" "security-events: write" "$config_permission"

# Test: README quick-start checkout major matches the one used in CI.
ci_checkout=$(grep -o 'actions/checkout@v[0-9][0-9]*' "$ROOT_DIR/.github/workflows/ci.yml" | head -n 1)
readme_checkout=$(printf '%s\n' "$readme_content" | grep -o 'actions/checkout@v[0-9][0-9]*' | head -n 1)
assert_contains "README quick-start uses actions/checkout" "actions/checkout@v" "$readme_checkout"
assert_equals "README quick-start checkout matches ci.yml" "$ci_checkout" "$readme_checkout"
