#!/usr/bin/env bash
# Lints the C++ of backend/ and tests/backend/ with clang-tidy, as .clang-tidy
# says, on the build in .cache/build. Needs the build with its tests.
# Usage: tests/check-cpp.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"

no_arguments "$@"

if ! command -v run-clang-tidy >/dev/null; then
    echo "check-cpp.sh: run-clang-tidy not found — install clang." >&2
    exit 1
fi
if [[ ! -f "$repo/.cache/build/compile_commands.json" ]]; then
    echo "check-cpp.sh: no build — run tests/check-backend.sh first." >&2
    exit 1
fi

# Qt adds -mno-direct-extern-access for GCC, and clang rejects it.
run-clang-tidy -p "$repo/.cache/build" -quiet -j "$(nproc)" -removed-arg=-mno-direct-extern-access \
    -source-filter="$repo/(backend|tests/backend)/.*\.cpp$" || fail "clang-tidy found problems"

finish
