#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -gt 0 ]]; then
    echo "usage: run.sh" >&2
    exit 2
fi

(cd "$repo" && cargo run --quiet --locked --package lonerism-shell-ci -- build-plugin)
QML2_IMPORT_PATH="$repo/bin/qml" exec qs -n -p "$repo/qml" -d
