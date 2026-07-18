#!/usr/bin/env bash
set -uo pipefail

ROOT="$HOME/apt-defense-mininet"
SRC="$ROOT/controller/fresco-adapted"
JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
JAVA_BIN="$JAVA_HOME/bin/java"

RUN_ID="g3-mininet-$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/evidence/$RUN_ID"
mkdir -p "$OUT"
echo "$RUN_ID" > "$ROOT/.active_g3_run"

if [[ ! -d "$SRC" ]]; then
    echo "ERROR: adaptation worktree does not exist: $SRC" | tee "$OUT/preflight_error.log"
    exit 10
fi
if [[ ! -x "$JAVA_BIN" ]]; then
    echo "ERROR: Java 8 was not found at $JAVA_BIN" | tee "$OUT/preflight_error.log"
    exit 11
fi
if [[ ! -f "$SRC/target/floodlight.jar" ]]; then
    echo "ERROR: $SRC/target/floodlight.jar not found. Run Gate G1 build first." | tee "$OUT/preflight_error.log"
    exit 12
fi

# Unset proxy variables only within this script's process tree.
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
    echo "RUN_ID=$RUN_ID"
    echo "GATE=G3"
    echo "START_REQUESTED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "EXPERIMENT_REPO_COMMIT=$(git -C "$ROOT" rev-parse HEAD)"
    echo "UPSTREAM_COMMIT=$(git -C "$ROOT/upstream/fresco-floodlight" rev-parse HEAD)"
    echo "ADAPTATION_COMMIT=$(git -C "$SRC" rev-parse HEAD)"
    echo "JAR_PATH=$SRC/target/floodlight.jar"
    echo "JAR_SHA256=$(sha256sum "$SRC/target/floodlight.jar" | awk '{print $1}')"
    echo "JAVA_HOME=$JAVA_HOME"
    "$JAVA_BIN" -version
    echo "ACTIVE_CONFIG_FILE=$CONFIG_FILE (resolved relative to CWD=$SRC)"
    echo "CONTROLLER_PORT=6653"
    echo "REST_PORT=8080"
    echo "OPENFLOW_PROTOCOL=OpenFlow10 (forced on the OVS bridge; controller supports 1.0-1.4)"
    echo "MININET_VERSION=$(mn --version 2>&1)"
    echo "OVS_VERSION=$(ovs-vsctl --version 2>&1 | head -1)"
    echo "COMMAND=$JAVA_BIN ${JVM_OPTS[*]} -jar target/floodlight.jar"
} > "$OUT/metadata.env" 2>&1

cd "$SRC"
nohup "$JAVA_BIN" "${JVM_OPTS[@]}" -jar target/floodlight.jar \
    > "$OUT/controller.log" 2>&1 &
PID=$!
echo "$PID" > "$OUT/controller.pid"
echo "PID=$PID" >> "$OUT/metadata.env"

echo "RUN_ID=$RUN_ID"
echo "PID=$PID"
echo "Evidence directory: $OUT"

check_alive() {
    local label="$1"
    {
        echo "=== Liveness check: $label ($(date -u --iso-8601=seconds)) ==="
        if kill -0 "$PID" 2>/dev/null; then
            echo "ALIVE=yes"
            ps -fp "$PID"
        else
            echo "ALIVE=no"
        fi
    } >> "$OUT/controller_liveness.log"
}

sleep 10
check_alive "after_10s"
if ! kill -0 "$PID" 2>/dev/null; then
    echo "CONTROLLER_EXITED_BEFORE_10S"
    cat "$OUT/controller.log"
    exit 20
fi

echo "CONTROLLER_ALIVE_AFTER_10S PID=$PID RUN_ID=$RUN_ID"

# Pre-Mininet health checks (Phase 6, step 3).
sleep 2
{
    echo "=== Pre-Mininet health check ($(date -u --iso-8601=seconds)) ==="
    echo "## Process"
    ps -fp "$PID" || echo "PROCESS_NOT_RUNNING"
    echo "## Listening ports"
    ss -ltnp 2>&1 | grep -E ':6653|:8080' || echo "NO_LISTENERS_FOUND"
} > "$OUT/pre_mininet_healthcheck.txt" 2>&1

curl -sS -m 5 http://127.0.0.1:8080/wm/core/health/json -o "$OUT/floodlight-health.json" 2>&1
curl -sS -m 5 http://127.0.0.1:8080/wm/core/controller/switches/json -o "$OUT/floodlight-switches-before.json" 2>&1

echo "--- floodlight-health.json ---"
cat "$OUT/floodlight-health.json"
echo
echo "--- floodlight-switches-before.json ---"
cat "$OUT/floodlight-switches-before.json"
echo

echo "PRE_MININET_HEALTH_CAPTURED RUN_ID=$RUN_ID"
