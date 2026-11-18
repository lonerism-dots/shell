#!/usr/bin/env bash
# Needs the build.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=services/lib.sh
source "$repo/tests/services/lib.sh"

no_arguments "$@"

prepare_shell
generated="$state_home/lonerism/current/theme"
staging="$state_home/lonerism/next/theme"

# --- CONFIG FILE ---

start_shell

expect_value frame.width 6 "no directory"
expect_count "qml: config: " 0 "no directory"
[[ ! -e "$person" ]] || fail "no directory: the shell created it"

mkdir -p "$person"
sleep "$settle_seconds"
save 'frame = { width = 8 }'
expect_value frame.width 8 "a file appearing with its directory"

printf '[frame]\nwidth = 9\n' >"$scratch/next"
mv "$scratch/next" "$person/config.toml"
expect_value frame.width 9 "an atomic replace"
save '[frame]
width = 7'
expect_value frame.width 7 "a write after a replace"

save '[frame]
width = "wide"
[bar]
clockSeconds = true'
expect_value bar.clockSeconds true "an invalid key beside a valid one"
expect_log "error on line 2: frame.width" "an invalid key beside a valid one"
expect_value frame.width 6 "an invalid key beside a valid one"

touch "$person/another"
expect_count "qml: config: Your config has an error on line 2: frame.width" 1 "another entry of the directory"

save '[frame]
width = 8'
expect_value frame.width 8 "a save through a backup"
before="$(run_log | grep -c "value frame.width" || true)"
mv "$person/config.toml" "$person/config.toml~"
printf '[frame]\nwidth = 9\n' >"$person/config.toml"
rm "$person/config.toml~"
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
width = 9'
expect_value frame.width 9 "a valid file before one that does not parse"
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
expect_value frame.width 6 "a value the rules no longer take"
expect_log "error on line 2: frame.width" "a value the rules no longer take"
ipc setLimit 20
expect_value frame.width 9 "a value the rules take again"

ipc setTypo
expect_log "bar.clockDate is read with an unknown rule: mn" "an unknown rule"

rm "$person/config.toml"
expect_value frame.width 6 "a file removed"

expect_log "notification config: Config error" "a notification"
expect_count "inding loop" 0 "binding loops"

# --- THEMES ---

# A theme's colors, with `background` as asked: every color the shipped
# template of the shell names.
colors() {
    printf '[colors]\nbackground = "%s"\n' "$1"
    for name in foreground foregroundDim accent accentForeground error errorForeground; do
        printf '%s = "#FFFFFF"\n' "$name"
    done
}

# A template of the shell, with `surface` as asked.
template() {
    printf '[roles]\nsurface = %s\n' "$1"
    for role in contentPrimary contentSecondary contentTertiary backdropHover backdropPress \
        backdropActive accent accentContent critical criticalContent; do
        printf '%s = "{{ foreground }}"\n' "$role"
    done
}

manifest() {
    printf '{ "id": "%s", "name": "%s", "version": "1.0.0", "schemaVersion": 2 }\n' "$1" "$1"
}

# A user's theme, which takes the shared template of the shell.
theme() {
    mkdir -p "$themes/$1"
    manifest "$1" >"$themes/$1/manifest.json"
    colors "$2" >"$themes/$1/colors.toml"
}

use() {
    save "$(printf '[appearance]\ntheme = "%s"' "$1")"
}

# A user's theme that gives each shell role a color of its own, so the color
# style shows which role it takes.
distinct() {
    mkdir -p "$themes/distinct"
    manifest distinct >"$themes/distinct/manifest.json"
    cat >"$themes/distinct/colors.toml" <<'COLORS'
[colors]
ink = "#111111"
first = "#aa0000"
second = "#00aa00"
third = "#0000aa"
mark = "#aaaa00"
COLORS
    cat >"$themes/distinct/lonerism.toml.tpl" <<'TEMPLATE'
[roles]
surface = { color = "{{ ink }}", alpha = 0.5 }
contentPrimary = "{{ first }}"
contentSecondary = "{{ second }}"
contentTertiary = "{{ third }}"
backdropHover = "{{ ink }}"
backdropPress = "{{ ink }}"
backdropActive = "{{ ink }}"
accent = "{{ mark }}"
accentContent = "{{ ink }}"
critical = "{{ first }}"
criticalContent = "{{ ink }}"
TEMPLATE
}

