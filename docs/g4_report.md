Gate: G4

Status:
GO

G3 commit:
804f2eb66c27f72b4d6a2dadbced39ac21180483

G4 audit commit (source-level blacklist.fre audit, BLACKLIST_READY):
50ae27ec65ba97dadfa76b6858e45326067f5bc3 (docs/g4_blacklist_audit.md)

G4 scripts commit:
c6233932190847e66e8b963761beade3fbfba4b4 (feat(g4): add controlled FRESCO
blacklist experiment)

G4 sudo-HOME fix commit:
ef56577e2efbc3c277e5351850416206c0aed642 (fix(g4): resolve project root
independently of sudo HOME)

Authoritative G4 run ID:
g4-blacklist-20260719T065006Z

Boot ID for the authoritative run (constant across State A, B, and C):
9b3a0d12-6fdc-4662-a379-1e3abd69bbef

## Upstream provenance

Unchanged since G0/G1. Upstream and adaptation worktrees both at commit
`fedbe41838ff7e7f81766b8295c1fd252fce637a` throughout every state of the
authoritative run (recorded in `metadata.env` for States A, B, and C
identically).

## Host environment

Unchanged since G2/G3: Ubuntu 22.04.5 LTS, Java 8
(`openjdk version "1.8.0_492"`, `/usr/lib/jvm/java-8-openjdk-amd64`),
Mininet 2.3.0, Open vSwitch 2.17.9.

## Repository completeness / Build result / Compatibility changes

Unchanged since G1. JAR SHA-256 `de87b0fe646f18544e92de132e72334bb53071f72f07765b1f8480ac59c47550`
identical across States A, B, and C of the authoritative run (confirmed
directly, not assumed). The controlled intervention variable was whether
the unmodified `blacklist.fre` application was present in
`fresco_apps/enable/`. Controller restart procedure, controller binary,
topology, traffic commands, switch DPID, OpenFlow version, and host boot
environment were held constant.

## Controller startup

Three restarts within one boot, via `scripts/g4_start_controller.sh`,
`scripts/g4_load_blacklist.sh`:

| State | PID  | Health | `fresco_apps/enable/` contents |
|---|---|---|---|
| A | 7979 | `{"healthy":true}` | `readme.txt,` |
| B | 8437 | `{"healthy":true}` | `blacklist.fre,readme.txt,` |
| C | 8912 | `{"healthy":true}` | `readme.txt,` |

Each restart was performed only through the existing orchestration scripts
(`g4_load_blacklist.sh load/remove` for the safe PID-identity-verified stop
plus `.fre` toggle, `g4_start_controller.sh <state>` for startup) -- no
manual `kill`, no manual file edit outside the audited copy operation.

## OpenFlow handshake

Identical across all three states: `is_connected: true`, `role: master`,
`status: {state=ACTIVE}`, switch DPID `00:00:00:00:00:00:00:01`, bridge
`s1`, `fail_mode: secure`, `OpenFlow10` (`ovs_state.txt`,
`floodlight_switches.json` for each state).

## Baseline forwarding (State A)

0% packet loss both directions (`traffic_state_a_baseline.txt`); flow table
after ping: 1 ARP entry (unused, `n_packets=0`) + 2 bidirectional IPv4
entries with non-zero counters (`n_packets=4, n_bytes=392` each) --
`flows_state_a_baseline.txt`.

## Official application loaded (State B)

`blacklist.fre`, loaded via the released mechanism (copied into
`fresco_apps/enable/`, controller restarted -- no REST/CLI/hot-reload path
exists in the released source, confirmed at the G4 source audit).
SHA-256 of the loaded file matches the upstream release exactly:
`20317c7c02ca668c4d3a9a8bb983e99c106a1c88297083035e8d5d6dfc9f6d17`
(`application_audit.txt`). All three modules loaded in the correct graph
order (`application_load_state_b.log`, `controller.log`):
`FM_flow_sourceIP` -> `FM_match_ip` -> `FM_drop_flow`, plus the
`Loading Fresco Scripts: The name of the script is blacklist` line.

## Module execution: direct evidence vs. inferred

Module **loading** is directly confirmed: all three modules
(`FM_flow_sourceIP`, `FM_match_ip`, `FM_drop_flow`) appear in
`controller.log` in the declared graph order at controller startup, only
while `blacklist.fre` was present in `fresco_apps/enable/`.

Module **runtime execution** against test traffic -- i.e. that these
modules actually ran per-packet during the State B ping test -- is not
directly logged. The released implementation contains no per-packet log
statement in `FM_match_ip` or `FM_drop_flow` (confirmed at the G4 source
audit, `docs/g4_blacklist_audit.md`); the application is functionally
silent per-packet by design. Runtime execution is therefore supported by
indirect but converging evidence, not a direct log line:
- the pre-registered source-level execution path (predicted in
  `docs/g4_blacklist_audit.md` *before* this run);
