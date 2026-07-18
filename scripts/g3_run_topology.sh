#!/usr/bin/env bash
set -uo pipefail

ROOT="$HOME/apt-defense-mininet"

if [[ ! -f "$ROOT/.active_g3_run" ]]; then
    echo "ERROR: no active G3 run recorded ($ROOT/.active_g3_run missing). Run g3_start_controller.sh first."
    exit 10
fi

RUN_ID="$(cat "$ROOT/.active_g3_run")"
OUT="$ROOT/evidence/$RUN_ID"
mkdir -p "$OUT"

cp "$ROOT/topology/g3_minimal_topology.py" "$OUT/topology_source_snapshot.py"

echo "Starting Gate G3 topology (RUN_ID=$RUN_ID)..."
sudo /usr/bin/python3 "$ROOT/topology/g3_minimal_topology.py" --evidence-dir "$OUT" \
    2>&1 | tee "$OUT/mininet.log"

echo "Topology run finished. Evidence directory: $OUT"
