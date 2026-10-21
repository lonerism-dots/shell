#!/usr/bin/env bash
# Builds the qs.* module tree that rigs and qmllint need and prints its
# directory. The layout is Quickshell's: shell/ is module qs, every directory
# under it qs.<path>. With --rigs it leaves out the files that import
# Quickshell or the backend, which load only inside the shell: one such file
# in a module breaks every rig that imports the module.
# Files are copied, not linked: a link resolves back to a directory without a
# qmldir, where a singleton reads as undeclared.
set -euo pipefail

tools_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$tools_dir/.." && pwd)"
shell_dir="$repo/shell"
out_dir="$repo/.cache/qml-vfs"
rigs=false

if [[ "${1:-}" == "--rigs" ]]; then
    rigs=true
    out_dir="$repo/.cache/qml-vfs-rigs"
    shift
fi

if [[ $# -gt 0 ]]; then
    echo "usage: build-qml-vfs.sh [--rigs]" >&2
    exit 2
fi

shell_only() {
    grep -qE '^import (Quickshell|Lonerism)' "$1"
}

is_excluded() {
    case "$1" in
        .*|build) return 0 ;;
        *) return 1 ;;
    esac
}

holds_qml() {
    [[ -n "$(find "$1" -name '*.qml' -print -quit)" ]]
}

# One declaration per capitalized .qml file, sorted without regard to case,
# as Quickshell writes them.
generate_qmldir() {
    local dir="$1" module="$2" file name
    printf 'module %s\n' "$module"
    for file in "$dir"/*.qml; do
        [[ -e "$file" ]] || continue
        name="$(basename "$file" .qml)"
        [[ "$name" =~ ^[A-Z] ]] || continue
        if grep -q '^pragma Singleton' "$file"; then
            printf '%s\tsingleton %s 1.0 %s.qml\n' "$name" "$name" "$name"
        else
            printf '%s\t%s 1.0 %s.qml\n' "$name" "$name" "$name"
        fi
    done | LC_ALL=C sort -f | cut -f2-
}

walk() {
    local real="$1" vfs="$2" module="$3" entry name
    mkdir -p "$vfs"

    for entry in "$real"/*; do
        [[ -e "$entry" ]] || continue
        name="$(basename "$entry")"
        if [[ -d "$entry" ]]; then
            is_excluded "$name" && continue
            holds_qml "$entry" || continue
            walk "$entry" "$vfs/$name" "$module.$name"
        elif [[ "$name" == *.qml || "$name" == *.js ]]; then
            "$rigs" && shell_only "$entry" && continue
            cp "$entry" "$vfs/$name"
        fi
    done

    generate_qmldir "$vfs" "$module" > "$vfs/qmldir"
}

rm -rf "$out_dir"
mkdir -p "$out_dir"
walk "$shell_dir" "$out_dir/qs" "qs"

printf '%s\n' "$out_dir"