style() {
    save "$(printf '[appearance]\ntheme = "distinct"\ncolorStyle = "%s"' "$1")"
}

stop_shell
themes="$person/themes"
mkdir -p "$themes"
start_shell

use flexoki-light
expect_state 'state flexoki-light ' "a named theme"
[[ -f "$generated/lonerism.toml" ]] || fail "a named theme: no generated lonerism.toml"
[[ ! -e "$staging" ]] || fail "a named theme: the staging directory stays"

mkdir -p "$themes/no-colors"
manifest no-colors >"$themes/no-colors/manifest.json"
use no-colors
expect_state 'state flexoki-dark ' "a theme without colors"
expect_no_log "$themes/no-colors/colors.toml" "a theme without colors"
rm -rf "$themes/no-colors"

theme mine '#100f0f'
use mine
expect_state 'state mine ' "a named theme of the user"
expect_state '"surface":"#e6100f0f"' "the shared template of the shell"
expect_state '"contentPrimary":"#ffffff"' "colors in lower case"

template '{ color = "{{ background }}", alpha = 0.5 }' >"$themes/mine/lonerism.toml.tpl"
expect_state '"surface":"#80100f0f"' "a template of the theme's own, once saved"

mkdir -p "$themes/.templates"
template '{ color = "{{ background }}", alpha = 0.25 }' >"$themes/.templates/lonerism.toml.tpl"
expect_no_log '"surface":"#40100f0f"' "a template of the theme before the user's shared one"
rm "$themes/mine/lonerism.toml.tpl"
expect_state '"surface":"#40100f0f"' "the user's shared template before the shipped one"
rm "$themes/.templates/lonerism.toml.tpl"
expect_state '"surface":"#e6100f0f"' "the shipped template once the user's is gone"

colors '#200f0f' >"$themes/mine/colors.toml"
expect_state '"surface":"#e6200f0f"' "colors, once saved"

printf 'garbage' >"$themes/mine/colors.toml"
expect_log 'qml: theme: The theme colors' "colors that do not parse"
expect_state 'state flexoki-dark ' "colors that do not parse give the shell the default"
wait_for grep -qF '{{ background }}' "$generated/lonerism.toml" || fail "colors that do not parse: the names are not left as they are"
expect_log 'Your current theme has an error in roles.surface: Expected a color as #rrggbb.' "a shell file the shell cannot use"
colors '#100f0f' >"$themes/mine/colors.toml"
expect_state 'state mine ' "colors fixed apply with no other change"

template '"{{ shade }}"' >"$themes/mine/lonerism.toml.tpl"
expect_state 'state flexoki-dark ' "a template naming a color the theme lacks"
wait_for grep -qF '"{{ shade }}"' "$generated/lonerism.toml" || fail "a template naming a color the theme lacks: the name is not left as it is"
expect_no_log 'shade' "a template naming a color the theme lacks"

printf 'shade = { hex = "#123456" }\n' >>"$themes/mine/colors.toml"
template '"{{ shade.hex }}"' >"$themes/mine/lonerism.toml.tpl"
expect_state '"surface":"#123456"' "a color's format"
template '"{{ shade.rgb }}"' >"$themes/mine/lonerism.toml.tpl"
expect_state 'state flexoki-dark ' "a format the color lacks"

template '{ color = "{{ background }}", alpha = 5 }' >"$themes/mine/lonerism.toml.tpl"
expect_log 'Expected an alpha from 0 to 1.' "an alpha out of range"

template '"#12345"' >"$themes/mine/lonerism.toml.tpl"
expect_log 'Expected a color as #rrggbb.' "a color the shell cannot read"

template '"{{ background }}"' | grep -v '^accent = ' >"$themes/mine/lonerism.toml.tpl"
expect_log 'does not give roles.accent' "a template missing a role"

template '"{{ background }}"' >"$themes/mine/lonerism.toml.tpl"
printf 'extra = "#ffffff"\n' >>"$themes/mine/lonerism.toml.tpl"
expect_log 'has an unknown role: roles.extra' "an unknown role"
expect_state '"surface":"#100f0f"' "an unknown role still applies"
rm "$themes/mine/lonerism.toml.tpl"
expect_state '"surface":"#e6100f0f"' "the shared template once the theme's is gone"

