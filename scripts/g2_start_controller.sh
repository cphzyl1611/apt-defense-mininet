#!/usr/bin/env bash
set -uo pipefail

ROOT="$HOME/apt-defense-mininet"
SRC="$ROOT/controller/fresco-adapted"
JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
JAVA_BIN="$JAVA_HOME/bin/java"

RUN_ID="g2-controller-$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/evidence/$RUN_ID"
mkdir -p "$OUT"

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

# Unset proxy variables only within this script's process tree so they are
# not inherited by the controller JVM. This does not touch the operating
# system's persistent proxy configuration.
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
    echo "START_REQUESTED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "UPSTREAM_COMMIT=$(git -C "$ROOT/upstream/fresco-floodlight" rev-parse HEAD)"
    echo "ADAPTATION_COMMIT=$(git -C "$SRC" rev-parse HEAD)"
    echo "JAR_PATH=$SRC/target/floodlight.jar"
    echo "JAR_SHA256=$(sha256sum "$SRC/target/floodlight.jar" | awk '{print $1}')"
    echo "JAVA_HOME=$JAVA_HOME"
    "$JAVA_BIN" -version
    echo "ACTIVE_CONFIG_FILE=$CONFIG_FILE (resolved relative to CWD=$SRC)"
    echo "COMMAND=$JAVA_BIN ${JVM_OPTS[*]} -jar target/floodlight.jar"
} > "$OUT/metadata.env" 2>&1

cd "$SRC"

nohup "$JAVA_BIN" "${JVM_OPTS[@]}" -jar target/floodlight.jar \
    > "$OUT/controller.log" 2>&1 &
PID=$!

echo "$PID" > "$OUT/controller.pid"
echo "$RUN_ID" > "$ROOT/.active_g2_run"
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
    } >> "$OUT/liveness.log"
}

sleep 10
check_alive "after_10s"
if ! kill -0 "$PID" 2>/dev/null; then
    echo "CONTROLLER_EXITED_BEFORE_10S"
    echo "--- Full controller.log ---"
    cat "$OUT/controller.log"
    exit 20
fi

sleep 50
check_alive "after_60s"
if ! kill -0 "$PID" 2>/dev/null; then
    echo "CONTROLLER_EXITED_BEFORE_60S"
    echo "--- Full controller.log ---"
    cat "$OUT/controller.log"
    exit 21
fi

echo "CONTROLLER_ALIVE_AFTER_60S PID=$PID RUN_ID=$RUN_ID"
