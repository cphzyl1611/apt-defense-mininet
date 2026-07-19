# FRESCO Reproduction: Overall Go/No-Go Report (Task 8)

Overall decision: **GO WITH BOUNDED SCOPE**

This report synthesizes Gates G0 through G4 (`docs/g0_report.md`,
`docs/g1_report.md`, `docs/g2_report.md`, `docs/g3_report.md`,
`docs/g4_blacklist_audit.md`, `docs/g4_report.md`,
`docs/fidelity_ledger.md`, `docs/static_audit_summary.md`,
`docs/upstream_provenance.md`) into a single system-level decision. It does
not restate their evidence in full and does not modify any of them; where a
number or claim appears below, it is drawn from the cited gate report and
can be re-verified there.

## 1. Executive decision

The released FRESCO/Floodlight implementation (upstream commit
`fedbe41838ff7e7f81766b8295c1fd252fce637a`) is **suitable as one empirical
defense target for controlled Mininet evaluation of network-replayable
actions**. It clones completely, builds without source modification, starts
and remains healthy as an OpenFlow/REST controller, interoperates with a
modern Mininet 2.3.0 / Open vSwitch 2.17.9 testbed over OpenFlow 1.0, and —
for at least one released security application (`blacklist.fre`) — produces
an observable, causally-attributable change in network behavior when
enabled and removed.

The completed work does **not** establish:

- performance of every released FRESCO application (5 of 6 released `.fre`
  applications — `arp_guard.fre`, `flow_monitor.fre`, `host_quarantine.fre`,
  `http_blocker.fre`, `reflector_net.fre` — have not been exercised at all);
- coverage of every APT playbook action;
- coverage of the full 53-playbook / 1,758-action benchmark;
- formal PREVENTED, BLOCKED, DETECTED, or MISSED scoring (explicitly
  deferred at G4 — `docs/g4_report.md`);
- production readiness or compatibility with modern SDN controllers/OpenFlow
  versions beyond the specific validated environment (Java 8, Floodlight
  1.2-era codebase, OpenFlow 1.0 forced on the OVS bridge).

## 2. Gate summary table

| Gate | Objective | Evidence obtained | Decision | Remaining limitation |
|---|---|---|---|---|
| **G0** | Provenance and source completeness | Upstream cloned at `fedbe418...`; all 8 required repository objects (`src`, `fresco_apps`, `lib`, `build.xml`, `pom.xml`, `LICENSE.txt`, `README.md`, `floodlight.sh`) present; 6 `.fre` apps and their backing modules enumerated from source; Apache-2.0 license confirmed unrestricted for research use; actual OpenFlow port (6653, not 6633) confirmed from source; documentation-vs-source discrepancies recorded (no TCP-flood module, no BotMiner/C2 capability exist in this release) | GO | Static audit only — nothing was built or executed |
| **G1** | Reproducible build without source modification | `ant` build, exit code 0, run ID `g1-build-20260718T105451Z`; 584 main + 90 test sources compiled; JAR SHA-256 `de87b0fe646f18544e92de132e72334bb53071f72f07765b1f8480ac59c47550`; zero tracked source changes (`git diff --stat` empty); 2 non-fatal `javac` warnings, no errors | GO | Build reproducibility only — controller never started, no OpenFlow handshake, no FRESCO app loaded |
| **G2** | Controller startup and REST health | PID 12903 alive >60s; OpenFlow listener on port 6653 (actual configured value, not assumed 6633); REST listener on port 8080; 3 REST endpoints (`health`, `memory`, `controller/switches`) returned valid 200 responses; one bounded, orchestration-only fix (removed legacy `-XX:PreBlockSpin=8` JVM flag from the startup script, not from released `floodlight.sh`) | GO | No switch had connected yet (empty switch list is expected, not tested); `FP_FloodlightRTE` REST "loaded" introspection discrepancy open (resolved later at G4 source audit — a REST blind spot, not a functional failure) |
| **G3** | Mininet/OpenFlow interoperability and baseline forwarding | OVS `is_connected:true`, `role:master`, `status:ACTIVE`; switch DPID matched between OVS and Floodlight (`0000000000000001` / `00:00:00:00:00:00:00:01`); bridge forced to `OpenFlow10`, `fail_mode:secure`; 3 controller-installed flow entries with non-zero packet/byte counters after `pingAll`; 0% packet loss between h1/h2 | GO | Proves interoperability and default forwarding only — no FRESCO security application had been loaded or exercised |
| **G4** | Functional validation of one released security application (`blacklist.fre`) | Source-level audit (`docs/g4_blacklist_audit.md`) established the exact loading/execution/removal mechanism before any test ran; authoritative A/B/C replication (Run ID `g4-blacklist-20260719T065006Z`, one boot throughout) showed State A/C = 0% loss both directions with populated flow table, State B (app active) = 100% loss both directions with an empty flow table; result matched the pre-registered source-level prediction exactly; every alternative explanation (runtime failure, manual flow rules, Firewall/StaticFlow REST substitution, source modification, stale evidence) checked against raw evidence and ruled out; a sudo-HOME orchestration bug (Run ID resolved via `$HOME`, wrong under `sudo`) was found and fixed mid-gate, affecting only script path-resolution, not defense behavior | GO | Validates exactly **one** released application under **one** trigger condition (source-IP match); module *loading* is directly logged, module *runtime execution* is evidence-based inference, not a per-packet log (the release contains none); the block is a per-packet controller decision with no flow-mod ever installed, by design — not comparable across all six released apps without separately validating each |

