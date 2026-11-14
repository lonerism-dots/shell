# shellcheck shell=bash

: "${repo:?}"
# shellcheck source-path=SCRIPTDIR source=../lib.sh
source "$repo/tests/lib.sh"

shell_pid=""
# The lines of `log` that earlier runs of the shell wrote.
run_start=0

# Copies the test shell, the services and default/lonerism into `scratch`,
# with `person` as the user's config directory, which nothing creates yet.
prepare_shell() {
    use_scratch
    shell="$scratch/shell"
    log="$scratch/log"
    person="$scratch/xdg/lonerism"
    mkdir -p "$shell/services" "$shell/assets" "$scratch/default" "$scratch/xdg"
    cp "$repo/tests/services/shell.qml" "$shell/"
    cp "$repo/shell/services/Config.qml" "$repo/shell/services/Reporter.qml" "$repo/shell/services/Theme.qml" \
        "$repo/tests/services/services/Notifications.qml" "$shell/services/"
    cp "$repo/shell/assets/messages.json" "$shell/assets/"
    cp -r "$repo/default/lonerism" "$scratch/default/"
}

# Starts the shell; the expectations then read only what this run logs.
start_shell() {
    run_start=0
    [[ ! -e "$log" ]] || run_start="$(wc -l <"$log")"
    XDG_CONFIG_HOME="$scratch/xdg" QML2_IMPORT_PATH="$repo/bin/qml" QT_QPA_PLATFORM=offscreen \
        qs -p "$shell/shell.qml" --no-color >>"$log" 2>&1 &
    shell_pid=$!
    started+=("$shell_pid")
    sleep 1
}

stop_shell() {
    stop "$shell_pid"
}

run_log() {
    tail -n "+$((run_start + 1))" "$log"
}

ipc() {
    QT_QPA_PLATFORM=offscreen qs ipc -p "$shell/shell.qml" call rig "$@" >/dev/null
    sleep 0.3
}

# Writes the user's config.toml.
save() {
    printf '%s\n' "$1" >"$person/config.toml"
    sleep 0.3
}

expect_value() {
    local actual
    actual="$(run_log | grep -oE "value $1 .*" | tail -n 1 | cut -d' ' -f3-)"
    [[ "$actual" == "$2" ]] || fail "$3: $1 is '$actual', expected '$2'"
}

state() {
    run_log | grep -oE 'state .*' | tail -n 1
}

expect_state() {
    [[ "$(state)" == *"$1"* ]] || fail "$2: '$(state)' has no '$1'"
}

# grep -q stops at the first match and tail then fails on a closed pipe, so it
# reads the run through a process substitution, whose status pipefail ignores.
expect_log() {
    grep -qF "$1" < <(run_log) || fail "$2: no '$1' in the log"
}

expect_no_log() {
    if grep -qF "$1" < <(run_log); then
        fail "$2: '$1' in the log"
    fi
}

expect_count() {
    local count
    count="$(run_log | grep -cF "$1" || true)"
    [[ "$count" -eq "$2" ]] || fail "$3: '$1' is in the log $count times, expected $2"
}
