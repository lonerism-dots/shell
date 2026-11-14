#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"

no_arguments "$@"

# tools/build-shaders.sh writes each .qsb beside its source, so it builds a copy
# of the shaders, from its own copy.
use_scratch
mkdir -p "$scratch/tools" "$scratch/shell"
cp "$repo/tools/build-shaders.sh" "$scratch/tools/"
cd "$repo"
while IFS= read -r -d '' frag; do
    mkdir -p "$scratch/$(dirname "$frag")"
    cp "$frag" "$scratch/$frag"
done < <(find shell -name '*.frag' -print0)
"$scratch/tools/build-shaders.sh" >/dev/null

while IFS= read -r -d '' built; do
    shader="${built#"$scratch"/}"
    if [[ ! -f "$shader" ]]; then
        fail "$shader is missing — run tools/build-shaders.sh"
    elif ! cmp -s "$built" "$shader"; then
        fail "$shader does not match its source — run tools/build-shaders.sh"
    fi
done < <(find "$scratch/shell" -name '*.qsb' -print0 | sort -z)
while IFS= read -r -d '' shader; do
    [[ -f "${shader%.qsb}" ]] || fail "$shader has no source ${shader%.qsb}"
done < <(find shell -name '*.qsb' -print0 | sort -z)

finish
