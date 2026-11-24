# shellcheck shell=bash
# Sourced by the check scripts in tests/ right after `set -euo pipefail`, which
# it inherits.

failures=0
scratch=""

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

# Makes the directory in `scratch`, removed on exit.
use_scratch() {
    scratch="$(mktemp -d)"
    trap 'rm -rf -- "$scratch"' EXIT
}

finish() {
    if ((failures > 0)); then
        echo "$failures checks failed" >&2
        exit 1
    fi
    echo "$(basename "$0" .sh): passed"
}
