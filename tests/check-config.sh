#!/usr/bin/env bash
# Checks how the real Config, Reporter and Theme, under qs without a window,
# take the user's files in XDG_CONFIG_HOME changing: config.toml, then themes.
# Needs the build.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=services/lib.sh
source "$repo/tests/services/lib.sh"

no_arguments "$@"

prepare_shell

# --- CONFIG FILE ---

start_shell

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
before="$(run_log | grep -c "value frame.width" || true)"
mv "$person/config.toml" "$person/config.toml~"
printf '[frame]\nwidth = 9\n' >"$person/config.toml"
rm "$person/config.toml~"
sleep 0.3
expect_value frame.width 9 "a save through a backup"
[[ "$(run_log | grep -c "value frame.width" || true)" -eq $((before + 1)) ]] || fail "a save through a backup: the value passed through another"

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

# --- THEMES ---

# The roles every theme gives, with `surface` as asked.
colors() {
    printf '[palette]\nblack = "#100f0f"\nwhite = "#FFFFFF"\n\n[roles]\nsurface = %s\n' "$1"
    for role in contentPrimary contentSecondary contentTertiary backdropHover backdropPress \
        backdropActive accent accentContent critical criticalContent; do
        printf '%s = "white"\n' "$role"
    done
}

manifest() {
    printf '{ "name": "%s", "version": "1.0.0", "scheme": "dark", "schemaVersion": 1 }\n' "$1"
}

# A user's theme.
theme() {
    mkdir -p "$themes/$1"
    manifest "$1" >"$themes/$1/manifest.json"
    colors "$2" >"$themes/$1/colors.toml"
    sleep 0.3
}

use() {
    save "$(printf '[appearance]\ntheme = "%s"' "$1")"
}

contrast() {
    save "$(printf '[appearance]\ntheme = "flexoki-dark"\n[accessibility]\ncontrast = "%s"' "$1")"
}

stop_shell
themes="$person/themes"
mkdir -p "$themes"
start_shell

use flexoki-light
expect_state 'state flexoki-light light' "a named theme"

theme mine '"white"'
expect_log '"id":"mine"' "a theme that appears"
use mine
expect_state 'state mine dark' "a named theme of the user"
expect_state '"surface":"#ffffff"' "tones in lower case"

colors '{ tone = "black", alpha = 0.5 }' >"$themes/mine/colors.toml"
sleep 0.3
expect_state '"surface":"#80100f0f"' "an edit with an alpha"

printf 'garbage' >"$themes/mine/colors.toml"
sleep 0.3
expect_log 'qml: theme: The theme colors' "colors that do not parse"
expect_state 'state mine dark' "colors that do not parse"
expect_state '"surface":"#80100f0f"' "colors that do not parse"

colors '{ tone = "black", alpha = 5 }' >"$themes/mine/colors.toml"
sleep 0.3
expect_log 'Expected an alpha from 0 to 1.' "an alpha out of range"
expect_state '"surface":"#80100f0f"' "an alpha out of range"

colors '"nothing"' >"$themes/mine/colors.toml"
sleep 0.3
expect_log 'No tone named nothing in the palette.' "a role without its tone"
expect_state '"surface":"#80100f0f"' "a role without its tone"

colors '"black"' | sed 's/^black = .*/black = "red"/' >"$themes/mine/colors.toml"
sleep 0.3
expect_log 'Expected a tone as #rrggbb.' "a tone that is no color"
expect_state '"surface":"#80100f0f"' "a tone that is no color"

colors '"black"' | grep -v '^accent = ' >"$themes/mine/colors.toml"
sleep 0.3
expect_log 'do not give the role roles.accent' "a missing role"
expect_state '"surface":"#80100f0f"' "a missing role"

colors '"black"' >"$themes/mine/colors.toml"
printf 'extra = "white"\n' >>"$themes/mine/colors.toml"
sleep 0.3
expect_log 'unknown role on line' "an unknown role"
expect_state '"surface":"#100f0f"' "an unknown role still applies"

printf '{ "name": "mine", "version": "1.0.0" }\n' >"$themes/mine/manifest.json"
sleep 0.3
expect_log 'it needs a scheme, light or dark' "a manifest without a scheme"
expect_state 'state mine dark' "a manifest without a scheme"

