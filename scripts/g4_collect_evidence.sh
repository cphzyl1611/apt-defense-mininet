#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SRC="$ROOT/controller/fresco-adapted"

if [[ ! -f "$ROOT/.active_g4_run" ]]; then
    echo "ERROR: no active G4 run recorded."
    exit 10
fi
RUN_ID="$(cat "$ROOT/.active_g4_run")"
OUT="$ROOT/evidence/$RUN_ID"
if [[ ! -d "$OUT" ]]; then
    echo "ERROR: evidence directory does not exist: $OUT"
    exit 11
fi

echo "=== FRESCO application load evidence (controller.log) ==="
{
    echo "--- Loading Fresco Scripts lines ---"
    grep -n "Loading Fresco Scripts" "$OUT/controller.log" || echo "(none found)"
    echo "--- Loading <module> Module lines ---"
    grep -n "Loading edu.frescoplus.module" "$OUT/controller.log" || echo "(none found)"
    echo "--- No-script-found errors ---"
    grep -n "No FRESCO script found" "$OUT/controller.log" || echo "(none found)"
    echo "--- Any edu.frescoplus stack trace (parseScript failure path) ---"
    grep -n "edu\.frescoplus" "$OUT/controller.log" | grep -iE "exception|error|\tat " || echo "(none found)"
} | tee "$OUT/controller_log_blacklist_extract.txt"

echo
echo "=== Source diff status (upstream + adaptation worktree) ==="
{
    echo "--- upstream ---"
    git -C "$ROOT/upstream/fresco-floodlight" status --short
    git -C "$ROOT/upstream/fresco-floodlight" diff --stat
    echo "--- adaptation worktree (tracked files only) ---"
    git -C "$SRC" status --short
    git -C "$SRC" diff --stat
    echo "--- note: fresco_apps/enable/blacklist.fre is expected as an"
    echo "    untracked file while State B is active; it is an unmodified"
    echo "    copy of the released fresco_apps/blacklist.fre (see"
    echo "    application_audit.txt for hash comparison), not a source edit."
} | tee "$OUT/source_diff_status.txt"

echo
echo "=== Evidence manifest for $RUN_ID ==="
REQUIRED_FILES=(
    metadata.env controller.log controller.pid
    application_source_snapshot.fre application_audit.txt
    floodlight_switches.json ovs_state.txt
    flows_state_a_baseline.txt flows_state_b_blacklist.txt flows_state_c_removed.txt
    traffic_state_a_baseline.txt traffic_state_b_blacklist.txt traffic_state_c_removed.txt
    controller_log_blacklist_extract.txt rule_causality_analysis.md
    source_diff_status.txt cleanup-result.txt evidence_manifest.txt
)
for f in "${REQUIRED_FILES[@]}"; do
    if [[ -f "$OUT/$f" ]]; then
        printf 'PRESENT  %s\n' "$f"
    else
        printf 'MISSING  %s\n' "$f"
    fi
done | tee "$OUT/evidence_manifest.txt"
