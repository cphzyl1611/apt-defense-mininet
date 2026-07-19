#!/usr/bin/env bash
# Run Gate G4 State B (blacklist.fre active) or State C (removed). Requires
# root (Mininet). Run this yourself with sudo -- it cannot run from a
# sandboxed shell without an interactive TTY for the sudo password.
#
# Usage: sudo ./scripts/g4_run_block_test.sh <b|c>
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
STATE="${1:?usage: g4_run_block_test.sh <b|c>}"

if [[ "$STATE" != "b" && "$STATE" != "c" ]]; then
    echo "ERROR: state must be 'b' (blacklist active) or 'c' (removed)"
    exit 10
fi

if [[ ! -f "$ROOT/.active_g4_run" ]]; then
    echo "ERROR: no active G4 run recorded."
    exit 11
fi
RUN_ID="$(cat "$ROOT/.active_g4_run")"
OUT="$ROOT/evidence/$RUN_ID"
mkdir -p "$OUT"

/usr/bin/python3 "$ROOT/topology/g4_blacklist_topology.py" \
    --state "$STATE" --evidence-dir "$OUT" \
    2>&1 | tee "$OUT/mininet_state_${STATE}.log"

echo "State $STATE run finished. Evidence directory: $OUT"