## 3. Reproducibility baseline

The following environment and artifacts are the validated basis for every
GO decision above and for any future replication:

- Ubuntu 22.04.5 LTS (Jammy Jellyfish)
- OpenJDK 8 (`1.8.0_492`, `/usr/lib/jvm/java-8-openjdk-amd64`) — selected
  explicitly per-process; the host's system-wide Java default was never
  changed
- Mininet 2.3.0
- Open vSwitch 2.17.9
- OpenFlow 1.0 (forced on the OVS bridge; the release supports 1.0–1.4)
- Upstream commit `fedbe41838ff7e7f81766b8295c1fd252fce637a`
  (`https://github.com/successlab/fresco-floodlight.git`, branch `master`)
- JAR SHA-256 `de87b0fe646f18544e92de132e72334bb53071f72f07765b1f8480ac59c47550`
  (identical across every controller start from G2 through the authoritative
  G4 run — confirmed directly at each state, not assumed)
- Authoritative G4 Run ID `g4-blacklist-20260719T065006Z`
- Final G4 report commit `4ac2ccdf0e11d1a40a7e029433095e4b2a540494`

## 4. Fidelity assessment

- **No FRESCO/Floodlight source modification was required at any gate.**
  `docs/fidelity_ledger.md` remains empty throughout G0–G4 — not because
  compatibility issues didn't arise, but because every one that did was
  resolved without touching released source (the ledger's own header
  reserves a row for exactly this kind of change, and none was ever needed).
- **Compatibility work was limited to orchestration/runtime handling**, in
  two bounded, fully-documented instances: (a) at G2, removal of a legacy
  `-XX:PreBlockSpin=8` JVM flag from this project's own startup script (the
  released `floodlight.sh` was left untouched); (b) at G4, a fix to this
  project's own `scripts/g4_*.sh` project-root resolution (`$HOME`-derived
  paths broke under `sudo`, where `$HOME=/root`) — this changed how the
  experiment's own evidence-collection scripts locate files on disk, and had
  no effect on FRESCO/Floodlight code, module composition, or the observed
  defense behavior itself.
- **`blacklist.fre` was copied without modification and hash-verified**
  before every load: SHA-256 `20317c7c02ca668c4d3a9a8bb983e99c106a1c88297083035e8d5d6dfc9f6d17`,
  identical to the file at rest in the pristine upstream checkout, recorded
  in `application_audit.txt` for every G4 run.
- **The released application loading and removal mechanisms were
  preserved exactly as designed**, not simulated or substituted: placing an
  unmodified `.fre` file in `fresco_apps/enable/` and restarting the
  controller process (there is no REST/CLI/hot-reload path in the released
  source — confirmed by reading `FP_FloodlightRTE.parseScripts()`, called
  exactly once, from `startUp()`, per `docs/g4_blacklist_audit.md` Q6/Q10).

## 5. Proven empirical capability

The following are established as **direct observations**, drawn from raw
evidence (controller logs, OVS state dumps, REST responses, ping output) at
the cited gates:

- The controller starts and remains healthy (G2: PID alive >60s, REST
  `{"healthy":true}`; reconfirmed at every controller start through G4).
- The Mininet switch connects successfully to the controller over OpenFlow
  (G3/G4: `is_connected:true`, `role:master`, `status:ACTIVE`, matching
  DPID on both sides).
- Baseline forwarding operates normally with zero FRESCO applications
  active (G3, and State A/C of the authoritative G4 run: 0% packet loss,
  populated flow table with non-zero counters).
- The released `blacklist.fre` application loads through the released path
  — file placement plus controller restart — with all three of its modules
  (`FM_flow_sourceIP`, `FM_match_ip`, `FM_drop_flow`) directly confirmed as
  loaded, in the declared graph order, in `controller.log` (G4).
