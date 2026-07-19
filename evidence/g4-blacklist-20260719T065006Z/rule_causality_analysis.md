# Gate G4 Rule-Causality Analysis

Run ID: `g4-blacklist-20260719T065006Z`
Boot ID (constant across all three states): `9b3a0d12-6fdc-4662-a379-1e3abd69bbef`
Experiment repo commit: `ef56577e2efbc3c277e5351850416206c0aed642`
Upstream / adaptation commit (unchanged across all three states): `fedbe41838ff7e7f81766b8295c1fd252fce637a`
JAR SHA-256 (unchanged across all three states): `de87b0fe646f18544e92de132e72334bb53071f72f07765b1f8480ac59c47550`

## 1. Predicted mechanism (recorded before this run, in docs/g4_blacklist_audit.md)

`blacklist.fre` graph: `FM_flow_sourceIP` (extracts source IP) -> `FM_match_ip`
(parameter `10.0.0.2`, i.e. h2) -> `FM_drop_flow` (`library.DROP()` if match,
`library.FORWARD()` otherwise).

Because the match is on **source** IP, the audit predicted, before any State
B/C traffic was generated:
- `h2 -> h1` ICMP request (src=10.0.0.2): matched and dropped at the
  controller before it ever reaches h1.
- `h1 -> h2` ICMP request (src=10.0.0.1): not matched, forwarded normally,
  reaches h2 -- but h2's ICMP **reply** (src=10.0.0.2) is itself matched and
  dropped, so the round trip still fails from h1's perspective.
- `FP_LibFloodlight.DROP()` never installs an OpenFlow flow-mod (source
  comment: "Drop a specific flow but not install blocking rules"), so no
  drop rule should ever appear in `ovs-ofctl dump-flows` output for the
  blocked direction, and the released app is functionally silent per-packet
  (no per-packet log line expected in `FM_match_ip`/`FM_drop_flow`).

## 2. Observed result (this run)

| Signal | State A (baseline) | State B (blacklist active) | State C (removed) |
|---|---|---|---|
| `fresco_apps/enable/` contents | `readme.txt,` | `blacklist.fre,readme.txt,` | `readme.txt,` |
| Modules loaded | none | `FM_flow_sourceIP`, `FM_match_ip`, `FM_drop_flow` | none |
| h1->h2 ping | 0% loss (3/3) | **100% loss (0/3)** | 0% loss (3/3) |
| h2->h1 ping | 0% loss (3/3) | **100% loss (0/3)** | 0% loss (3/3) |
| `ovs-ofctl dump-flows` | 1 ARP + 2 IP flows, nonzero counters | **empty (`NXST_FLOW reply`, no entries)** | 1 ARP + 2 IP flows, nonzero counters, restored |
| OVS/controller handshake | `is_connected:true`, `role:master`, `status:ACTIVE` | unchanged | unchanged |
| Switch DPID | `00:00:00:00:00:00:00:01` | unchanged | unchanged |
| JAR SHA-256 | `de87b0fe...` | unchanged | unchanged |

Every observed signal matches the pre-registered prediction exactly,
including the specific, non-obvious details (both-directions failure via two
different match events; empty flow table rather than a drop rule; identical
handshake/DPID/build across all three states).

## 3. Alternative explanations checked and ruled out

- **Controller/runtime failure** -- ruled out: health endpoint returned
  `{"healthy":true}` and the switch remained connected with `role:master`,
  `status:ACTIVE` in all three states.
- **Absence of ordinary forwarding** -- ruled out: State A and State C, run
  under the identical topology/build/commands in the same Run ID, both
  forward normally (0% loss, populated flow table).
- **OpenFlow compatibility error** -- ruled out: handshake, DPID, and
  negotiated OpenFlow10 version are identical across all three states.
- **Manual `ovs-ofctl add-flow`/`mod-flow`** -- ruled out: grepped
  `controller.log`, all three `mininet_state_*.log`, and all three
  `process_list_state_*.txt` for `add-flow`/`mod-flow`; none found. The
  topology script never invokes them.
- **Floodlight Firewall / StaticFlowEntryPusher REST substitution** --
  ruled out: grepped the same files for `firewall`/`staticflow`; none found.
- **FRESCO/Floodlight source modification** -- ruled out: `git status` in
  both `upstream/fresco-floodlight` and `controller/fresco-adapted` shows
  zero tracked changes for the entire run (only the untracked build output
  directory `target/`, and the untracked, hash-verified copy of the
  released `blacklist.fre` while State B was active).
- **Stale/cross-run evidence** -- ruled out: single Run ID and single
  `boot_id` (`9b3a0d12-...`) throughout; PIDs strictly increase and are
  unique per state (7979 -> 8437 -> 8912); no reference to any other Run ID
  appears in this directory's evidence.

## 4. Conclusion

The 100% bidirectional packet loss observed in State B, and its full
recovery in State C, is attributable to the released FRESCO `blacklist.fre`
application's `FM_flow_sourceIP` -> `FM_match_ip` -> `FM_drop_flow` execution
path, and to no other tested variable. The empty flow table during State B
is the expected behavior of the released `DROP()` primitive (controller-side
per-packet decision, no flow-mod installed), not evidence of a missing or
different blocking mechanism.

This establishes causality, not merely correlation: the predicted mechanism
(recorded before the run) and the observed result match on every specific,
falsifiable detail, and every plausible alternative explanation was checked
against the raw evidence and ruled out.
