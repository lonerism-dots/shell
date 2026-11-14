#!/usr/bin/env bash
# Needs the build.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=services/lib.sh
source "$repo/tests/services/lib.sh"

no_arguments "$@"

# --- KEYS ---

known="$(awk '
    /^\[.*\]$/ { section = substr($0, 2, length($0) - 2); next }
    /^[A-Za-z]/ { print section "." $1 }
' "$repo/default/lonerism/config.toml" | sort)"
read_keys="$(grep -rhoE 'Config\.value\("[^"]+"' "$repo/shell" --include='*.qml' --include='*.js' | sed -E 's/.*"([^"]+)"/\1/' | sort)"

while IFS= read -r key; do
    fail "$key is read in more than one place"
done < <(uniq -d <<<"$read_keys")
while IFS= read -r key; do
    [[ -n "$key" ]] && fail "$key is in default/lonerism/config.toml and read nowhere"
done < <(comm -23 <(printf '%s\n' "$known") <(uniq <<<"$read_keys"))
while IFS= read -r key; do
    [[ -n "$key" ]] && fail "$key is read and not in default/lonerism/config.toml"
done < <(comm -13 <(printf '%s\n' "$known") <(uniq <<<"$read_keys"))
if grep -rnE 'Config\.value\([^"]' "$repo/shell" --include='*.qml' --include='*.js' >&2; then
    fail "a key is not written out"
fi

# --- LOADING ---

prepare_shell
start_shell

expect_state 'state flexoki-dark dark' "the default theme"
expect_log '"id":"flexoki-light"' "the list of themes"
expect_log '"author":"Steph Ango"' "the author of a shipped theme"
expect_no_log 'qml: theme: ' "the default theme"
expect_no_log 'qml: config: ' "the default theme"

mkdir -p "$person"
sleep "$settle_seconds"
for shipped in "$repo"/default/lonerism/themes/*/; do
    id="$(basename "$shipped")"
    save "$(printf '[appearance]\ntheme = "%s"' "$id")"
    expect_state "state $id " "the shipped theme $id"
done
expect_no_log "$scratch/default/lonerism/themes" "the shipped themes"

finish
