#!/usr/bin/env bash
set -euo pipefail

lists="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0

fail() {
    echo "FAIL: $1" >&2
    failures=$((failures + 1))
}

names() {
    awk 'NF { print $1 }' "$1"
}

mapfile -t types < <(names "$lists/types.txt")
mapfile -t scopes < <(names "$lists/scopes.txt")
if ((${#types[@]} == 0 || ${#scopes[@]} == 0)); then
    echo "check-subject.sh: no types in $lists/types.txt or no scopes in $lists/scopes.txt" >&2
    exit 2
fi

check() {
    local subject="$1" pattern='^([a-z]+)(\(([^)]*)\))?!?: [^ ]' type scoped names list=() scope
    if [[ ! "$subject" =~ $pattern ]]; then
        fail "$subject: not <type>[(<scope>)][!]: <description>"
        return
    fi
    type="${BASH_REMATCH[1]}"
    scoped="${BASH_REMATCH[2]}"
    names="${BASH_REMATCH[3]}"
    IFS=, read -ra list <<<"$names"
    (IFS=$'\n'; grep -qxF -- "$type" <<< "${types[*]}") || fail "$subject: $type is not a type"
    # A letter outside the Latin script means the subject is not in English.
    if LC_ALL=C.UTF-8 grep -qP '(?=\p{L})\P{Latin}' <<<"$subject"; then
        fail "$subject: letters outside the Latin alphabet; write it in English"
    fi
    if [[ -n "$scoped" ]] && [[ -z "$names" || "$names" == ,* || "$names" == *, || "$names" == *,,* ]]; then
        fail "$subject: the parentheses hold an empty scope"
    fi
    for scope in "${list[@]}"; do
        [[ -n "$scope" ]] || continue
        (IFS=$'\n'; grep -qxF -- "$scope" <<< "${scopes[*]}") || fail "$subject: $scope is not a scope"
    done
}

if (($# > 0)); then
    for subject in "$@"; do
        check "$subject"
    done
else
    while IFS= read -r subject; do
        check "$subject"
    done
fi

if ((failures > 0)); then
    echo "$failures checks failed" >&2
    exit 1
fi
echo "subject checks passed"