printf '{ "name": "mine", "version": "1.0.0", "scheme": "dark", "schemaVersion": 1, "author": 1 }\n' >"$themes/mine/manifest.json"
sleep 0.3
expect_log 'its author must be text' "an author that is not text"

printf '{ "name": "mine", "version": "1.0.0", "scheme": "dark", "schemaVersion": 1, "author": "Someone" }\n' >"$themes/mine/manifest.json"
sleep 0.3
expect_log '"author":"Someone","description":""' "an author without a description"

printf '{\n  "name": \n}\n' >"$themes/mine/manifest.json"
sleep 0.3
expect_log 'cannot be used: line 3' "a manifest that does not parse"
manifest mine >"$themes/mine/manifest.json"
sleep 0.3

mkdir -p "$themes/other"
printf '{ "name": "other" }\n' >"$themes/other/manifest.json"
sleep 0.3
expect_log 'other/manifest.json cannot be used: it needs a version. The theme is left out' "an invalid theme nobody asked for"
expect_no_log 'other/manifest.json cannot be used: it needs a version. The theme in force' "an invalid theme nobody asked for"
rm -rf "$themes/other"
sleep 0.3

theme flexoki-light '"black"'
use flexoki-light
expect_state 'state flexoki-light dark' "a user's theme hiding a shipped one"
rm -rf "$themes/flexoki-light"
sleep 0.3
expect_state 'state flexoki-light light' "a shipped theme coming back"

use missing
expect_log 'appearance.theme. You can write only the name of an installed theme' "a theme that does not exist"
expect_state 'state flexoki-light light' "a theme that does not exist keeps the last valid one"

touch "$themes/another"
sleep 0.3
expect_no_log 'inding loop' "binding loops"
expect_log 'notification theme: Theme error' "a notification"

printf '[appearance]\ntheme = "flexoki-dark"\ncolorStyle = "accent"\n' >"$person/config.toml"
sleep 0.3
expect_state 'active=#da702c' "the accent color style"
printf '[appearance]\ntheme = "flexoki-dark"\ncolorStyle = "neutral"\n' >"$person/config.toml"
sleep 0.3
expect_state 'active=#cecdc3' "the neutral color style"

printf '{ "name": "mine", "version": "1.0.0", "scheme": "dark", "schemaVersion": 2 }\n' >"$themes/mine/manifest.json"
use mine
expect_log 'it needs a newer Lonerism' "a theme of a newer schema"
printf '{ "name": "mine", "version": "1.0.0", "scheme": "dark", "schemaVersion": "x" }\n' >"$themes/mine/manifest.json"
sleep 0.3
expect_log 'it needs a schemaVersion, a whole number' "a schema that is no number"
printf '{ "name": "mine", "version": "1.0.0", "scheme": "dark" }\n' >"$themes/mine/manifest.json"
sleep 0.3
expect_log 'it needs a schemaVersion, a whole number' "a theme without a schema"
manifest mine >"$themes/mine/manifest.json"
sleep 0.3

contrast standard
expect_state 'primary=#cecdc3 secondary=#878580' "standard contrast"
expect_state 'surface=#f2100f0f' "standard contrast"
contrast auto
expect_state 'secondary=#878580' "auto contrast without a request of the system"
contrast more
expect_state 'primary=#cecdc3 secondary=#cecdc3 tertiary=#b3cecdc3' "more contrast"
expect_state 'surface=#f2100f0f' "more contrast"
contrast most
expect_state 'active=#ffffff primary=#ffffff secondary=#ffffff tertiary=#b3ffffff' "most contrast"
expect_state 'surface=#100f0f ' "most contrast"

stop_shell

# A named theme that is broken from the start leaves the fallback.
theme broken '"nothing"'
use broken
start_shell
expect_state 'state flexoki-dark dark' "a broken theme at the start"
expect_log 'No tone named nothing in the palette.' "a broken theme at the start"
expect_no_log 'inding loop' "a broken theme at the start"
count="$(run_log | grep -c 'qml: theme: .*No tone named nothing' || true)"
[[ "$count" -eq 1 ]] || fail "a broken theme at the start: $count reports of its one role without a tone"

finish
