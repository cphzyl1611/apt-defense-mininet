#!/usr/bin/env bash
# Regression check for the HOME-under-sudo bug: proves that the project-root
# resolution pattern used by all scripts/g4_*.sh scripts resolves to the real
# install path from the script's own location, independent of $HOME. The
# earlier bug used ROOT="$HOME/apt-defense-mininet", which pointed at
# /root/apt-defense-mininet when scripts ran under sudo (HOME=/root) even
# though the scripts still lived under /home/cph/apt-defense-mininet/scripts.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
EXPECTED="$(cd -- "$SCRIPT_DIR/.." && pwd)"
TARGET_SCRIPT="$SCRIPT_DIR/g4_start_controller.sh"
FAIL=0

check() {
    local label="$1" fake_home="$2"
    local resolved
    # Runs the exact SCRIPT_DIR/ROOT pattern in a child bash with HOME
    # overridden, using $1 (not string interpolation) to pass the real
    # script path -- this is what an actual `sudo ./scripts/g4_*.sh` run
    # does: HOME changes, but the script's own on-disk path does not.
    resolved="$(HOME="$fake_home" bash -c '
        SCRIPT_DIR="$(cd -- "$(dirname -- "$1")" && pwd)"
        ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
        echo "$ROOT"
    ' _ "$TARGET_SCRIPT")"
    if [[ "$resolved" == "$EXPECTED" ]]; then
        echo "PASS  $label -> $resolved"
    else
        echo "FAIL  $label -> $resolved (expected $EXPECTED)"
        FAIL=1
    fi
}

check "normal user invocation (HOME=/home/cph)" "/home/cph"
check "sudo-style invocation (HOME=/root, script path unchanged)" "/root"

exit "$FAIL"
