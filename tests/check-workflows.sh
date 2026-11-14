#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"

no_arguments "$@"

if ! command -v actionlint >/dev/null; then
    echo "check-workflows.sh: actionlint not found — install actionlint." >&2
    exit 1
fi

cd "$repo"
# #Hack: actionlint 1.7.12 rejects the self-repository syntax `$/` that GitHub
# accepts (rhysd/actionlint#711); the ignore goes once actionlint accepts it.
actionlint -ignore 'specifying action "\$/' >&2 || fail "actionlint found problems"

finish
