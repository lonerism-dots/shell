# shellcheck shell=bash
# Sourced by the check scripts in tests/ right after `set -euo pipefail`, which
# it inherits.

failures=0
# The longest a check waits for something to happen, in seconds: the default of
# QSignalSpy::wait, which tests/backend waits with.
wait_seconds=5
poll_seconds=0.05
scratch=""
# The log the check reads, printed when it fails.
log=""
# The processes a check started, stopped on exit, the last first.
started=()

fail() {
    echo "FAIL: $1" >&2
    failures=$((failures + 1))
}

# Exits with the usage line when the script got an argument: no check takes one.
no_arguments() {
    if (($# != 0)); then
        echo "usage: tests/$(basename "$0")" >&2
        exit 2
    fi
}

wait_for() {
    local deadline=$((${EPOCHREALTIME//[!0-9]/} + wait_seconds * 1000000))
    until "$@"; do
        ((${EPOCHREALTIME//[!0-9]/} < deadline)) || return 1
        sleep "$poll_seconds"
    done
}

# Makes the directory in `scratch`, removed on exit after the processes stop.
use_scratch() {
    scratch="$(mktemp -d)"
    trap stop_all EXIT
}

stop_all() {
    local index
    for ((index = ${#started[@]} - 1; index >= 0; index--)); do
        kill "${started[index]}" 2>/dev/null || true
    done
    [[ -z "$scratch" ]] || rm -rf "$scratch"
}

# Stops one started process before the check ends.
stop() {
    local pid="$1" index
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    for index in "${!started[@]}"; do
        [[ "${started[index]}" != "$pid" ]] || unset 'started[index]'
    done
    started=(${started[@]+"${started[@]}"})
}

# Exits with the result; on a failure, prints the log first, if there is one.
finish() {
    if ((failures > 0)); then
        if [[ -n "$log" ]]; then
            echo "--- log" >&2
            cat "$log" >&2
        fi
        echo "$failures checks failed" >&2
        exit 1
    fi
    echo "$(basename "$0" .sh): passed"
}
