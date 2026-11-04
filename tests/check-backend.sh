#!/usr/bin/env bash
# Builds the backend with its tests and runs them.
# Usage: tests/check-backend.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -ne 0 ]]; then
    echo "usage: check-backend.sh" >&2
    exit 2
fi

cd "$repo"
cmake --preset default
cmake --build --preset default
ctest --preset default
