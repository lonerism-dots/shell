#!/usr/bin/env bash
# Checks the real Theme, Config and Reporter, under qs without a window, against
# a person's themes changing. Needs the build.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0

fail() {
    echo "FAIL: $1" >&2
    failures=$((failures + 1))
}

scratch="$(mktemp -d)"
shell="$scratch/shell"
log="$scratch/log"
themes="$scratch/xdg/lonerism/themes"
pid=""

cleanup() {
    [[ -n "$pid" ]] && kill "$pid" 2>/dev/null
    rm -rf "$scratch"
}
trap cleanup EXIT

mkdir -p "$shell/services" "$shell/assets" "$themes"
cp "$repo/tests/services/theme/shell.qml" "$shell/shell.qml"
cp "$repo/shell/services/Theme.qml" "$repo/shell/services/Config.qml" "$repo/shell/services/Reporter.qml" \
    "$repo/tests/services/theme/services/Notifications.qml" "$shell/services/"
cp "$repo/shell/assets/messages.json" "$shell/assets/"
cp -r "$repo/default" "$scratch/default"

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

# A theme of the person's.
theme() {
    mkdir -p "$themes/$1"
    manifest "$1" >"$themes/$1/manifest.json"
    colors "$2" >"$themes/$1/colors.toml"
    sleep 0.3
}

use() {
    printf '[appearance]\ntheme = "%s"\n' "$1" >"$scratch/xdg/lonerism/config.toml"
    sleep 0.3
}

state() {
    grep -oE 'state .*' "$log" | tail -n 1
}

expect_state() {
    [[ "$(state)" == *"$1"* ]] || fail "$2: '$(state)' has no '$1'"
}

expect_log() {
    grep -qF "$1" "$log" || fail "$2: no '$1' in the log"
}

expect_no_log() {
    if grep -qF "$1" "$log"; then
        fail "$2: '$1' in the log"
    fi
}

XDG_CONFIG_HOME="$scratch/xdg" QML2_IMPORT_PATH="$repo/bin/qml" QT_QPA_PLATFORM=offscreen \
    qs -p "$shell/shell.qml" --no-color >"$log" 2>&1 &
pid=$!
sleep 1

expect_state 'state flexoki-dark dark' "the default theme"
expect_log '"id":"flexoki-light"' "the list of themes"
expect_log '"author":"Steph Ango"' "the author of a shipped theme"
expect_no_log 'qml: theme: ' "the default theme"
expect_no_log 'qml: config: ' "the default theme"

use flexoki-light
expect_state 'state flexoki-light light' "a named theme"

theme mine '"white"'
expect_log '"id":"mine"' "a theme that appears"
use mine
expect_state 'state mine dark' "a named theme of the person"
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
expect_state 'state flexoki-light dark' "a person's theme hiding a shipped one"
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

printf '[appearance]\ntheme = "flexoki-dark"\ncolorStyle = "accent"\n' >"$scratch/xdg/lonerism/config.toml"
sleep 0.3
expect_state 'active=#da702c' "the accent color style"
printf '[appearance]\ntheme = "flexoki-dark"\ncolorStyle = "neutral"\n' >"$scratch/xdg/lonerism/config.toml"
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

contrast() {
    printf '[appearance]\ntheme = "flexoki-dark"\n[accessibility]\ncontrast = "%s"\n' "$1" >"$scratch/xdg/lonerism/config.toml"
    sleep 0.3
}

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

# Every shipped theme applies without a report.
for shipped in "$repo"/default/lonerism/themes/*/; do
    id="$(basename "$shipped")"
    use "$id"
    expect_state "state $id " "the shipped theme $id"
done
expect_no_log "$scratch/default/lonerism/themes" "the shipped themes"

kill "$pid"
wait "$pid" 2>/dev/null || true
pid=""

# A named theme that is broken from the start leaves the fallback.
theme broken '"nothing"'
use broken
XDG_CONFIG_HOME="$scratch/xdg" QML2_IMPORT_PATH="$repo/bin/qml" QT_QPA_PLATFORM=offscreen \
    qs -p "$shell/shell.qml" --no-color >"$log" 2>&1 &
pid=$!
sleep 1
expect_state 'state flexoki-dark dark' "a broken theme at the start"
expect_log 'No tone named nothing in the palette.' "a broken theme at the start"
expect_no_log 'inding loop' "a broken theme at the start"
count="$(grep -c 'qml: theme: .*No tone named nothing' "$log" || true)"
[[ "$count" -eq 1 ]] || fail "a broken theme at the start: $count reports of its one role without a tone"

if [[ "$failures" -gt 0 ]]; then
    echo "--- log" >&2
    cut -c1-200 "$log" >&2
    exit 1
fi
echo "check-theme: passed"