- the authoritative A/B/C behavioral contrast (traffic blocked only while
  the application was loaded, and fully recovered once removed);
- exclusion of alternative blocking mechanisms (`rule_causality_analysis.md`).

## Observable detection/block result (State B vs. A and C)

| Signal | State A | State B | State C |
|---|---|---|---|
| h1->h2 loss | 0% (3/3) | **100% (0/3)** | 0% (3/3) |
| h2->h1 loss | 0% (3/3) | **100% (0/3)** | 0% (3/3) |
| Flow table | populated, nonzero counters | **empty** | populated, nonzero counters, restored |

The empty flow table during State B is the expected behavior of the
released `FP_LibFloodlight.DROP()` primitive, which the source explicitly
documents as not installing flow-mods -- it returns `Command.STOP`, halting
Floodlight's listener chain before the `Forwarding` module ever runs for
the blocked packets. This was predicted in `docs/g4_blacklist_audit.md`
*before* this run and matches exactly (see
`evidence/g4-blacklist-20260719T065006Z/rule_causality_analysis.md` for the
full causal-chain analysis, including every alternative explanation checked
and ruled out: controller/runtime failure, absent baseline forwarding,
OpenFlow incompatibility, manual `ovs-ofctl` rules, Floodlight
Firewall/StaticFlow REST substitution, source modification, and
stale/cross-run evidence).

**This gate does not map the result to PREVENTED, BLOCKED, DETECTED, or
MISSED. That classification is deferred to formal playbook scoring.**

## Raw evidence index

Authoritative run: `evidence/g4-blacklist-20260719T065006Z/`. Verified
directly against `scripts/g4_collect_evidence.sh`'s `REQUIRED_FILES` list
and `evidence_manifest.txt`: exactly 18 artifacts are required, and all 18
are marked `PRESENT` (`metadata.env`, `controller.log`, `controller.pid`,
`application_source_snapshot.fre`, `application_audit.txt`,
`floodlight_switches.json`, `ovs_state.txt`, `flows_state_{a,b,c}_*.txt`,
`traffic_state_{a,b,c}_*.txt`, `controller_log_blacklist_extract.txt`,
`rule_causality_analysis.md`, `source_diff_status.txt`,
`cleanup-result.txt`, `evidence_manifest.txt`). Additional per-state
runtime artifacts are retained in the same evidence directory beyond this
required set: `mininet_state_*.log`, `process_list_state_*.txt`,
`controller_pid_state_*.txt`, `application_status_health_state_*.json`,
`application_load_state_*.log`, and `topology_source_snapshot.py`.

Superseded/provenance runs, retained unmodified and explicitly labeled
(`RUN_STATUS.txt` in each), not used as the causal record:
- `evidence/g4-blacklist-20260719T055030Z/` -- valid preliminary State A/B
  evidence, executed continuously under a different boot
  (`72b10cb2-92de-4c34-ac4f-48a5be9b9885`). State C could not be executed
  under this run because the VM rebooted before State C preparation began;
  `scripts/g4_start_controller.sh` (fix `ef56577`) correctly detected the
  boot mismatch and refused to reuse this run ID, rather than silently
  spanning the reboot.
- `evidence/g4-blacklist-20260719T063121Z/` -- post-reboot State C
  preparation only (controller health/switch-list/module-absence verified);
  the privileged Mininet State C test was deliberately never executed under
  this run ID, to avoid a reboot as a confounding variable between States B
  and C.
- `evidence/g4-blacklist-20260718T172608Z-INVALID-MIXED-20260719T053140Z/`
  -- an earlier run invalidated before this fix (Run ID reused across a
  reboot under the pre-fix `$HOME`-based path resolution); retained for
  provenance, not used in any decision.

## Fidelity classification

Compatibility-only. No FRESCO/Floodlight source file was modified in any
state of the authoritative run (`source_diff_status.txt`: `upstream`
clean, `controller/fresco-adapted` clean except the untracked build output
directory `target/`). `fresco_apps/enable/blacklist.fre` was an unmodified,
hash-verified copy of the released application, present only while State B
was active, added and removed only through the released convention
(placing/removing a file in `fresco_apps/enable/`) -- not a source edit.
`docs/fidelity_ledger.md` remains empty; no compatibility patch was needed
anywhere in G4.

## Unresolved risks

