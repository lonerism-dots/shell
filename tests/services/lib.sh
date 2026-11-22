# shellcheck shell=bash

: "${repo:?}"
# shellcheck source-path=SCRIPTDIR source=../lib.sh
source "$repo/tests/lib.sh"

settle_seconds=0.3
shell_pid=""
# The lines of `log` that earlier runs of the shell wrote.
run_start=0

# Copies the test shell, the services and default/lonerism into `scratch`,
# with `person` as the user's config directory, which nothing creates yet, and
# `state_home` as XDG_STATE_HOME.
prepare_shell() {
    use_scratch
    shell="$scratch/shell"
    log="$scratch/log"
    person="$scratch/xdg/lonerism"
    state_home="$scratch/state"
    mkdir -p "$shell/services" "$shell/assets" "$scratch/default" "$scratch/xdg"
    cp "$repo/tests/services/shell.qml" "$shell/"
    cp "$repo/shell/services/Config.qml" "$repo/shell/services/Files.qml" "$repo/shell/services/Paths.qml" "$repo/shell/services/Reporter.qml" "$repo/shell/services/Templating.qml" "$repo/shell/services/Theme.qml" "$repo/shell/services/Theming.qml" \
        "$repo/tests/services/services/Notifications.qml" "$shell/services/"
    cp "$repo/shell/assets/messages.json" "$shell/assets/"
    cp -r "$repo/default/lonerism" "$scratch/default/"
}

# Starts the shell; the expectations then read only what this run logs.
start_shell() {
    run_start=0
    [[ ! -e "$log" ]] || run_start="$(wc -l <"$log")"
    XDG_CONFIG_HOME="$scratch/xdg" XDG_STATE_HOME="$state_home" QML2_IMPORT_PATH="$repo/bin/qml" QT_QPA_PLATFORM=offscreen \
        qs -p "$shell/shell.qml" --no-color >>"$log" 2>&1 &
    shell_pid=$!
    started+=("$shell_pid")
    if ! wait_for logged 'Configuration Loaded'; then
        fail "the shell did not load"
        finish
    fi
}

stop_shell() {
    stop "$shell_pid"
}

run_log() {
    tail -n "+$((run_start + 1))" "$log"
}

# grep -q stops at the first match and tail then fails on a closed pipe, so it
# reads the run through a process substitution, whose status pipefail ignores.
logged() {
    grep -qF "$1" < <(run_log)
}

count_of() {
    grep -cF "$1" < <(run_log) || true
}

value_of() {
    run_log | grep -oE "value $1 .*" | tail -n 1 | cut -d' ' -f3-
}

state() {
    run_log | grep -oE 'state .*' | tail -n 1
}

ipc() {
    QT_QPA_PLATFORM=offscreen qs ipc -p "$shell/shell.qml" call rig "$@" >/dev/null
}

# Writes the user's config.toml.
save() {
    printf '%s\n' "$1" >"$person/config.toml"
}

# An expectation that something stays as it is comes after one that shows the
# shell took the change, or after `settle_seconds` when nothing shows it.

expect_value() {
    wait_for value_is "$1" "$2" || fail "$3: $1 is '$(value_of "$1")', expected '$2'"
}

value_is() {
    [[ "$(value_of "$1")" == "$2" ]]
}

expect_state() {
    wait_for state_has "$1" || fail "$2: '$(state)' has no '$1'"
}

state_has() {
    [[ "$(state)" == *"$1"* ]]
}

expect_log() {
    wait_for logged "$1" || fail "$2: no '$1' in the log"
}

expect_no_log() {
    sleep "$settle_seconds"
    if logged "$1"; then
        fail "$2: '$1' in the log"
    fi
}

expect_count() {
    local count
    (($2 == 0)) || wait_for count_reaches "$1" "$2" || true
    sleep "$settle_seconds"
    count="$(count_of "$1")"
    [[ "$count" -eq "$2" ]] || fail "$3: '$1' is in the log $count times, expected $2"
}

count_reaches() {
    (($(count_of "$1") >= $2))
}