- Enabling it changes traffic behavior from bidirectional success (0% loss)
  to bidirectional failure (100% loss) (G4 State A/B contrast).
- Removing it restores baseline behavior exactly — 0% loss, flow table
  repopulated with the same shape as State A (G4 State C).

The following is established as **causal inference**, not a direct
observation, because the released implementation emits no per-packet
execution log (`docs/g4_blacklist_audit.md` Q8; `docs/g4_report.md`
"Module execution: direct evidence vs. inferred"):

- That the observed traffic behavior is specifically caused by
  `blacklist.fre`'s `FM_flow_sourceIP` → `FM_match_ip` → `FM_drop_flow`
  execution path, rather than some other factor. This inference rests on
  three converging pieces of evidence: the mechanism was predicted from
  source *before* the run and matched exactly, including its specific
  directional signature; the behavioral contrast appears only while the
  application is loaded and disappears when it is removed, under an
  otherwise identical build/topology/traffic/boot; and every checked
  alternative mechanism (manual flow rules, Firewall/StaticFlow REST
  substitution, runtime failure, source modification, stale evidence) was
  ruled out against raw evidence, not assumed absent.

## 6. What remains unproven

- The other 5 released FRESCO applications (`arp_guard.fre`,
  `flow_monitor.fre`, `host_quarantine.fre`, `http_blocker.fre`,
  `reflector_net.fre`) — none has been loaded or exercised.
- Behavior under different topologies (more than 2 hosts, multiple
  switches, realistic multi-hop paths) and different traffic types beyond
  ICMP ping (TCP, UDP, application-layer traffic).
- Scalability and performance overhead (flow setup latency, controller CPU
  under load, behavior with many concurrent flows).
- Concurrent FRESCO applications loaded together (interaction effects, load
  order, event-graph conflicts).
- Controller failure handling (crash recovery, restart-under-load,
  split-brain, HA/clustering — the `SyncManager` persistent-clustering
  store was seen falling back to local-only mode at G2 and was never
  exercised in a clustered configuration).
- Portability to modern OpenFlow versions/controllers beyond the validated
  OpenFlow 1.0 / Floodlight 1.2-era, Java 8 environment.
- Mapping of FRESCO's demonstrated capability to complete APT playbooks
  (multi-stage, multi-action sequences) rather than a single isolated
  action.
- Computation of any formal framework/benchmark score.

## 7. Readiness for thesis evaluation

**Structural applicability:** whether a benchmark action can be represented
and mapped to a relevant defense opportunity.

**Empirical defense performance:** the observed result produced when a
specific defense implementation is actually exercised against a
replayable action.

Gate G4 establishes **empirical defense performance** for exactly one
controlled network-defense case: a source-IP blacklist against ICMP traffic
in a 2-host topology. It does **not** imply either structural or empirical
coverage of the full benchmark — no claim is made here about which
benchmark actions FRESCO's released applications could structurally address,
nor about how any of the other five released applications would perform if
exercised. Those remain open questions for later, separate analysis.

## 8. Recommended next phase

FRESCO system validation (Gates G0–G4) is recommended for closure. The next
phase should be **Empirical Subset Design**, not immediate action selection.
That phase should:

- identify network-replayable benchmark actions (actions that can actually
  be staged and observed in a Mininet/OVS topology, as opposed to actions
  that are host-only, out-of-band, or otherwise not representable in this
  testbed);
- define explicit inclusion and exclusion criteria for that identification,
  stated in advance of selecting any specific action;
- retain full-benchmark structural analysis separately from the empirical
  subset, so structural applicability is never conflated with empirical
  performance (per Section 7);
- assign `evaluation_status` values to benchmark actions (e.g. whether an
  action is in scope for empirical testing at all);
- assign `execution_status` values (e.g. whether a specific action has
  actually been executed and observed, as distinct from merely being in
  scope);
- preserve playbook/stage semantics — an action's position within its
  parent playbook and stage must remain traceable, not flattened into an
  unordered action list;
- select only actions that can be executed against FRESCO's **actual**
  demonstrated or source-verifiable capabilities (per the released `.fre`
  applications and modules enumerated at G0/G4) — never actions that would
  require inventing or assuming a FRESCO capability that was not found in
  the released source.

**This report does not perform that action selection.** Selecting specific
benchmark actions, defining inclusion/exclusion criteria in full, and
assigning `evaluation_status`/`execution_status` values are left as the
explicit next task, pending approval.

## 9. Final scope statement

"This validation establishes that the released FRESCO implementation is
usable as one empirical defense target in a controlled Mininet environment.
It does not establish that FRESCO defends against all actions in the
benchmark, nor does it replace formal action-level observation and
scoring."
