#!/usr/bin/env bash
set -euo pipefail

if [[ $# -gt 0 ]]; then
    echo "usage: build-shaders.sh" >&2
    exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
exec cargo ci build shaders
