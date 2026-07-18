#!/usr/bin/env bash
set -uo pipefail

ROOT="$HOME/apt-defense-mininet"

if [[ ! -f "$ROOT/.active_g3_run" ]]; then
    echo "ERROR: no active G3 run recorded ($ROOT/.active_g3_run missing)."
    exit 10
fi

RUN_ID="$(cat "$ROOT/.active_g3_run")"
OUT="$ROOT/evidence/$RUN_ID"

if [[ ! -d "$OUT" ]]; then
    echo "ERROR: evidence directory does not exist: $OUT"
    exit 11
fi

# Normalize a DPID-like string for comparison: strip colons/0x, lowercase.
norm_dpid() {
    echo "$1" | tr -d ':' | tr '[:upper:]' '[:lower:]' | sed -E 's/^0x//'
}

OVS_DPID_RAW="$(grep -oE 'datapath_id="[0-9a-fA-F]+"' "$OUT/ovs-vsctl-show.txt" 2>/dev/null | head -1 | grep -oE '[0-9a-fA-F]+' || true)"
if [[ -z "$OVS_DPID_RAW" ]]; then
    OVS_DPID_RAW="$(grep -oE 'dpid:[0-9a-fA-F]+' "$OUT/ovs-ofctl-show.txt" 2>/dev/null | head -1 | grep -oE '[0-9a-fA-F]+$' || true)"
fi

FL_DPID_RAW="$(python3 -c "
import json,sys
try:
    data = json.load(open('$OUT/floodlight-switches-after.json'))
    if isinstance(data, list) and data:
        entry = data[0]
        print(entry.get('switchDPID') or entry.get('dpid') or '')
except Exception:
    pass
" 2>/dev/null || true)"

{
    echo "RUN_ID=$RUN_ID"
    echo "CHECKED_AT_UTC=$(date -u --iso-8601=seconds)"
    echo "OVS_DPID_RAW=$OVS_DPID_RAW"
    echo "OVS_DPID_NORMALIZED=$(norm_dpid "${OVS_DPID_RAW:-}")"
    echo "FLOODLIGHT_DPID_RAW=$FL_DPID_RAW"
    echo "FLOODLIGHT_DPID_NORMALIZED=$(norm_dpid "${FL_DPID_RAW:-}")"
    if [[ -n "$OVS_DPID_RAW" && -n "$FL_DPID_RAW" && "$(norm_dpid "$OVS_DPID_RAW")" == "$(norm_dpid "$FL_DPID_RAW")" ]]; then
        echo "DPID_MATCH=yes"
    else
        echo "DPID_MATCH=no_or_unavailable"
    fi
} | tee "$OUT/dpid-comparison.txt"

echo
echo "=== Evidence manifest for $RUN_ID ==="
REQUIRED_FILES=(
    metadata.env controller.log controller.pid controller_liveness.log
    mininet.log topology_source_snapshot.py
    ovs-vsctl-show.txt ovs-controller-target.txt ovs-controller-status.txt
    ovs-protocols.txt ovs-flows-before.txt ovs-flows-after.txt pingall.txt
    floodlight-switches-before.json floodlight-switches-after.json
    floodlight-health.json process-list.txt listening-ports.txt
)
for f in "${REQUIRED_FILES[@]}"; do
    if [[ -f "$OUT/$f" ]]; then
        printf 'PRESENT  %s\n' "$f"
    else
        printf 'MISSING  %s\n' "$f"
    fi
done | tee "$OUT/evidence_manifest.txt"
