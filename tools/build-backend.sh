#!/usr/bin/env bash
# Builds the backend's QML module into bin/qml, without its tests.
# Usage: tools/build-backend.sh [preset]
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -gt 1 ]]; then
    echo "usage: build-backend.sh [preset]" >&2
    exit 2
fi

cd "$repo"
cmake --preset "${1:-default}"
cmake --build .cache/build --target Lonerism