printf '{ "id": "mine", "name": "mine" }\n' >"$themes/mine/manifest.json"
expect_log 'it needs a version' "a manifest without a version"
expect_state 'state flexoki-dark ' "a manifest without a version gives the default"

printf '{ "id": "mine", "name": "mine", "version": "1.0.0", "schemaVersion": 2, "author": 1 }\n' >"$themes/mine/manifest.json"
expect_log 'its author must be text' "an author that is not text"

printf '{\n  "id": \n}\n' >"$themes/mine/manifest.json"
expect_state 'state flexoki-dark ' "a manifest that does not parse gives no id"
manifest mine >"$themes/mine/manifest.json"
expect_state 'state mine ' "a manifest fixed"

mkdir -p "$themes/other"
printf '{ "id": "other", "name": "other" }\n' >"$themes/other/manifest.json"
expect_no_log 'other/manifest.json' "an invalid theme nobody asked for"
rm -rf "$themes/other"
sleep "$settle_seconds"

use flexoki-light
expect_state 'state flexoki-light ' "a shipped theme"
theme flexoki-light '#100f0f'
expect_state '"surface":"#f2100f0f"' "a user's files before a shipped theme's of the same id"
rm -rf "$themes/flexoki-light"
expect_state 'state flexoki-light ' "a shipped theme coming back"
expect_state '"surface":"#f2fffcf0"' "a shipped theme coming back"

mkdir -p "$themes/tweaks"
cp "$scratch/default/lonerism/themes/flexoki-light/manifest.json" "$themes/tweaks/"
template '{ color = "{{ background }}", alpha = 0.5 }' >"$themes/tweaks/lonerism.toml.tpl"
expect_state '"surface":"#80fffcf0"' "a user's template for a shipped theme of the same id"
expect_state 'state flexoki-light ' "a user's directory with a shipped theme's manifest"
colors '#100f0f' >"$themes/tweaks/colors.toml"
expect_state '"surface":"#80100f0f"' "a user's colors for a shipped theme of the same id"
rm -rf "$themes/tweaks"
expect_state '"surface":"#f2fffcf0"' "a shipped theme without the user's files"

mkdir -p "$themes/flexoki-light"
template '{ color = "{{ background }}", alpha = 0.25 }' >"$themes/flexoki-light/lonerism.toml.tpl"
expect_no_log '"surface":"#40fffcf0"' "a directory without a manifest"
rm -rf "$themes/flexoki-light"

mkdir -p "$themes/some-directory"
manifest elsewhere >"$themes/some-directory/manifest.json"
colors '#300f0f' >"$themes/some-directory/colors.toml"
use elsewhere
expect_state 'state elsewhere ' "a theme in a directory of another name"
mv "$themes/some-directory" "$themes/renamed"
sleep "$settle_seconds"
expect_state '"surface":"#e6300f0f"' "a theme whose directory is renamed"
cp -r "$themes/renamed" "$themes/copy"
expect_log 'More than one theme directory gives the id elsewhere' "two directories of one id"
rm -rf "$themes/copy"
sleep "$settle_seconds"
manifest 'Not-An-Id' >"$themes/renamed/manifest.json"
expect_state 'state flexoki-dark ' "an id with capital letters"
rm -rf "$themes/renamed"

use mine
expect_state 'state mine ' "a theme before a directory without a manifest"
mkdir -p "$themes/loose"
colors '#100f0f' >"$themes/loose/colors.toml"
use loose
expect_state 'state flexoki-dark ' "a directory without a manifest is no theme"
rm -rf "$themes/loose"

theme bare '#100f0f'
mv "$scratch/default/lonerism/themes/.templates/lonerism.toml.tpl" "$scratch/shell-template"
use bare
expect_state 'state flexoki-dark ' "a theme without a template of the shell gives the shell the default"
expect_no_log "$themes/bare" "a theme without a template of the shell"
mv "$scratch/shell-template" "$scratch/default/lonerism/themes/.templates/lonerism.toml.tpl"
expect_state 'state bare ' "a template of the shell coming back"

