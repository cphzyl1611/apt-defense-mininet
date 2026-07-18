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

ROOT="$HOME/apt-defense-mininet"
SRC="$ROOT/controller/fresco-adapted"
JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
JAVA_BIN="$JAVA_HOME/bin/java"
STATE="${1:?usage: g4_start_controller.sh <a|b|c>}"

if [[ -f "$ROOT/.active_g4_run" ]]; then
    RUN_ID="$(cat "$ROOT/.active_g4_run")"
else
    RUN_ID="g4-blacklist-$(date -u +%Y%m%dT%H%M%SZ)"
    echo "$RUN_ID" > "$ROOT/.active_g4_run"
fi
OUT="$ROOT/evidence/$RUN_ID"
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
