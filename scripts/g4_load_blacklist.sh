#!/usr/bin/env bash
# Load or remove blacklist.fre using the released FRESCO mechanism: place
# (or remove) the file in fresco_apps/enable/, then the controller must be
# (re)started for the change to take effect -- FRESCO only parses
# fresco_apps/enable/*.fre once, in FP_FloodlightRTE.startUp(). There is no
# REST/CLI/dynamic-reload mechanism in the released source (confirmed by
# source audit, docs/g4_blacklist_audit.md).
#
# Usage: g4_load_blacklist.sh <load|remove>
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SRC="$ROOT/controller/fresco-adapted"
UPSTREAM="$ROOT/upstream/fresco-floodlight"
ACTION="${1:?usage: g4_load_blacklist.sh <load|remove>}"

if [[ ! -f "$ROOT/.active_g4_run" ]]; then
    echo "ERROR: no active G4 run recorded. Start the controller first."
    exit 10
fi
RUN_ID="$(cat "$ROOT/.active_g4_run")"
OUT="$ROOT/evidence/$RUN_ID"
mkdir -p "$OUT"

# Stop the controller first if it is running (safe PID-identity-checked stop,
# same pattern as G2/G3 -- no pkill/killall, never touch an unrelated PID).
if [[ -f "$OUT/controller.pid" ]]; then
    PID="$(cat "$OUT/controller.pid")"
    if kill -0 "$PID" 2>/dev/null; then
        CMDLINE="$(tr '\0' ' ' < "/proc/$PID/cmdline" 2>/dev/null || true)"
        if [[ "$CMDLINE" == *"target/floodlight.jar"* ]]; then
            echo "Stopping controller PID $PID before toggling application state..."
            kill -TERM "$PID" 2>/dev/null || true
            WAITED=0
            while kill -0 "$PID" 2>/dev/null && [[ "$WAITED" -lt 15 ]]; do
                sleep 1
                WAITED=$((WAITED + 1))
            done
            if kill -0 "$PID" 2>/dev/null; then
                kill -KILL "$PID" 2>/dev/null || true
                sleep 2
            fi
        else
            echo "REFUSING TO STOP: PID $PID cmdline does not match expected Floodlight process: $CMDLINE"
            exit 12
        fi
    fi
fi

case "$ACTION" in
    load)
        cp "$UPSTREAM/fresco_apps/blacklist.fre" "$SRC/fresco_apps/enable/blacklist.fre"
        cp "$UPSTREAM/fresco_apps/blacklist.fre" "$OUT/application_source_snapshot.fre"
        echo "LOADED: fresco_apps/enable/blacklist.fre"
        ;;
    remove)
        rm -f "$SRC/fresco_apps/enable/blacklist.fre"
        echo "REMOVED: fresco_apps/enable/blacklist.fre"
        ;;
    *)
        echo "ERROR: unknown action '$ACTION' (expected load|remove)"
        exit 13
        ;;
esac

{
    echo "ACTION=$ACTION"
    echo "TIMESTAMP_UTC=$(date -u --iso-8601=seconds)"
    echo "ENABLE_DIR_CONTENTS=$(ls "$SRC/fresco_apps/enable" | tr '\n' ',')"
    if [[ -f "$SRC/fresco_apps/enable/blacklist.fre" ]]; then
        echo "BLACKLIST_FILE_PRESENT=yes"
        echo "BLACKLIST_FILE_SHA256=$(sha256sum "$SRC/fresco_apps/enable/blacklist.fre" | awk '{print $1}')"
        echo "UPSTREAM_BLACKLIST_SHA256=$(sha256sum "$UPSTREAM/fresco_apps/blacklist.fre" | awk '{print $1}')"
    else
        echo "BLACKLIST_FILE_PRESENT=no"
    fi
} | tee -a "$OUT/application_audit.txt"

echo "Controller is now stopped. Start it again with:"
echo "  ./scripts/g4_start_controller.sh <state>"