use missing
expect_log 'appearance.theme. You can write only the name of an installed theme' "a theme that does not exist"
expect_state 'state flexoki-dark ' "a theme that does not exist gives the default"
use mine
expect_state 'state mine ' "a theme after one that does not exist"
rm -rf "$themes/bare"

touch "$themes/another"
expect_no_log 'inding loop' "binding loops"
expect_log 'notification theme: Theme error' "a notification"

# -- Apps --

printf 'background {{ background }}\nforeground {{ foreground }}\n' >"$themes/.templates/app.conf.tpl"
wait_for grep -qx 'background #100f0f' "$generated/app.conf" || fail "a template of an app: $(cat "$generated/app.conf" 2>&1)"

printf 'other {{ other }}\n' >"$themes/.templates/other.conf.tpl"
printf 'other = "#000001"\n' >>"$themes/mine/colors.toml"
wait_for grep -qx 'other #000001' "$generated/other.conf" || fail "a second app: $(cat "$generated/other.conf" 2>&1)"
sed -i 's/#000001/#000002/' "$themes/mine/colors.toml"
wait_for grep -qx 'other #000002' "$generated/other.conf" || fail "a color changed: $(cat "$generated/other.conf" 2>&1)"
rm "$themes/.templates/other.conf.tpl"
colors '#100f0f' >"$themes/mine/colors.toml"
wait_for test ! -e "$generated/other.conf" || fail "a second app removed: other.conf stays"

use flexoki-light
wait_for grep -qx 'background #fffcf0' "$generated/app.conf" || fail "an app with the next theme: $(cat "$generated/app.conf" 2>&1)"

printf 'background {{ shade }}\n' >"$themes/.templates/app.conf.tpl"
wait_for grep -qx 'background {{ shade }}' "$generated/app.conf" || fail "an app's template naming a color the theme lacks: $(cat "$generated/app.conf" 2>&1)"

printf 'background {{ background }}\n' >"$themes/.templates/app.conf.tpl"
wait_for grep -qx 'background #fffcf0' "$generated/app.conf" || fail "an app's template fixed"
template '"{{ shade }}"' >"$themes/mine/lonerism.toml.tpl"
use mine
wait_for grep -qx 'background #100f0f' "$generated/app.conf" || fail "a template of the shell that breaks: the apps stay behind"
expect_state 'state flexoki-dark ' "a template of the shell that breaks gives the shell the default"
rm "$themes/mine/lonerism.toml.tpl"
expect_state 'state mine ' "a template of the shell fixed"

printf 'locked {{ background }}\n' >"$themes/.templates/locked.conf.tpl"
wait_for test -f "$generated/locked.conf" || fail "a template of an app before it is locked"
chmod 000 "$themes/.templates/locked.conf.tpl"
use flexoki-light
expect_state 'state flexoki-light ' "a template that cannot be read"
wait_for test ! -e "$generated/locked.conf" || fail "a template that cannot be read: its file stays"
expect_no_log 'qml: theme: The template' "a template that cannot be read"
rm -f "$themes/.templates/locked.conf.tpl"

rm "$themes/.templates/app.conf.tpl"
wait_for test ! -e "$generated/app.conf" || fail "a template removed: app.conf stays"

# -- Restart --

expect_state 'state flexoki-light ' "the theme before a restart"
sleep "$settle_seconds"
modified="$(stat -c %Y "$generated/lonerism.toml")"
sleep 1
stop_shell
start_shell
expect_state 'state flexoki-light ' "a restart"
[[ "$(stat -c %Y "$generated/lonerism.toml")" != "$modified" ]] || fail "a restart: the files are not generated again"

stop_shell
use mine
start_shell
expect_state 'state mine ' "a theme changed while the shell was off"

stop_shell
colors '#400f0f' >"$themes/mine/colors.toml"
start_shell
expect_state '"surface":"#e6400f0f"' "colors changed while the shell was off"
colors '#100f0f' >"$themes/mine/colors.toml"
expect_state '"surface":"#e6100f0f"' "colors changed back"

stop_shell
rm -rf "$generated"
start_shell
expect_state 'state mine ' "a start without generated files"
wait_for test -f "$generated/lonerism.toml" || fail "a start without generated files: nothing generated"

# -- Snippets --

