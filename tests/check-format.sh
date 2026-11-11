#!/usr/bin/env bash
# Checks that each C++ and QML file of the repository is formatted as
# .clang-format and .qmlformat.ini say, and prints what formatting changes.
# Usage: tests/check-format.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0

if [[ $# -ne 0 ]]; then
    echo "usage: check-format.sh" >&2
    exit 2
fi

# qmlformat of Qt 6. Arch's qt5-declarative puts its own qmlformat on PATH.
qmlformat=''
for candidate in "$(command -v qmlformat6 || true)" /usr/lib/qt6/bin/qmlformat "$(command -v qmlformat || true)"; do
    if [[ -x "$candidate" ]] && "$candidate" --version 2>/dev/null | grep -q '^qmlformat 6\.'; then
        qmlformat="$candidate"
        break
    fi
done
if [[ -z "$qmlformat" ]]; then
    echo "check-format.sh: qmlformat of Qt 6 not found — install Qt Declarative." >&2
    exit 1
fi
if ! command -v clang-format >/dev/null; then
    echo "check-format.sh: clang-format not found — install clang." >&2
    exit 1
fi

compare() {
    local file="$1"
    shift
    if ! diff -u --label "$file" --label "$file (formatted)" "$file" <("$@") >&2; then
        echo "FAIL: $file is not formatted" >&2
        failures=$((failures + 1))
    fi
}

cd "$repo"
while IFS= read -r -d '' file; do
    compare "$file" clang-format "$file"
done < <(git ls-files -z --cached --others --exclude-standard -- '*.cpp' '*.h')
while IFS= read -r -d '' file; do
    compare "$file" "$qmlformat" "$file"
done < <(git ls-files -z --cached --others --exclude-standard -- '*.qml')

if ((failures > 0)); then
    echo "$failures files are not formatted" >&2
    exit 1
fi
echo "check-format: passed"
