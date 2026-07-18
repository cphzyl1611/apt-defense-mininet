#!/usr/bin/env bash
set -uo pipefail

ROOT="$HOME/apt-defense-mininet"

if [[ ! -f "$ROOT/.active_g2_run" ]]; then
    echo "ERROR: no active G2 run recorded ($ROOT/.active_g2_run missing)"
    exit 10
fi

RUN_ID="$(cat "$ROOT/.active_g2_run")"
OUT="$ROOT/evidence/$RUN_ID"

if [[ ! -f "$OUT/controller.pid" ]]; then
    echo "ERROR: no PID file for run $RUN_ID at $OUT/controller.pid"
    exit 11
fi

PID="$(cat "$OUT/controller.pid")"

if ! kill -0 "$PID" 2>/dev/null; then
    echo "PID $PID (run $RUN_ID) is not running. Nothing to stop."
    echo "ALREADY_STOPPED" > "$OUT/stop_result.txt"
    exit 0
fi

# Confirm this PID is actually the expected Floodlight command before
# signaling anything, so we never touch an unrelated process.
CMDLINE="$(tr '\0' ' ' < "/proc/$PID/cmdline" 2>/dev/null || true)"
if [[ "$CMDLINE" != *"target/floodlight.jar"* ]]; then
    echo "REFUSING TO STOP: PID $PID does not look like the expected Floodlight process."
    echo "cmdline was: $CMDLINE"
    echo "REFUSED_UNEXPECTED_CMDLINE: $CMDLINE" > "$OUT/stop_result.txt"
    exit 12
fi

{
    echo "STOP_REQUESTED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "PID=$PID"
    echo "CMDLINE=$CMDLINE"
} > "$OUT/stop_result.txt"

echo "Sending SIGTERM to PID $PID ($RUN_ID)..."
kill -TERM "$PID" 2>/dev/null || true

WAITED=0
while kill -0 "$PID" 2>/dev/null && [[ "$WAITED" -lt 15 ]]; do
    sleep 1
    WAITED=$((WAITED + 1))
done

if kill -0 "$PID" 2>/dev/null; then
    echo "Process still alive after ${WAITED}s; sending SIGKILL as bounded escalation."
    kill -KILL "$PID" 2>/dev/null || true
    sleep 2
fi

if kill -0 "$PID" 2>/dev/null; then
    echo "STOP_FAILED: PID $PID still alive after SIGKILL" | tee -a "$OUT/stop_result.txt"
    exit 13
fi

{
    echo "STOPPED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "FINAL_STATE=stopped"
} >> "$OUT/stop_result.txt"

echo "Controller (PID $PID, run $RUN_ID) stopped cleanly."
cat "$OUT/stop_result.txt"
