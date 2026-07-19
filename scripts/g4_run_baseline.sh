#!/usr/bin/env bash
# Run Gate G4 State A (baseline, no FRESCO app active). Requires root
# (Mininet). Run this yourself with sudo -- it cannot run from a sandboxed
# shell without an interactive TTY for the sudo password.
#
# Usage: sudo ./scripts/g4_run_baseline.sh
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
if [[ ! -f "$ROOT/.active_g4_run" ]]; then
    echo "ERROR: no active G4 run recorded. Run g4_start_controller.sh a first."
    exit 10
fi
RUN_ID="$(cat "$ROOT/.active_g4_run")"
OUT="$ROOT/evidence/$RUN_ID"
mkdir -p "$OUT"

cp "$ROOT/topology/g4_blacklist_topology.py" "$OUT/topology_source_snapshot.py"

/usr/bin/python3 "$ROOT/topology/g4_blacklist_topology.py" \
    --state a --evidence-dir "$OUT" \
    2>&1 | tee "$OUT/mininet_state_a.log"

echo "State A (baseline) run finished. Evidence directory: $OUT"
