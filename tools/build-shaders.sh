#!/usr/bin/env bash
# Builds every fragment shader under shell/ into the .qsb beside it, for the
# shader languages Qt Quick draws with.
# Usage: tools/build-shaders.sh
set -euo pipefail

shell_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../shell" && pwd)"
qsb="$(command -v qsb || command -v qsb6 || echo /usr/lib/qt6/bin/qsb)"

if [[ $# -gt 0 ]]; then
    echo "usage: build-shaders.sh" >&2
    exit 2
fi

if [[ ! -x "$qsb" ]]; then
    echo "build-shaders.sh: qsb not found — install Qt Shader Tools." >&2
    exit 1
fi

while IFS= read -r -d '' shader; do
    "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$shader.qsb" "$shader"
    echo "built ${shader#"$shell_dir"/}.qsb"
done < <(find "$shell_dir" -name '*.frag' -print0 | sort -z)
