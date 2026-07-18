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

OFPORT="6653"
RESTPORT="8080"

{
    echo "RUN_ID=$RUN_ID"
    echo "CHECKED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "PID=$PID"
    echo
    echo "## Process"
    ps -fp "$PID" || echo "PROCESS_NOT_RUNNING"
    echo
    echo "## Listening ports (all)"
    ss -ltnp 2>&1
    echo
    echo "## OpenFlow listener check (expected port $OFPORT, from released floodlightdefault.properties)"
    ss -ltnp 2>&1 | grep -E ":$OFPORT\b" || echo "NO_LISTENER_ON_$OFPORT"
    echo
    echo "## REST/API listener check (expected port $RESTPORT, from released floodlightdefault.properties)"
    ss -ltnp 2>&1 | grep -E ":$RESTPORT\b" || echo "NO_LISTENER_ON_$RESTPORT"
} > "$OUT/healthcheck.txt" 2>&1

{
    echo "## Recent controller log (last 200 lines)"
    tail -n 200 "$OUT/controller.log"
} > "$OUT/controller_tail.log" 2>&1

test_endpoint() {
    local path="$1"
    local name
    name="$(echo "$path" | tr '/' '_')"
    local outfile="$OUT/rest${name}.txt"
    {
        echo "URL=http://127.0.0.1:${RESTPORT}${path}"
        echo "TIMESTAMP_UTC=$(date -u --iso-8601=seconds)"
        curl -sS -m 5 -w '\nHTTP_STATUS=%{http_code}\n' \
            "http://127.0.0.1:${RESTPORT}${path}" 2>&1
    } > "$outfile"
    echo "--- $path ---"
    cat "$outfile"
    echo
}

{
    echo "## REST endpoint tests"
    echo "Endpoints verified against source: net/floodlightcontroller/core/web/CoreWebRoutable.java (basePath=/wm/core)"
} >> "$OUT/rest_tests.log"

for ep in "/wm/core/health/json" "/wm/core/memory/json" "/wm/core/controller/switches/json"; do
    test_endpoint "$ep"
done >> "$OUT/rest_tests.log" 2>&1

echo "Healthcheck written to: $OUT/healthcheck.txt"
echo "Controller tail written to: $OUT/controller_tail.log"
echo "REST tests written to: $OUT/rest_tests.log"

cat "$OUT/healthcheck.txt"
echo
cat "$OUT/rest_tests.log"
