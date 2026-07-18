#!/usr/bin/env bash
set -euo pipefail

ROOT="$HOME/apt-defense-mininet"
SRC="$ROOT/upstream/fresco-floodlight"
OUT="$ROOT/docs/static_audit.md"

{
  echo "# FRESCO Static Audit"
  echo
  echo "- Generated at: $(date --iso-8601=seconds)"
  echo "- Source commit: $(git -C "$SRC" rev-parse HEAD)"
  echo
  echo "## Required Repository Objects"
  echo '```text'
  for item in src fresco_apps lib build.xml pom.xml LICENSE.txt README.md floodlight.sh; do
    if [[ -e "$SRC/$item" ]]; then
      printf "PRESENT  %s\n" "$item"
    else
      printf "MISSING  %s\n" "$item"
    fi
  done
  echo '```'
  echo
  echo "## Build Metadata"
  echo '```text'
  grep -RInE 'source=|target=|maven.compiler|java.version|Floodlight|OpenFlow|6633|6653' \
    "$SRC/build.xml" "$SRC/pom.xml" "$SRC/src" 2>/dev/null | head -n 300 || true
  echo '```'
  echo
  echo "## Bundled Libraries"
  echo '```text'
  find "$SRC/lib" -maxdepth 2 -type f -printf '%P\n' 2>/dev/null | sort
  echo '```'
  echo
  echo "## FRESCO Applications"
  echo '```text'
  find "$SRC/fresco_apps" -maxdepth 3 -type f -printf '%P\n' 2>/dev/null | sort
  echo '```'
  echo
  echo "## Candidate Security Modules"
  echo '```text'
  grep -RIlE 'FM_find_scan|FM_find_arpSpoofing|FM_drop_flow|FM_block_ip|FM_quarantine_ip|tcp_flood|blacklist|reflector' \
    "$SRC/src" "$SRC/fresco_apps" 2>/dev/null | sort || true
  echo '```'
  echo
  echo "## License"
  echo '```text'
  sed -n '1,120p' "$SRC/LICENSE.txt" 2>/dev/null || true
  echo '```'
} > "$OUT"

echo "Wrote $OUT"
