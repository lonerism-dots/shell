#!/usr/bin/env bash
set -euo pipefail

printf 'slow-start\n' >> "$XDG_STATE_HOME/extension-test.log"
sleep 1
printf 'slow-end\n' >> "$XDG_STATE_HOME/extension-test.log"
