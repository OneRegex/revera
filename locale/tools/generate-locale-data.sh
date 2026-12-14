#!/bin/sh
set -eu

if [ "$#" -lt 3 ] || [ "$#" -gt 4 ]; then
    echo "usage: $0 CLDR_COMMON_ZIP CLDR_TOOLS_JAR JAVA_HOME [OUTPUT]" >&2
    exit 2
fi

common_zip=$1
tools_jar=$2
java_home=$3
output=${4:-rv_locale_data.inc}

digest_file() {
    if command -v sha512sum >/dev/null 2>&1; then
        sha512sum "$1" | cut -d ' ' -f 1
    else
        shasum -a 512 "$1" | cut -d ' ' -f 1
    fi
}

verify_file() {
    expected=$1
    path=$2
    actual=$(digest_file "$path")
    if [ "$actual" != "$expected" ]; then
        echo "SHA-512 mismatch for $path: $actual" >&2
        exit 1
    fi
}

verify_file \
    c704a2baf9ce4e28f40e242f8b2fbd0123579bb2c56daaaf8a92d72abd02485a1f60095c3cc4fe89eaf2d5c9f5fd07954c2eaee88839f97e18b1ff37cd62e2d8 \
    "$common_zip"
verify_file \
    b6b012532f75626c9f971b82f80c5eb5884dcc2eed228184a1087db801348bb49f26a36bec722a31b6e1b0042c62a79e53b5c2e337432f6ad6996eeae2d61646 \
    "$tools_jar"

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/revera-locale.XXXXXX")
trap 'rm -rf "$build_dir"' EXIT HUP INT TERM

"$java_home/bin/javac" -Xlint:all -Werror -cp "$tools_jar" \
    -d "$build_dir" tools/GenerateLocaleData.java
"$java_home/bin/java" -Xmx4g -cp "$tools_jar:$build_dir" \
    GenerateLocaleData "$common_zip" "$output"
