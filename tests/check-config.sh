#!/usr/bin/env bash
# Checks the config: that each key of default/config.toml is read in exactly one
# place, then the real Config and Reporter, under qs without a window, against a
# person's file changing. Needs the build.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0

fail() {
    echo "FAIL: $1" >&2
    failures=$((failures + 1))
}

# --- KEYS ---

known="$(awk '
    /^\[.*\]$/ { section = substr($0, 2, length($0) - 2); next }
    /^[A-Za-z]/ { print section "." $1 }
' "$repo/default/config.toml" | sort)"
read_keys="$(grep -rhoE 'Config\.value\("[^"]+"' "$repo/shell" --include='*.qml' | sed -E 's/.*"([^"]+)"/\1/' | sort)"

while IFS= read -r key; do
    fail "$key is read in more than one place"
done < <(uniq -d <<<"$read_keys")
while IFS= read -r key; do
    [[ -n "$key" ]] && fail "$key is in default/config.toml and read nowhere"
done < <(comm -23 <(printf '%s\n' "$known") <(uniq <<<"$read_keys"))
while IFS= read -r key; do
    [[ -n "$key" ]] && fail "$key is read and not in default/config.toml"
done < <(comm -13 <(printf '%s\n' "$known") <(uniq <<<"$read_keys"))
if grep -rnE 'Config\.value\([^"]' "$repo/shell" --include='*.qml' >&2; then
    fail "a key is not written out"
fi

# The commented config the person gets gives the same keys and values.
if ! diff <(grep -vE '^(#|$)' "$repo/default/config.toml") \
    <(grep -vE '^(#|$)' "$repo/config/lonerism/config.toml") >&2; then
    fail "config/lonerism/config.toml differs from default/config.toml"
fi

# --- BEHAVIOUR ---

scratch="$(mktemp -d)"
shell="$scratch/shell"
log="$scratch/log"
person="$scratch/xdg/lonerism"
pid=""

cleanup() {
    [[ -n "$pid" ]] && kill "$pid" 2>/dev/null
    rm -rf "$scratch"
}
trap cleanup EXIT

mkdir -p "$shell/services" "$shell/assets" "$scratch/default" "$scratch/xdg"
cp "$repo/tests/services/config/shell.qml" "$shell/shell.qml"
cp "$repo/shell/services/Config.qml" "$repo/shell/services/Reporter.qml" \
    "$repo/tests/services/config/services/Notifications.qml" "$shell/services/"
cp "$repo/shell/assets/messages.json" "$shell/assets/"
cp "$repo/default/config.toml" "$scratch/default/"

ipc() {
    QT_QPA_PLATFORM=offscreen qs ipc -p "$shell/shell.qml" call rig "$@" >/dev/null
    sleep 0.3
}

save() {
    printf '%s\n' "$1" >"$person/config.toml"
    sleep 0.3
}

expect_value() {
    local actual
    actual="$(grep -oE "value $1 .*" "$log" | tail -n 1 | cut -d' ' -f3-)"
    [[ "$actual" == "$2" ]] || fail "$3: $1 is '$actual', expected '$2'"
}

expect_log() {
    grep -qF "$1" "$log" || fail "$2: no '$1' in the log"
}

expect_count() {
    local count
    count="$(grep -cF "$1" "$log" || true)"
    [[ "$count" -eq "$2" ]] || fail "$3: '$1' is in the log $count times, expected $2"
}

XDG_CONFIG_HOME="$scratch/xdg" QML2_IMPORT_PATH="$repo/bin/qml" QT_QPA_PLATFORM=offscreen \
    qs -p "$shell/shell.qml" --no-color >"$log" 2>&1 &
pid=$!
sleep 1

expect_value frame.width 6 "no directory"
expect_count "qml: config: " 0 "no directory"
[[ ! -e "$person" ]] || fail "no directory: the shell created it"

mkdir -p "$person"
sleep 0.3
save 'frame = { width = 8 }'
expect_value frame.width 8 "a file appearing with its directory"

printf '[frame]\nwidth = 9\n' >"$scratch/next"
mv "$scratch/next" "$person/config.toml"
sleep 0.3
expect_value frame.width 9 "an atomic replace"
save '[frame]
width = 7'
expect_value frame.width 7 "a write after a replace"

save '[frame]
width = "wide"
[bar]
clockSeconds = true'
expect_value frame.width 7 "an invalid key beside a valid one"
expect_value bar.clockSeconds true "an invalid key beside a valid one"
expect_log "error on line 2: frame.width" "an invalid key beside a valid one"

touch "$person/another"
sleep 0.3
expect_count "qml: config: Your config has an error on line 2: frame.width" 1 "another entry of the directory"

save '[frame]
width = 8'
before="$(grep -c "value frame.width" "$log" || true)"
mv "$person/config.toml" "$person/config.toml~"
printf '[frame]\nwidth = 9\n' >"$person/config.toml"
rm "$person/config.toml~"
sleep 0.3
expect_value frame.width 9 "a save through a backup"
[[ "$(grep -c "value frame.width" "$log" || true)" -eq $((before + 1)) ]] || fail "a save through a backup: the value passed through another"

save '[surface]
opacity = 5'
expect_log 'You can write only "theme" or 0 to 1' "a value out of range"
expect_value surface.opacity theme "a value out of range"

save '[surface]
opacity = nan'
expect_log 'error on line 2: surface.opacity' "a number that is not finite"
expect_value surface.opacity theme "a number that is not finite"

save 'frame = [1]'
expect_log 'error on line 1: frame. You can write only a table' "an array in place of a table"
expect_count "{line}" 0 "an array in place of a table"

save '[frame]
width = 3
broken ='
expect_log "config: Your config cannot be used" "a file that does not parse"
expect_value frame.width 6 "a file that does not parse"

save '[frame]
width = 9
color = 1'
expect_log "unknown key on line 3: frame.color" "an unknown key"
expect_value frame.width 9 "an unknown key"

ipc setLimit 5
expect_value frame.width 6 "a last valid value the rules no longer take"
expect_log "error on line 2: frame.width" "a last valid value the rules no longer take"
ipc setLimit 20
expect_value frame.width 9 "a value the rules take again"

ipc setTypo
expect_log "bar.clockDate is read with an unknown rule: mn" "an unknown rule"

rm "$person/config.toml"
sleep 0.3
expect_value frame.width 6 "a file removed"

expect_log "notification config: Config error" "a notification"
expect_count "inding loop" 0 "binding loops"

if [[ "$failures" -gt 0 ]]; then
    echo "--- log" >&2
    cat "$log" >&2
    exit 1
fi
echo "check-config: passed"
