#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"

no_arguments "$@"

if ! command -v run-clang-tidy >/dev/null; then
    echo "check-cpp.sh: run-clang-tidy not found — install clang." >&2
    exit 1
fi
if [[ ! -f "$repo/.cache/plugin/compile_commands.json" ]]; then
    echo "check-cpp.sh: no build — run tools/build-plugin.sh first." >&2
    exit 1
fi

# build.rs passes -mno-direct-extern-access to GCC, and clang rejects it.
run-clang-tidy -p "$repo/.cache/plugin" -config-file="$repo/shell/plugin/.clang-tidy" -quiet -j "$(nproc)" \
    -removed-arg=-mno-direct-extern-access \
    -source-filter="$repo/shell/plugin/.*\.cpp$" || fail "clang-tidy found problems"

finish
