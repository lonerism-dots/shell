#!/usr/bin/env bash
set -euo pipefail

if [[ $# -gt 1 || ($# -eq 1 && "$1" != release) ]]; then
    echo "usage: build-plugin.sh [release]" >&2
    exit 2
fi
flags=()
if [[ $# -eq 1 ]]; then
    flags+=(--release)
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
exec cargo ci build plugin "${flags[@]}"
