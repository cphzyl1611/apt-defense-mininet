#!/usr/bin/env bash
# Start (or restart) the Floodlight/FRESCO controller for Gate G4.
# Reuses the successful G2/G3 startup method exactly (explicit Java 8, run
# from controller/fresco-adapted, -XX:PreBlockSpin=8 omitted, proxy vars
# unset only for this process). Reuses one RUN_ID/evidence-dir across all
# three experiment states; controller.log is appended, not overwritten, so
# it reads as one continuous chronological record across restarts.
#
# Usage: g4_start_controller.sh <state-label a|b|c>
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SRC="$ROOT/controller/fresco-adapted"
JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
JAVA_BIN="$JAVA_HOME/bin/java"
STATE="${1:?usage: g4_start_controller.sh <a|b|c>}"

# A run marker is only trustworthy within the boot it was created in: a dead
# PID is ambiguous by itself (it is the *expected* state between states B and
# C, where g4_load_blacklist.sh has just stopped the controller on purpose,
# within the same boot). Comparing the marker's recorded boot_id against the
# current boot_id disambiguates "intentionally stopped mid-experiment" (same
# boot -> safe to reuse RUN_ID) from "stale after reboot" (different boot ->
# must not be reused), which was the actual root cause of the earlier bug.
CURRENT_BOOT_ID="$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unknown)"
STALE_LOG="$ROOT/.g4_stale_markers.log"
REUSE_RUN_ID=0

if [[ -f "$ROOT/.active_g4_run" ]]; then
    CANDIDATE_RUN_ID="$(cat "$ROOT/.active_g4_run")"
    CANDIDATE_OUT="$ROOT/evidence/$CANDIDATE_RUN_ID"
    MARKER_BOOT_ID="$(cat "$ROOT/.active_g4_run_boot_id" 2>/dev/null || echo "")"

    if [[ "$MARKER_BOOT_ID" == "$CURRENT_BOOT_ID" && -n "$MARKER_BOOT_ID" ]]; then
        # Same boot: check whether a controller is actually still alive
        # before deciding whether to refuse or to reuse.
        CANDIDATE_PID_FILE="$CANDIDATE_OUT/controller.pid"
        if [[ -f "$CANDIDATE_PID_FILE" ]]; then
            CANDIDATE_PID="$(cat "$CANDIDATE_PID_FILE")"
            if [[ -n "$CANDIDATE_PID" ]] && kill -0 "$CANDIDATE_PID" 2>/dev/null; then
                CANDIDATE_CMDLINE="$(tr '\0' ' ' < "/proc/$CANDIDATE_PID/cmdline" 2>/dev/null || true)"
                if [[ "$CANDIDATE_CMDLINE" == *"target/floodlight.jar"* ]]; then
                    echo "ERROR: an active G4 controller is already running for RUN_ID=$CANDIDATE_RUN_ID (PID=$CANDIDATE_PID)."
                    echo "Refusing to start a second controller. Stop it first (scripts/g4_stop_all.sh or scripts/g4_load_blacklist.sh)."
                    exit 30
                fi
            fi
        fi
        # Same boot, no live floodlight.jar process for this marker: this is
        # the expected inter-state condition (controller intentionally
        # stopped by g4_load_blacklist.sh). Safe to reuse RUN_ID.
        RUN_ID="$CANDIDATE_RUN_ID"
        OUT="$CANDIDATE_OUT"
        REUSE_RUN_ID=1
    else
        # Different boot (or no recorded boot_id at all): the marker predates
        # this boot and cannot be trusted, regardless of PID state. Archive
        # it and start a fresh run rather than silently reusing it.
        {
            echo "STALE_MARKER_DETECTED_AT_UTC=$(date -u --iso-8601=seconds)"
            echo "STALE_RUN_ID=$CANDIDATE_RUN_ID"
            echo "STALE_MARKER_BOOT_ID=${MARKER_BOOT_ID:-<none>}"
            echo "CURRENT_BOOT_ID=$CURRENT_BOOT_ID"
            echo "STALE_REASON=marker_predates_current_boot"
        } >> "$STALE_LOG"
        rm -f "$ROOT/.active_g4_run" "$ROOT/.active_g4_run_boot_id"
    fi
fi

if [[ "$REUSE_RUN_ID" -eq 0 ]]; then
    RUN_ID="g4-blacklist-$(date -u +%Y%m%dT%H%M%SZ)"
    echo "$RUN_ID" > "$ROOT/.active_g4_run"
    echo "$CURRENT_BOOT_ID" > "$ROOT/.active_g4_run_boot_id"
    OUT="$ROOT/evidence/$RUN_ID"
