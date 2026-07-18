#!/usr/bin/env bash
set -uo pipefail

ROOT="$HOME/apt-defense-mininet"
SRC="$ROOT/controller/fresco-adapted"
RUN_ID="g1-build-$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/evidence/$RUN_ID"

JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
JAVA_BIN="$JAVA_HOME/bin/java"
JAVAC_BIN="$JAVA_HOME/bin/javac"

mkdir -p "$OUT"

echo "$RUN_ID" | tee "$ROOT/.last_g1_run"

if [[ ! -d "$SRC" ]]; then
    echo "ERROR: adaptation worktree does not exist: $SRC" |
        tee "$OUT/preflight_error.log"
    exit 10
fi

if [[ ! -x "$JAVA_BIN" || ! -x "$JAVAC_BIN" ]]; then
    echo "ERROR: Java 8 was not found under $JAVA_HOME" |
        tee "$OUT/preflight_error.log"
    exit 11
fi

if [[ ! -x /usr/bin/ant ]]; then
    echo "ERROR: /usr/bin/ant is missing" |
        tee "$OUT/preflight_error.log"
    exit 12
fi

export JAVA_HOME
export PATH="$JAVA_HOME/bin:/usr/bin:/bin"

{
    echo "RUN_ID=$RUN_ID"
    echo "STARTED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "SOURCE_DIR=$SRC"
    echo "SOURCE_COMMIT=$(git -C "$SRC" rev-parse HEAD)"
    echo "JAVA_HOME=$JAVA_HOME"
    echo
    echo "=== Java runtime ==="
    "$JAVA_BIN" -version
    echo
    echo "=== Java compiler ==="
    "$JAVAC_BIN" -version
    echo
    echo "=== Ant ==="
    /usr/bin/ant -version
    echo
    echo "=== Maven ==="
    /usr/bin/mvn -version
    echo
    echo "=== Proxy environment ==="
    env | grep -iE '^(http|https|all|no)_proxy=' || true
} > "$OUT/toolchain.txt" 2>&1

git -C "$SRC" status --short > "$OUT/git_status_before.txt"
git -C "$SRC" diff --name-status > "$OUT/tracked_diff_before.txt"

echo "Starting unmodified Ant build..."
echo "Evidence directory: $OUT"

cd "$SRC"

set +e
timeout 20m /usr/bin/ant 2>&1 | tee "$OUT/build.log"
BUILD_STATUS=${PIPESTATUS[0]}
set -e

echo "$BUILD_STATUS" > "$OUT/build.exit"

git -C "$SRC" status --short > "$OUT/git_status_after.txt"
git -C "$SRC" diff --name-status > "$OUT/tracked_diff_after.txt"

find "$SRC/target" \
    -maxdepth 3 \
    -type f \
    -printf '%P\n' 2>/dev/null |
    sort > "$OUT/target_files.txt"

{
    echo "RUN_ID=$RUN_ID"
    echo "FINISHED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "BUILD_EXIT=$BUILD_STATUS"

    if [[ -f "$SRC/target/floodlight.jar" ]]; then
        echo "FLOODLIGHT_JAR=present"
        echo "FLOODLIGHT_JAR_SIZE=$(stat -c '%s' "$SRC/target/floodlight.jar")"
        sha256sum "$SRC/target/floodlight.jar"
    else
        echo "FLOODLIGHT_JAR=missing"
    fi

    if git -C "$SRC" diff --quiet &&
       git -C "$SRC" diff --cached --quiet; then
        echo "TRACKED_SOURCE_CHANGES=no"
    else
        echo "TRACKED_SOURCE_CHANGES=yes"
    fi
} > "$OUT/result.txt"

echo
echo "================ G1 BUILD SUMMARY ================"
cat "$OUT/result.txt"
echo
echo "Last 100 build-log lines:"
tail -n 100 "$OUT/build.log"
echo
echo "Evidence saved to:"
echo "$OUT"

exit "$BUILD_STATUS"
