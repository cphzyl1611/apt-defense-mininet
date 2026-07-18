#!/usr/bin/env bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/docs/environment_inventory.md"

cmd_or_missing() {
  local label="$1"
  shift
  {
    echo "### ${label}"
    echo '```text'
    if command -v "$1" >/dev/null 2>&1; then
      "$@" 2>&1 || true
    else
      echo "MISSING: $1"
    fi
    echo '```'
    echo
  } >> "$OUT"
}

{
  echo "# Environment Inventory"
  echo
  echo "- Collected at: $(date --iso-8601=seconds)"
  echo "- Hostname: $(hostname)"
  echo
  echo "## Operating System"
  echo '```text'
  cat /etc/os-release
  echo '```'
  echo
  echo "## CPU and Memory"
  echo '```text'
  lscpu
  free -h
  echo '```'
  echo
  echo "## Network Interfaces"
  echo '```text'
  ip -brief address
  echo '```'
  echo
} > "$OUT"

cmd_or_missing "Git" git --version
cmd_or_missing "Java Runtime" java -version
cmd_or_missing "Java Compiler" javac -version
cmd_or_missing "Ant" ant -version
cmd_or_missing "Maven" mvn -version
cmd_or_missing "Python" python3 --version
cmd_or_missing "Mininet" mn --version
cmd_or_missing "Open vSwitch" ovs-vsctl --version
cmd_or_missing "Docker" docker --version

{
  echo "## Relevant APT Package Candidates"
  echo '```text'
  apt-cache policy openjdk-8-jdk ant maven mininet openvswitch-switch tcpdump 2>&1 || true
  echo '```'
} >> "$OUT"

echo "Wrote $OUT"
