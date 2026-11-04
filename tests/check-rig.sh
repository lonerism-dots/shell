#!/usr/bin/env bash
# Runs a rig from tests/rigs/ outside the shell, against the qs.* module tree:
# offscreen, or in a window with --screen.
# Usage: tests/check-rig.sh [--screen] <Name>
set -euo pipefail

tests_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

platform=(QT_QPA_PLATFORM=offscreen)
if [[ "${1:-}" == "--screen" ]]; then
    platform=()
    shift
fi

if [[ $# -ne 1 ]]; then
    echo "usage: check-rig.sh [--screen] <Name>" >&2
    exit 2
fi

rig="$tests_dir/rigs/$1.qml"
if [[ ! -f "$rig" ]]; then
    echo "check-rig.sh: no rig $rig" >&2
    exit 1
fi

vfs="$("$tests_dir/../tools/build-qml-vfs.sh" --rigs)"
# Without it Qt sends console output to the journal when stderr is not a
# terminal.
env QT_FORCE_STDERR_LOGGING=1 "${platform[@]}" qml6 -I "$vfs" "$rig"
