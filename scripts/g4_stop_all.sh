#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

if [[ ! -f "$ROOT/.active_g4_run" ]]; then
    echo "ERROR: no active G4 run recorded."
    exit 10
fi
RUN_ID="$(cat "$ROOT/.active_g4_run")"
OUT="$ROOT/evidence/$RUN_ID"
RESULT="$OUT/cleanup-result.txt"
: > "$RESULT"

log() {
    echo "$1" | tee -a "$RESULT"
}

log "CLEANUP_STARTED_AT_UTC=$(date -u --iso-8601=seconds)"

log "--- sudo mn -c (requires a real terminal; run separately if this fails) ---"
sudo mn -c 2>&1 | tee -a "$RESULT"

if [[ -f "$OUT/controller.pid" ]]; then
    PID="$(cat "$OUT/controller.pid")"
    if kill -0 "$PID" 2>/dev/null; then
        CMDLINE="$(tr '\0' ' ' < "/proc/$PID/cmdline" 2>/dev/null || true)"
        if [[ "$CMDLINE" == *"target/floodlight.jar"* ]]; then
            log "Sending SIGTERM to controller PID $PID"
            kill -TERM "$PID" 2>/dev/null || true
            WAITED=0
            while kill -0 "$PID" 2>/dev/null && [[ "$WAITED" -lt 15 ]]; do
                sleep 1
                WAITED=$((WAITED + 1))
            done
            if kill -0 "$PID" 2>/dev/null; then
                log "Controller still alive after ${WAITED}s; sending SIGKILL as bounded escalation."
                kill -KILL "$PID" 2>/dev/null || true
                sleep 2
            fi
        else
            log "REFUSING TO STOP: PID $PID cmdline does not match expected Floodlight process: $CMDLINE"
        fi
    else
        log "Controller PID $PID already not running."
    fi
else
    log "No controller.pid file found for this run."
fi

# Restore fresco_apps/enable/ to its pre-G4 state (no .fre apps active),
# consistent with State C already having removed blacklist.fre.
SRC="$ROOT/controller/fresco-adapted"
if [[ -f "$SRC/fresco_apps/enable/blacklist.fre" ]]; then
    rm -f "$SRC/fresco_apps/enable/blacklist.fre"
    log "Removed leftover fresco_apps/enable/blacklist.fre"
fi

sleep 1
log "--- Port check after cleanup ---"
if ss -ltn 2>&1 | grep -qE ':6653|:8080'; then
    ss -ltnp 2>&1 | grep -E ':6653|:8080' | tee -a "$RESULT"
    log "PORTS_STILL_BOUND=yes"
else
    log "PORTS_STILL_BOUND=no"
fi

log "--- Stale bridge check ---"
if command -v ovs-vsctl >/dev/null 2>&1; then
    BRIDGES="$(sudo ovs-vsctl list-br 2>&1)"
    log "REMAINING_BRIDGES=[$BRIDGES]"
else
    log "ovs-vsctl not available for bridge check"
fi

log "CLEANUP_FINISHED_AT_UTC=$(date -u --iso-8601=seconds)"

echo
echo "Cleanup result written to: $RESULT"
cat "$RESULT"
