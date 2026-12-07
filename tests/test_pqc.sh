#!/usr/bin/env bash
# test_pqc.sh - Post-quantum detection tests across all supported languages

echo "  --- PQC Tests ---"

# Every supported language must track both PQ key establishment and signatures.
for pattern_file in "$ROOT_DIR"/patterns/*.sh; do
	# shellcheck source=/dev/null
	source "$pattern_file"
	lang="${pattern_file##*/}"
	lang="${lang%.sh}"
	array_name="$(echo "$lang" | tr '[:lower:]' '[:upper:]')_PATTERNS"
	eval "entries=(\"\${${array_name}[@]}\")"
	ids=""
	# shellcheck disable=SC2154  # Assigned by the eval above
	for entry in "${entries[@]}"; do
		ids+="${entry%%|*} "
	done
	assert_contains "${lang}: declares pqc-ml-kem" "pqc-ml-kem" "$ids"
	assert_contains "${lang}: declares pqc-signatures" "pqc-signatures" "$ids"
done

# Each language's testdata must trigger both PQC patterns.
source "$ROOT_DIR/lib/languages.sh"
source "$ROOT_DIR/lib/utils.sh"
source "$ROOT_DIR/lib/scanner.sh"

for lang in go python nodejs cpp java rust kotlin csharp php ruby; do
	reset_scan_state
	scan_language "$ROOT_DIR/testdata/$lang" "$lang" "" "" >/dev/null 2>&1 || true
	ids=$(printf '%s\n' "${FINDINGS[@]}" | cut -d'|' -f1)
	assert_contains "${lang}: scan reports pqc-ml-kem" "pqc-ml-kem" "$ids"
	assert_contains "${lang}: scan reports pqc-signatures" "pqc-signatures" "$ids"

	# PQC tracking must stay INFO so it never fails a severity threshold.
	pqc_lines=$(printf '%s\n' "${FINDINGS[@]}" | grep '^pqc-' || true)
	severities=$(printf '%s\n' "$pqc_lines" | cut -d'|' -f2 | sort -u)
	assert_equals "${lang}: PQC findings are INFO" "INFO" "$severities"

	# Secure testdata must not trip the adoption trackers.
	secure_hits=$(printf '%s\n' "$pqc_lines" | cut -d'|' -f5 | grep -iE '(^|[_/-])secure' || true)
	assert_equals "${lang}: secure testdata has no PQC findings" "" "$secure_hits"
done