snippets="$person/snippets/themes"
ran_file="$scratch/ran"
mkdir -p "$snippets"

# A script `1` that adds its name to `ran_file` and then runs `2`. It appears
# whole, so the shell never sees it half written.
snippet() {
    printf '#!/usr/bin/env bash\necho %s >>"%s"\n%s\n' "$1" "$ran_file" "${2:-}" >"$scratch/next"
    chmod +x "$scratch/next"
    mv "$scratch/next" "$snippets/$1"
}

ran() {
    tr '\n' ' ' <"$ran_file" 2>/dev/null || true
}

ran_is() {
    [[ "$(ran)" == "$1" ]]
}

expect_ran() {
    wait_for ran_is "$1" || fail "$2: the scripts ran as '$(ran)', expected '$1'"
}

snippet first
snippet second
printf 'first\n\nsecond\n' >"$snippets/init.txt"
sleep "$settle_seconds"
expect_ran '' "a list before a theme is applied"
use flexoki-light
expect_ran 'first second ' "the scripts in the list's order"

use mine
expect_ran 'first second first second ' "a theme applied"

snippet second 'exit 3'
use flexoki-light
expect_log "$snippets/second ended with code 3" "a script that fails"

printf 'first\nghost\n' >"$snippets/init.txt"
use mine
expect_log "$snippets/ghost cannot be started" "a script that is not there"

printf 'echo plain\n' >"$snippets/plain"
printf 'plain\n' >"$snippets/init.txt"
use flexoki-light
expect_log "$snippets/plain cannot be started" "a script that is not executable"

mkdir -p "$scratch/default/lonerism/snippets/themes"
snippet shipped
mv "$snippets/shipped" "$scratch/default/lonerism/snippets/themes/"
printf 'shipped\n' >"$snippets/init.txt"
use mine
expect_log "$snippets/shipped cannot be started" "a script only among the shipped files"

snippet slow 'sleep 2'
printf 'slow\nfirst\n' >"$snippets/init.txt"
: >"$ran_file"
use flexoki-light
expect_ran 'slow ' "a slow script"
use mine
expect_ran 'slow slow first ' "a theme applied while a script runs"
rm "$snippets/init.txt"

# -- Color Style --

distinct
style accent
expect_state 'state distinct active=#aaaa00' "the accent color style"
style neutral
expect_state 'active=#aa0000' "the neutral color style"

# -- Schema --

printf '{ "id": "mine", "name": "mine", "version": "1.0.0", "schemaVersion": 3 }\n' >"$themes/mine/manifest.json"
use mine
expect_log 'it needs a newer Lonerism' "a theme of a newer schema"
printf '{ "id": "mine", "name": "mine", "version": "1.0.0", "schemaVersion": "x" }\n' >"$themes/mine/manifest.json"
expect_log 'it needs a schemaVersion, a whole number' "a schema that is no number"
use distinct
expect_state 'state distinct ' "a theme after one without a schema"
printf '{ "id": "mine", "name": "mine", "version": "1.0.0" }\n' >"$themes/mine/manifest.json"
use mine
expect_log 'it needs a schemaVersion, a whole number' "a theme without a schema"
manifest mine >"$themes/mine/manifest.json"
expect_state 'state mine ' "a schema fixed"

# -- Roles --

use distinct
expect_state 'primary=#aa0000 secondary=#00aa00 tertiary=#0000aa' "each content role"
expect_state 'surface=#80111111' "the surface role"

# -- Broken at Start --

stop_shell

# A named theme that is broken from the start gives the fallback.
mkdir -p "$themes/broken"
manifest broken >"$themes/broken/manifest.json"
printf 'garbage' >"$themes/broken/colors.toml"
use broken
start_shell
expect_state 'state flexoki-dark ' "a broken theme at the start"
expect_log 'broken/colors.toml cannot be used' "a broken theme at the start"
expect_no_log 'inding loop' "a broken theme at the start"
count="$(run_log | grep -c 'qml: theme: .*broken/colors.toml cannot be used' || true)"
[[ "$count" -eq 1 ]] || fail "a broken theme at the start: $count reports of its colors"
colors '#100f0f' >"$themes/broken/colors.toml"
expect_state 'state broken ' "a theme broken at the start, once fixed"

finish
