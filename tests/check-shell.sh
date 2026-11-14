#!/usr/bin/env bash
# Needs the build.
set -euo pipefail

# #TODO: Why the hell check by hand what a single run in sway doesn't reach:
# Hyprland, input, animations, screens, lazy content, rendering, etc.

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$repo/tests/lib.sh"
# How long the check watches the shell after it loads, in seconds.
run_seconds=5

# How each message that an environment without Hyprland and system services
# always logs begins after its level, up to any detail that varies.
expected=(
    "\$HYPRLAND_INSTANCE_SIGNATURE is unset. Cannot connect to hyprland."
    'qml: other: No supported compositor: window options are unknown.'
    'qt.qpa.services: Failed to register with host portal '
    'quickshell.dbus.objectmanager: Failed to create DBusObjectManagerInterface for "org.bluez" "/" : '
    'quickshell.dbus: Could not launch service org.freedesktop.UPower.PowerProfiles: '
    'quickshell.service.powerprofiles: Could not start PowerProfilesDaemon. The PowerProfiles service will not work.'
    'quickshell.network: Network will not work. Could not find an available backend.'
)
level='^ *(WARN|ERROR|CRIT|FATAL)[: ] ?(.*)$'

no_arguments "$@"

if ! command -v sway >/dev/null; then
    echo "check-shell.sh: sway not found — install sway." >&2
    exit 1
fi

use_scratch
log="$scratch/shell.log"

mkdir -m 700 "$scratch/runtime"
mkdir -p "$scratch/config" "$scratch/state" "$scratch/cache" "$scratch/data"
: >"$scratch/sway.conf"
# The interface font, where an installation puts it.
mkdir -p "$scratch/data/fonts"
cp "$repo/assets/GoogleSansFlex/GoogleSansFlex.ttf" "$scratch/data/fonts/"
export XDG_RUNTIME_DIR="$scratch/runtime" XDG_CONFIG_HOME="$scratch/config" \
    XDG_STATE_HOME="$scratch/state" XDG_CACHE_HOME="$scratch/cache" XDG_DATA_HOME="$scratch/data"
unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE SWAYSOCK

# A session bus and a system bus of its own with no service directories, so
# nothing the shell asks for starts on them or reaches the system the check
# runs on. The system services the shell looks for are then absent everywhere.
bus() {
    cat >"$scratch/$1-bus.conf" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>$1</type>
  <listen>unix:path=$scratch/$1-bus</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF
    dbus-daemon --config-file="$scratch/$1-bus.conf" --fork --print-pid
}
for kind in session system; do
    pid="$(bus "$kind")"
    started+=("$pid")
done
export DBUS_SESSION_BUS_ADDRESS="unix:path=$scratch/session-bus" \
    DBUS_SYSTEM_BUS_ADDRESS="unix:path=$scratch/system-bus"

WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
    sway --config "$scratch/sway.conf" >"$scratch/sway.log" 2>&1 &
started+=("$!")

socket=""
sway_socket() {
    socket="$(find "$XDG_RUNTIME_DIR" -maxdepth 1 -name 'wayland-*' ! -name '*.lock' -printf '%f' -quit)"
    [[ -n "$socket" ]]
}
if ! wait_for sway_socket; then
    echo "check-shell.sh: sway did not start" >&2
    cat "$scratch/sway.log" >&2
    exit 1
fi

WAYLAND_DISPLAY="$socket" QML2_IMPORT_PATH="$repo/bin/qml" \
    qs -p "$repo/shell" --no-color >"$log" 2>&1 &
shell_pid=$!
started+=("$shell_pid")
wait_for grep -qF 'Configuration Loaded' "$log" || fail "the shell did not load"
sleep "$run_seconds"

kill -0 "$shell_pid" 2>/dev/null || fail "the shell stopped"

while IFS= read -r line; do
    [[ "$line" =~ $level ]] || continue
    message="${BASH_REMATCH[2]}"
    for known in ${expected[@]+"${expected[@]}"}; do
        [[ "$message" == "$known"* ]] && continue 2
    done
    fail "the shell logged: $line"
done <"$log"

finish
