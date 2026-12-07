#!/usr/bin/env bash
# languages.sh - Single source of truth for supported-language metadata.
#
# Every language-specific fact (source extensions, test-file globs, excluded
# directories, marker files, patterns variable, display name) lives here so the
# scanner, config validator, detector, and documentation helpers cannot drift.

set -euo pipefail

SUPPORTED_LANGUAGES=(go python nodejs cpp java rust ruby php csharp kotlin)

# Space-separated source file extensions, without the leading dot.
lang_extensions() {
	case "$1" in
		go) echo "go" ;;
		python) echo "py" ;;
		nodejs) echo "js mjs ts mts cjs cts jsx tsx" ;;
		cpp) echo "c cpp cc cxx h hpp" ;;
		java) echo "java" ;;
		rust) echo "rs" ;;
		ruby) echo "rb" ;;
		php) echo "php" ;;
		csharp) echo "cs" ;;
		kotlin) echo "kt kts" ;;
		*) echo "" ;;
	esac
}

# Space-separated test-file globs, matched against a file's base name.
lang_test_globs() {
	case "$1" in
		go) echo "*_test.go" ;;
		python) echo "*_test.py test_*.py conftest.py" ;;
		nodejs) echo "*.test.js *.spec.js *.test.mjs *.spec.mjs *.test.ts *.spec.ts *.test.mts *.spec.mts *.test.cjs *.spec.cjs *.test.cts *.spec.cts *.test.jsx *.spec.jsx *.test.tsx *.spec.tsx" ;;
		cpp) echo "*_test.c *_test.cpp *_test.cc" ;;
		java) echo "*Test.java *Tests.java *IT.java" ;;
		rust) echo "*_test.rs *_tests.rs" ;;
		ruby) echo "*_spec.rb *_test.rb test_*.rb" ;;
		php) echo "*Test.php" ;;
		csharp) echo "*Tests.cs *Test.cs" ;;
		kotlin) echo "*Test.kt *Tests.kt *Spec.kt" ;;
		*) echo "" ;;
	esac
}

# Space-separated directory base names to skip for this language.
lang_exclude_dirs() {
	case "$1" in
		nodejs) echo "node_modules __tests__" ;;
		python) echo "__pycache__ venv .venv" ;;
		java) echo "target build .gradle" ;;
		rust) echo "target .cargo" ;;
		ruby) echo "spec" ;;
		*) echo "" ;;
	esac
}

# Space-separated project marker files. An entry may contain a glob.
lang_markers() {
	case "$1" in
		go) echo "go.mod" ;;
		python) echo "setup.py pyproject.toml requirements.txt" ;;
		nodejs) echo "package.json" ;;
		cpp) echo "CMakeLists.txt" ;;
		java) echo "pom.xml build.gradle" ;;
		rust) echo "Cargo.toml" ;;
		ruby) echo "Gemfile" ;;
		php) echo "composer.json" ;;
		csharp) echo "*.csproj *.sln" ;;
		kotlin) echo "build.gradle.kts settings.gradle.kts" ;;
		*) echo "" ;;
	esac
}

# Name of the array holding this language's patterns.
lang_patterns_var() {
	case "$1" in
		go) echo "GO_PATTERNS" ;;
		python) echo "PYTHON_PATTERNS" ;;
		nodejs) echo "NODEJS_PATTERNS" ;;
		cpp) echo "CPP_PATTERNS" ;;
		java) echo "JAVA_PATTERNS" ;;
		rust) echo "RUST_PATTERNS" ;;
		ruby) echo "RUBY_PATTERNS" ;;
		php) echo "PHP_PATTERNS" ;;
		csharp) echo "CSHARP_PATTERNS" ;;
		kotlin) echo "KOTLIN_PATTERNS" ;;
		*) echo "" ;;
	esac
}

# Human-readable language name for logs and messages.
lang_display_name() {
	case "$1" in
		go) echo "Go" ;;
		python) echo "Python" ;;
		nodejs) echo "Node.js" ;;
		cpp) echo "C++" ;;
		java) echo "Java" ;;
		rust) echo "Rust" ;;
		ruby) echo "Ruby" ;;
		php) echo "PHP" ;;
		csharp) echo "C#" ;;
		kotlin) echo "Kotlin" ;;
		*) echo "$1" ;;
	esac
}

# Print the language that owns a bare extension (without the dot), or fail.
lang_for_extension() {
	local ext="$1"
	local lang candidate
	local candidates=()
	for lang in "${SUPPORTED_LANGUAGES[@]}"; do
		IFS=' ' read -ra candidates <<<"$(lang_extensions "$lang")"
		for candidate in "${candidates[@]+"${candidates[@]}"}"; do
			if [[ "$candidate" == "$ext" ]]; then
				echo "$lang"
				return 0
			fi
		done
	done
	return 1
}

# True when the argument is a supported language token.
is_supported_language() {
	local lang
	for lang in "${SUPPORTED_LANGUAGES[@]}"; do
		if [[ "$lang" == "$1" ]]; then
			return 0
		fi
	done
	return 1
}
