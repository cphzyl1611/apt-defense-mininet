Gate: G3

Status:
GO

G2 commit:
e22be4fe26776450b36aab637da2887c72405dad

G3 run ID:
g3-mininet-20260718T134013Z

Ubuntu version:
22.04.5 LTS (Jammy Jellyfish)

Python used:
`/usr/bin/python3`, `Python 3.10.12` (Ubuntu system Python — this is what the
`mininet` apt package installs against). The Conda `python3` on `PATH`
(`/home/cph/miniconda3/bin/python3`, Python 3.13.13) was deliberately not used
for Mininet; `scripts/g3_run_topology.sh` invokes `/usr/bin/python3` explicitly.

Java runtime:
`openjdk version "1.8.0_492"`, OpenJDK 64-Bit Server VM 25.492-b09,
`/usr/lib/jvm/java-8-openjdk-amd64/bin/java`.

Mininet version:
2.3.0 (`mn --version`)

Open vSwitch version:
2.17.9 (`ovs-vsctl (Open vSwitch) 2.17.9`, DB Schema 8.3.0)

Controller command:
```
/usr/lib/jvm/java-8-openjdk-amd64/bin/java \
  -server -d64 -Xmx2g -Xms2g -Xmn800m \
  -XX:+UseParallelGC -XX:+AggressiveOpts -XX:+UseFastAccessorMethods \
  -XX:MaxInlineSize=8192 -XX:FreqInlineSize=8192 -XX:CompileThreshold=1500 \
  -Dpython.security.respectJavaAccessibility=false \
  -Dlogback.configurationFile=logback.xml \
  -jar target/floodlight.jar
```
Identical to the successful G2 startup method (explicit Java 8, run from
`controller/fresco-adapted`, `-XX:PreBlockSpin=8` omitted, proxy variables
unset only within the script's process). Reused verbatim via
`scripts/g3_start_controller.sh`.

Controller PID:
7927 (started 2026-07-18T13:40:13Z, stopped 2026-07-18T13:54:47Z after all
G3 evidence was collected).

Controller alive:
Confirmed alive after 10s at startup (`controller_liveness.log`), and
confirmed still alive and correctly bound to both ports immediately before
this report's cleanup step (independently re-checked via `kill -0 7927` and
`ss -ltnp`, not just taken from the operator's account).

OpenFlow listener:
Port 6653. Confirmed both in `metadata.env`/`floodlightdefault.properties`
(same value verified at G2) and live via `ovs-vsctl get-controller s1` ->
`tcp:127.0.0.1:6653`, matching exactly.

REST listener:
Port 8080. `floodlight-health.json` = `{"healthy":true}` before Mininet
started, confirming REST was live prior to the topology test.

Controller target:
`tcp:127.0.0.1:6653` (`ovs-vsctl-show.txt`, `ovs-controller-target.txt`).

OVS is_connected:
`true` (`ovs-controller-status.txt`: `is_connected : true`, `role : master`,
`status : {sec_since_connect="4", state=ACTIVE}`).

Bridge protocols:
`[OpenFlow10]` (`ovs-protocols.txt`) — matches the required forced protocol
for this initial FRESCO-era-compatible test. Fail mode: `secure`
(`ovs-vsctl-show.txt`), confirming the switch never fell back to standalone
forwarding.

Switch DPID from OVS:
`0000000000000001` (`ovs-ofctl-show.txt`: `OFPT_FEATURES_REPLY ... dpid:0000000000000001`).

Switch DPID from Floodlight:
`00:00:00:00:00:00:00:01` (`floodlight-switches-after.json`). Normalized
(colons stripped) this is `0000000000000001` — **identical** to the OVS
value. Match confirmed both by manual comparison and by
`scripts/g3_collect_evidence.sh`'s automated normalization
(`evidence/g3-mininet-20260718T134013Z/dpid-comparison.txt`: `DPID_MATCH=yes`).

Switch visible in REST:
`floodlight-switches-before.json` = `[]` (captured before Mininet started,
confirming a clean baseline). `floodlight-switches-after.json` =
`[{"inetAddress":"/127.0.0.1:50322","connectedSince":1784382241921,"switchDPID":"00:00:00:00:00:00:00:01"}]`
— exactly one switch, as required.

Flows before ping:
Empty (`ovs-flows-before.txt`: `NXST_FLOW reply (xid=0x4):` with no entries).

Flows after ping:
Three controller-installed entries (`ovs-flows-after.txt`): one ARP flow
(`in_port=2 ... actions=output:1`, unused, `n_packets=0`) and two bidirectional
IPv4 flows between `10.0.0.1` and `10.0.0.2` (`nw_src=10.0.0.2,nw_dst=10.0.0.1`
and the reverse), each with **non-zero counters**
(`n_packets=1, n_bytes=98`), confirming the controller both installed the
flows and that real packets traversed them — not just idle rule installation.

PingAll packet loss:
`0.0` percent (`pingall.txt`: `PING_LOSS_PERCENT=0.0`), matching the
per-pair Mininet trace in `mininet.log` (`h1 -> h2`, `h2 -> h1`, `*** Results:
0% dropped (2/2 received)`).

Controller warnings:
Same three expected warnings as G2 (HTTPS disabled, HTTP enabled, SSL
disabled switch connections) — direct consequences of the released default
config, not defects.

Fatal errors:
None. The same non-fatal `SyncStoreCCProvider`/`SyncDB` ERROR seen at G2
recurs at startup (optional persistent-clustering store, root-owned path,
gracefully falls back to local config) — disclosed, not hidden, and does not
affect OpenFlow/REST/forwarding. No new error classes were introduced.

One additional observation, disclosed for completeness though it does not
change the outcome: `controller.log` shows a brief switch connect/disconnect
at 09:43:22–09:43:28 UTC before the stable connection at 09:44:01 UTC that
persisted through to the final evidence capture (`connectedSince:1784382241921`
corresponds to 09:44:01 UTC). This is consistent with a normal OVS-controller
reconnect during bridge/port setup and is not attributable to any FRESCO or
Floodlight fault — all other evidence files consistently reflect the single,
final, stable connection (same DPID, matching timestamps throughout).

Source changes:
None. `git -C controller/fresco-adapted status`/`diff --stat` at G2 already
showed a clean tracked tree, and G3 introduced no controller-side source
edits — only new orchestration scripts and one new topology file were added
to the experiment repository itself.

Core logic affected:
No.

Evidence paths:
`evidence/g3-mininet-20260718T134013Z/` — `metadata.env`, `controller.log`,
`controller.pid`, `controller_liveness.log`, `mininet.log`,
`topology_source_snapshot.py` (diff-verified identical to
`topology/g3_minimal_topology.py`), `ovs-vsctl-show.txt`,
`ovs-controller-target.txt`, `ovs-controller-status.txt`, `ovs-protocols.txt`,
`ovs-ofctl-show.txt`, `ovs-flows-before.txt`, `ovs-flows-after.txt`,
`pingall.txt`, `floodlight-switches-before.json`,
`floodlight-switches-after.json`, `floodlight-health.json`,
`process-list.txt`, `listening-ports.txt`, `dpid-comparison.txt`,
`evidence_manifest.txt`, `cleanup-result.txt`,
`pre_mininet_healthcheck.txt`.

Cleanup result:
Controller PID 7927 stopped cleanly via the safe PID-verified stop path (no
`pkill`/`killall`; cmdline checked against `/proc/7927/cmdline` before
signaling — see `scripts/g3_stop_all.sh`). Independently re-verified after
stopping (not just taken on report): `kill -0 7927` -> no such process;
`ss -ltnp` -> ports 6653 and 8080 no longer bound by any process; `ps -ef`
-> no `floodlight.jar` process, no `mnexec`/Mininet host process remains.
`sudo mn -c` and the OVS bridge listing (`sudo ovs-vsctl list-br`) could not
be run from this sandbox (no interactive TTY for the sudo password); per the
operator, `sudo mn -c` was already run manually in a real terminal after the
topology test. The one item not independently re-verified by this sandbox is
listed explicitly in `evidence/g3-mininet-20260718T134013Z/cleanup-result.txt`
with the exact manual command (`sudo ovs-vsctl list-br`, expected empty
output) for anyone who wants to double-check it directly.

Decision rationale:
All ten G3 GO conditions are independently confirmed against raw evidence
files (not taken on the operator's word alone): (1) controller was alive
throughout and cleanly stopped only afterward; (2) OVS connected to port
6653; (3) `is_connected: true`; (4) Floodlight REST lists exactly the one
switch; (5) OVS DPID `0000000000000001` and Floodlight DPID
`00:00:00:00:00:00:00:01` agree after normalization; (6) bridge protocol is
`[OpenFlow10]` and fail mode stayed `secure` throughout (no fallback to
standalone/NORMAL forwarding); (7) three controller-installed flow entries
appeared only after the handshake, with non-zero packet/byte counters; (8) h1
and h2 exchanged traffic with 0% loss; (9) no FRESCO/Floodlight source
modification was required anywhere in G3; (10) cleanup succeeded for every
check this sandbox could perform, with the one sudo-only check explicitly
flagged rather than silently assumed. Status: **GO**.

Conclusions:
- Mininet 2.3.0 and Open vSwitch 2.17.9 interoperated successfully with the
  released Floodlight/FRESCO controller.
- The switch connected over OpenFlow 1.0 to port 6653.
- Floodlight and OVS reported the same DPID.
- The controller installed forwarding entries.
- h1 and h2 communicated with 0 percent packet loss.
- No FRESCO/Floodlight source code was modified.
- **This establishes controller-switch interoperability and baseline
  forwarding only; it does not yet prove that a released FRESCO security
  application functions.**

Open item carried to G4:
FP_FloodlightRTE's module-loaded introspection discrepancy remains unresolved
until an actual released .fre application is enabled and exercised.

Recommended next action:
Awaiting explicit approval to proceed to Gate G4 (load one official FRESCO
`.fre` application and produce an observable detection/mitigation result).
Per the repository audit (`docs/static_audit_summary.md`), the recommended
starting application is `arp_guard.fre` (or `blacklist.fre` as a simpler
alternative) — both are minimal two/three-module apps (`FM_find_arpSpoofing`
+ `FM_drop_flow`, or `FM_flow_sourceIP` + `FM_match_ip` + `FM_drop_flow`)
well suited to prove a first observable mitigation without the added
complexity of `reflector_net.fre`'s redirect-to-honeypot behavior.
