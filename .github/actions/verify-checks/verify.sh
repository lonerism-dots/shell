#!/usr/bin/env bash
set -euo pipefail

if [[ "$(jq -r '.changes.result' <<<"$NEEDS")" != success ]]; then
    echo "::error::The changes job did not succeed."
    exit 1
fi
if [[ "$(jq -c 'keys' <<<"$CHECKS")" != "$(jq -c 'del(.changes) | keys' <<<"$NEEDS")" ]]; then
    echo "::error::The checks name a job the verify job doesn't need, or miss one it needs."
    exit 1
fi
failed=0
while IFS=$'\t' read -r job required result; do
    if [[ "$required/$result" == true/success || "$required/$result" == false/skipped ]]; then
        echo "$job: required=$required, result=$result"
    else
        echo "::error::$job: required=$required, result=$result"
        failed=1
    fi
done < <(jq -r --argjson needs "$NEEDS" '
    to_entries[]
    | [.key,
       ($needs.changes.outputs[.value] // "missing"),
       $needs[.key].result]
    | @tsv' <<<"$CHECKS")
exit "$failed"
