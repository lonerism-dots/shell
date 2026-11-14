#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"

no_arguments "$@"

if ! command -v shellcheck >/dev/null; then
    echo "check-scripts.sh: shellcheck not found — install shellcheck." >&2
    exit 1
fi

cd "$repo"
scripts=()
while IFS= read -r -d '' file; do
    if [[ -f "$file" ]]; then
        scripts+=("$file")
    fi
done < <(git ls-files -z --cached --others --exclude-standard -- '*.sh' 'tools/git-hooks/*')

for script in "${scripts[@]}"; do
    bash -n "$script" || fail "$script does not parse"
done
shellcheck -x "${scripts[@]}" >&2 || fail "shellcheck found problems"

finish
