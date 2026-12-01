#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -gt 1 || ($# -eq 1 && "$1" != release) ]]; then
    echo "usage: build-plugin.sh [release]" >&2
    exit 2
fi
if ! command -v jq >/dev/null; then
    echo "build-plugin.sh: jq not found — install jq." >&2
    exit 1
fi

flags=()
if [[ $# -eq 1 ]]; then
    flags+=(--release)
fi

cd "$repo"
messages="$(cargo build --locked --package lonerism-plugin --message-format=json-render-diagnostics "${flags[@]}")"
# Where cargo put the build script's files and the library.
out_dir="$(jq -r 'select(.reason == "build-script-executed" and (.package_id | contains("#lonerism-plugin@"))) | .out_dir' <<<"$messages")"
library="$(jq -r 'select(.reason == "compiler-artifact" and .target.name == "lonerism_plugin") | .filenames[]' <<<"$messages")"
if [[ ! -d "$out_dir" || ! -f "$library" ]]; then
    echo "build-plugin.sh: cargo reported no plugin" >&2
    exit 1
fi

module="$repo/bin/qml/Lonerism"
rm -rf -- "$module"
mkdir -p "$module" "$repo/.cache/plugin"
cp -- "$library" "$out_dir/qmldir" "$out_dir/lonerism_plugin.qmltypes" "$module/"
cp -- "$out_dir/compile_commands.json" "$repo/.cache/plugin/"
