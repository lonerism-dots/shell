#!/usr/bin/env bash
set -euo pipefail

tools_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$tools_dir/.." && pwd)"
shell_dir="$repo/shell"
out_dir="$repo/.cache/qml-vfs"
# Each file of the tree and its source, as `<file><tab><source>`.
resources=()

if [[ $# -gt 0 ]]; then
    echo "usage: build-qml-vfs.sh" >&2
    exit 2
fi

is_excluded() {
    case "$1" in
        .*|bin) return 0 ;;
        *) return 1 ;;
    esac
}

holds_qml() {
    [[ -n "$(find "$1" -name '*.qml' -print -quit)" ]]
}

place() {
    cp "$1" "$2"
    resources+=("$2"$'\t'"$1")
}

escape_xml() {
    local text="${1//&/&amp;}"
    text="${text//</&lt;}"
    text="${text//>/&gt;}"
    printf '%s' "${text//\"/&quot;}"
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
            # Copied, not linked: a link resolves back to a directory without a
            # qmldir, where a singleton reads as undeclared.
            place "$entry" "$vfs/$name"
        fi
    done

    generate_qmldir "$vfs" "$module" > "$vfs/qmldir"
    resources+=("$vfs/qmldir"$'\t'"$vfs/qmldir")
}

rm -rf "$out_dir"
mkdir -p "$out_dir"
# The layout is Quickshell's: shell/ is module qs, every directory under it
# qs.<path>.
walk "$shell_dir" "$out_dir/qs" "qs"
# Components reach their shaders through ../assets, as in the shell.
cp -r "$shell_dir/assets" "$out_dir/qs/assets"

# qmlls ties a source file to its module only through a resource file in its
# build directory that lists the module's qmldir too.
{
    printf '<!DOCTYPE RCC>\n<RCC version="1.0">\n<qresource prefix="/">\n'
    for resource in "${resources[@]}"; do
        IFS=$'\t' read -r file source <<<"$resource"
        printf '    <file alias="%s">%s</file>\n' \
            "$(escape_xml "${file#"$out_dir"/}")" "$(escape_xml "$source")"
    done
    printf '</qresource>\n</RCC>\n'
} > "$out_dir/sources.qrc"

printf '%s\n' "$out_dir"