fi
mkdir -p "$OUT"

if [[ ! -x "$JAVA_BIN" ]]; then
    echo "ERROR: Java 8 was not found at $JAVA_BIN"
    exit 11
fi
if [[ ! -f "$SRC/target/floodlight.jar" ]]; then
    echo "ERROR: $SRC/target/floodlight.jar not found. Run Gate G1 build first."
    exit 12
fi

unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY all_proxy ALL_PROXY

CONFIG_FILE="src/main/resources/floodlightdefault.properties"
JVM_OPTS=(
    -server -d64
    -Xmx2g -Xms2g -Xmn800m
    -XX:+UseParallelGC -XX:+AggressiveOpts -XX:+UseFastAccessorMethods
    -XX:MaxInlineSize=8192 -XX:FreqInlineSize=8192
    -XX:CompileThreshold=1500
    -Dpython.security.respectJavaAccessibility=false
    -Dlogback.configurationFile=logback.xml
)

{
    echo "=================================================="
    echo "STATE=$STATE"
    echo "RUN_ID=$RUN_ID"
    echo "START_REQUESTED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "EXPERIMENT_REPO_COMMIT=$(git -C "$ROOT" rev-parse HEAD)"
    echo "UPSTREAM_COMMIT=$(git -C "$ROOT/upstream/fresco-floodlight" rev-parse HEAD)"
    echo "ADAPTATION_COMMIT=$(git -C "$SRC" rev-parse HEAD)"
    echo "JAR_SHA256=$(sha256sum "$SRC/target/floodlight.jar" | awk '{print $1}')"
    echo "ENABLE_DIR_CONTENTS=$(ls "$SRC/fresco_apps/enable" | tr '\n' ',')"
    "$JAVA_BIN" -version
    echo "ACTIVE_CONFIG_FILE=$CONFIG_FILE (resolved relative to CWD=$SRC)"
    echo "COMMAND=$JAVA_BIN ${JVM_OPTS[*]} -jar target/floodlight.jar"
} >> "$OUT/metadata.env" 2>&1

cd "$SRC"
nohup "$JAVA_BIN" "${JVM_OPTS[@]}" -jar target/floodlight.jar \
    >> "$OUT/controller.log" 2>&1 &
PID=$!
echo "$PID" > "$OUT/controller.pid"
echo "$PID" > "$OUT/controller_pid_state_${STATE}.txt"

echo "RUN_ID=$RUN_ID"
echo "STATE=$STATE"
echo "PID=$PID"
echo "Evidence directory: $OUT"

sleep 10
if ! kill -0 "$PID" 2>/dev/null; then
    echo "CONTROLLER_EXITED_BEFORE_10S (state=$STATE)"
    tail -n 100 "$OUT/controller.log"
    exit 20
fi
echo "CONTROLLER_ALIVE_AFTER_10S PID=$PID STATE=$STATE"

sleep 2
{
    echo "=== Pre-test health check, state=$STATE ($(date -u --iso-8601=seconds)) ==="
    ps -fp "$PID" || echo "PROCESS_NOT_RUNNING"
    ss -ltnp 2>&1 | grep -E ':6653|:8080' || echo "NO_LISTENERS_FOUND"
} >> "$OUT/metadata.env" 2>&1

curl -sS -m 5 http://127.0.0.1:8080/wm/core/health/json -o "$OUT/application_status_health_state_${STATE}.json" 2>&1
echo "--- health check (state=$STATE) ---"
cat "$OUT/application_status_health_state_${STATE}.json"
echo

# application_load.log: extract any FRESCO/edu.frescoplus-tagged lines from
# this specific startup (search only the tail added by this run: use the
# PID-marked separator line just written to metadata.env as an anchor is
# overkill; simplest robust approach is to grep the whole controller.log for
# FRESCO markers and keep the latest occurrence set per state).
grep -n "FRESCO\|edu\.frescoplus" "$OUT/controller.log" > "$OUT/application_load_state_${STATE}.log" || true
echo "--- FRESCO-tagged log lines so far (state=$STATE) ---"
cat "$OUT/application_load_state_${STATE}.log"

echo "PRE_TEST_HEALTH_CAPTURED STATE=$STATE RUN_ID=$RUN_ID"
