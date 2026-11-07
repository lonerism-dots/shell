#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
rigs_dir="$repo/tests/rigs"

usage() {
    cat >&2 <<'EOF'
usage: tests/rig.sh list
       tests/rig.sh test [<path>...]   every rig, or those under each path
       tests/rig.sh show [<path>]      the gallery, open on the rig at <path>
EOF
    exit 2
}

all_rigs() {
    local file dir name
    while IFS= read -r file; do
        dir="$(dirname "${file#"$rigs_dir"/}")"
        name="$(basename "$file" .qml)"
        name="${name#tst_}"
        if [[ "$dir" == . ]]; then
            printf '%s\n' "$name"
        else
            printf '%s/%s\n' "$dir" "$name"
        fi
    done < <(find "$rigs_dir" -name 'tst_*.qml') | LC_ALL=C sort
}

test_file() {
    printf '%s/%s/tst_%s.qml\n' "$rigs_dir" "$(dirname "$1")" "$(basename "$1")"
}

quiet() {
    local output
    if ! output="$("$@" 2>&1)"; then
        printf '%s\n' "$output" >&2
        return 1
    fi
}

run_tests() {
    local selected=() rig path found failed=0 passed=0 output

    if [[ $# -eq 0 ]]; then
        mapfile -t selected < <(all_rigs)
    else
        for path in "$@"; do
            path="${path%/}"
            found=false
            while IFS= read -r rig; do
                if [[ "$rig" == "$path" || "$rig" == "$path"/* ]]; then
                    selected+=("$rig")
                    found=true
                fi
            done < <(all_rigs)
            if ! "$found"; then
                echo "rig.sh: no rig at $path" >&2
                exit 1
            fi
        done
    fi

    # Offscreen, OpenGL needs an X display; the software scene graph draws no
    # ShaderEffect.
    if [[ -z "${DISPLAY:-}" ]]; then
        echo "rig.sh: the tests draw with OpenGL, which needs an X display: run xvfb-run -a tests/rig.sh test" >&2
        exit 1
    fi

    cd "$repo"
    quiet cmake --preset default
    quiet cmake --build --preset default --target rigs
    local vfs
    vfs="$(tools/build-qml-vfs.sh --rigs)"

    for rig in "${selected[@]}"; do
        # Without QT_FORCE_STDERR_LOGGING, Qt sends console output to the
        # journal when stderr is not a terminal.
        if output="$(env QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen \
            QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl \
            .cache/build/rigs -import "$vfs" -input "$(test_file "$rig")" -silent 2>&1)"; then
            printf 'PASS  %s\n' "$rig"
            passed=$((passed + 1))
        else
            printf 'FAIL  %s\n' "$rig"
            sed -E '/^(Testing rigs|Totals:)/d; s/^/      /' <<<"$output"
            failed=$((failed + 1))
        fi
    done

    printf '%d passed, %d failed\n' "$passed" "$failed"
    ((failed == 0))
}

show() {
    local opened="${1%/}" vfs rig found=false
    local -a rigs
    mapfile -t rigs < <(all_rigs)
    for rig in "${rigs[@]}"; do
        [[ "$rig" != "$opened" ]] || found=true
    done
    if [[ -n "$opened" ]] && ! "$found"; then
        echo "rig.sh: no rig at $opened" >&2
        exit 1
    fi
    vfs="$("$repo/tools/build-qml-vfs.sh" --rigs)"
    env QT_FORCE_STDERR_LOGGING=1 qml6 -I "$vfs" "$rigs_dir/Gallery.qml" -- "$opened" "${rigs[@]}"
}

case "${1:-}" in
    list)
        [[ $# -eq 1 ]] || usage
        all_rigs
        ;;
    test)
        shift
        run_tests "$@"
        ;;
    show)
        [[ $# -le 2 ]] || usage
        show "${2:-}"
        ;;
    *)
        usage
        ;;
esac
