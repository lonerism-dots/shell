#!/usr/bin/env bash
# Runs a rig from tools/rigs/ outside the shell, against the qs.* module tree.
# Usage: tools/rig.sh <Name>
set -euo pipefail

tools_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $# -ne 1 ]]; then
    echo "usage: rig.sh <Name>" >&2
    exit 2
fi

rig="$tools_dir/rigs/$1.qml"
if [[ ! -f "$rig" ]]; then
    echo "rig.sh: no rig $rig" >&2
    exit 1
fi

vfs="$("$tools_dir/build-qml-vfs.sh")"
# Without it Qt sends console output to the journal when stderr is not a
# terminal.
QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen qml6 -I "$vfs" "$rig"
