#!/usr/bin/env bash
# Lints the QML of shell/ with qmllint, over the qs.* tree that
# tools/build-qml-vfs.sh lays out and the backend in bin/qml. Needs the build.
# Usage: tests/check-qml.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"

no_arguments "$@"

# qmllint of Qt 6. Arch's qt5-declarative puts its own qmllint on PATH.
qmllint=''
for candidate in "$(command -v qmllint6 || true)" /usr/lib/qt6/bin/qmllint "$(command -v qmllint || true)"; do
    if [[ -x "$candidate" ]] && "$candidate" --version 2>/dev/null | grep -q '^qmllint 6\.'; then
        qmllint="$candidate"
        break
    fi
done
if [[ -z "$qmllint" ]]; then
    echo "check-qml.sh: qmllint of Qt 6 not found — install Qt Declarative." >&2
    exit 1
fi
if ! command -v jq >/dev/null; then
    echo "check-qml.sh: jq not found — install jq." >&2
    exit 1
fi
if [[ ! -d "$repo/bin/qml/Lonerism" ]]; then
    echo "check-qml.sh: no backend in bin/qml — run tools/build-backend.sh first." >&2
    exit 1
fi

use_scratch
vfs="$("$repo/tools/build-qml-vfs.sh")"
mapfile -t files < <(find "$vfs" -name '*.qml' | sort)

# Absolute paths, since with relative ones qmllint takes no singleton from the
# qmldir; and JSON, since the text output leaves out warnings it counts.
if ! "$qmllint" -I "$vfs" -I "$repo/bin/qml" --max-warnings 0 --json "$scratch/lint.json" "${files[@]}" >/dev/null 2>&1; then
    jq -r --arg vfs "$vfs/qs/" '.files[] | .filename as $file | .warnings[]
        | "\($file | ltrimstr($vfs) | "shell/" + .):\(.line):\(.column): \(.message) [\(.id)]"' \
        "$scratch/lint.json" >&2
    fail "qmllint found problems"
fi

finish