- `FP_FloodlightRTE.getModuleServices()`/`.getServiceImpls()` returning
  `null` (open item carried from G2/G3) means `/wm/core/module/loaded/json`
  can never show FRESCO as `loaded:true` regardless of actual function --
  fully explained by source (G4 audit), not a defect in this experiment,
  but still worth flagging for anyone relying on that REST endpoint alone.
- `blacklist.fre`'s blocking mechanism is a per-packet controller-side
  decision with no OpenFlow flow-mod ever installed for the blocked
  direction (confirmed, not assumed). Any later application that expects a
  cacheable/inspectable drop rule in the flow table will need this fact
  accounted for in its evidence-collection design.
- This gate validates exactly one released FRESCO application
  (`blacklist.fre`) under one specific trigger condition (source-IP match).
  It says nothing about the other candidate applications
  (`arp_guard.fre`, `reflector_net.fre`) or about any other trigger
  condition within `blacklist.fre` itself.

## Cleanup verification

Controller PID 8912 (State C) stopped via the safe PID-identity-verified
path (`scripts/g4_stop_all.sh`; cmdline checked against `/proc/8912/cmdline`
before signaling SIGTERM -- no `pkill`/`killall`). Independently
re-verified after stopping: `kill -0 8912` -> no such process; `ss -ltnp`
-> ports 6653 and 8080 no longer bound; `ip link show s1` -> "Device s1
does not exist" (confirms the bridge was already torn down cleanly by the
topology script's own `net.stop()` in its `finally` block after the State C
test, independent of the sudo-only `mn -c`/`ovs-vsctl list-br` checks in
`g4_stop_all.sh`, which could not run from this sandbox for the same
no-interactive-TTY reason documented at G3). All three per-state Mininet
runs (`mininet_state_a.log`, `mininet_state_b.log`, `mininet_state_c.log`)
end with the standard clean teardown sequence
(`*** Stopping 1 controllers / 2 links / 1 switches / 2 hosts ... *** Done`),
no exceptions in any of the three.

## Decision rationale

All conditions for a G4 GO are independently confirmed against raw evidence
files, under one Run ID and one boot, across all three states:
(1) controller healthy and switch connected (`role:master`,
`status:ACTIVE`) in every state; (2) `blacklist.fre` present in
`fresco_apps/enable/` before controller startup only during State B, hash
identical to the upstream release; (3) all three modules loaded in the
correct graph order, confirmed in `controller.log`; (4) traffic blocked
100% in both directions only while the application was active, and fully
recovered (0% loss, flow table restored) once removed; (5) the specific
directional mechanism (both directions failing via two different match
events, because the app matches on source IP) matches the pre-registered
source-level prediction exactly; (6) every plausible alternative
explanation -- runtime failure, absent baseline forwarding, OpenFlow
incompatibility, manual flow rules, Firewall/StaticFlow REST substitution,
source modification, stale evidence -- was checked against raw evidence and
ruled out; (7) the controlled intervention variable was whether
`blacklist.fre` was present in `fresco_apps/enable/`, while controller
restart procedure, JAR build, topology, traffic commands, switch DPID,
OpenFlow version, and host boot environment were held constant across all
three states; (8) all three topology runs and the final controller stop
completed cleanly with independent re-verification, not taken on the
operator's word alone.

## Conclusions

- The released FRESCO `blacklist.fre` application loads via its documented
  mechanism without any source modification; all three of its modules are
  directly confirmed as loaded in the declared graph order. Their runtime
  execution against test traffic is supported by strong converging
  evidence (pre-registered mechanism prediction, matching A/B/C behavioral
  contrast, exclusion of alternative mechanisms) rather than a per-packet
  execution log, since the released implementation provides none.
- Enabling it changes observable network behavior (100% bidirectional loss)
  in a way fully attributable to its match-and-drop logic, not to any other
  tested variable.
- Removing it restores baseline forwarding behavior exactly.
- The blocking mechanism is controller-side per-packet, not an installed
  OpenFlow flow-mod -- this is a property of the released application, not
  a limitation of the test.

**This Gate validates one released FRESCO security application in a
controlled Mininet environment. It does not yet constitute formal APT
playbook scoring or evidence that FRESCO covers all actions in the
benchmark.**

## Next recommended action

Awaiting explicit approval to proceed. Per the Go/No-Go plan, the next step
after a G4 GO is either (a) repeating this same validated procedure against
a second official application (`arp_guard.fre` is the next-recommended
candidate per the G3 report) to broaden confidence before playbook
selection, or (b) proceeding directly to Task 8 (the overall go/no-go
report) if a single validated application is considered sufficient to
establish FRESCO as usable. This decision is left to the user; no further
FRESCO applications will be loaded and no formal playbook scoring will
begin without explicit approval.
