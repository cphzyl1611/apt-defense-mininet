Gate: G0
Status: GO

Commands executed:
- `mkdir -p upstream controller topology attacks scripts docs evidence && git init`
- `./scripts/preflight.sh`
- `git clone https://github.com/successlab/fresco-floodlight.git upstream/fresco-floodlight`
- `git branch reproduction-adaptation && git worktree add controller/fresco-adapted reproduction-adaptation`
- `./scripts/audit_fresco.sh`
- `git -C upstream/fresco-floodlight status` / `diff origin/master --stat` (pristine-checkout verification)
- `grep -RInE 'source=|target=|maven.compiler|java.version|Floodlight|OpenFlow|6633|6653' ...` and follow-up targeted greps for OpenFlow port/version config, TCP-flood terminology, and BotMiner/C2 terminology
- `pgrep -fa java`, `command -v mn`, `command -v ovs-vsctl` (no-install/no-start verification)
- `which python3`, `/usr/bin/python3 --version`, `timedatectl` (environment-risk verification)

Files created:
- `README.md`, `scripts/preflight.sh`, `scripts/audit_fresco.sh`
- `docs/environment_inventory.md`, `docs/upstream_provenance.md`
- `docs/static_audit.md` (raw evidence, preserved unmodified)
- `docs/static_audit_summary.md` (curated summary, this cleanup)
- `docs/fidelity_ledger.md` (empty — no compatibility changes made)
- `docs/g0_report.md` (this file)

Evidence paths:
- `~/apt-defense-mininet/docs/environment_inventory.md`
- `~/apt-defense-mininet/docs/upstream_provenance.md`
- `~/apt-defense-mininet/docs/static_audit.md`
- `~/apt-defense-mininet/docs/static_audit_summary.md`
- Experiment repo commits: `2efd6ec`, `90174a7`, `4a37734` (and this cleanup commit, hash reported after commit)

Upstream repository and commit:
- `https://github.com/successlab/fresco-floodlight.git`, branch `master`,
  commit `fedbe41838ff7e7f81766b8295c1fd252fce637a` (2017-01-24T13:14:20-06:00).
- Pristine copy: `upstream/fresco-floodlight` (verified clean, matches `origin/master`).
- Adaptation worktree: `controller/fresco-adapted` on branch `reproduction-adaptation`,
  currently identical to upstream — no adaptations made.

Required files found or missing:
- `src`, `fresco_apps`, `lib`, `build.xml`, `pom.xml`, `LICENSE.txt`, `README.md`,
  `floodlight.sh` — all **PRESENT**. Nothing missing.

Official modules and applications actually found:
- 6 `.fre` applications: `arp_guard.fre`, `blacklist.fre`, `flow_monitor.fre`,
  `host_quarantine.fre`, `http_blocker.fre`, `reflector_net.fre`.
- Detection/action modules: `FM_find_scan` (scan detection), `FM_find_arpSpoofing`
  (ARP spoofing detection), `FM_drop_flow` (drop), `FM_block_ip` + `BlockAction`
  (block), `FM_quarantine_ip` + `QuarantineAction` (quarantine), `FM_redirect_ip`
  + `RedirectAction` (redirect).
- Runtime configuration: OpenFlow listener port **6653** (not 6633);
  `supportedOpenFlowVersions=1.0, 1.1, 1.2, 1.3, 1.4` declared in
  `floodlightdefault.properties`.

Documentation-versus-source discrepancies:
1. No TCP flood detection/blocking module or application exists under any name
   in this release (exact case-insensitive search across `.java`/`.fre`/
   `.properties`: `tcp.flood`, `tcpflood`, `synflood`, `syn.flood` — no matches).
   A TCP flood blocker must not be claimed unless found by a later, separate
   exact source search.
2. No BotMiner or C2-beacon application exists in this release (exact
   case-insensitive search: `botminer`, `c2 beacon`, `command and control`,
   `botnet` — no matches). Must not be claimed.
3. The commonly assumed default OpenFlow port (6633) is not what this release
   configures; the actual configured port is 6653. This value must be used in
   the G2 controller startup and G3 Mininet/OVS controller target.

License result:
- Apache License 2.0 (full text in `LICENSE.txt`); `NOTICE.txt` contains only a
  standard warranty disclaimer. The Apache-2.0 license permits continuing the
  research reproduction, subject to the License's standard notice-preservation
  requirements. No restriction blocks this use.

Changes made:
- None to FRESCO source (upstream and adaptation worktree remain identical/
  unmodified). Only documentation and audit tooling were added to the
  experiment repository. `docs/fidelity_ledger.md` remains empty.

Core logic affected: no.

Environment-risk note (for G2/G3 planning, no action taken now):
- The active `python3` resolves to `/home/cph/miniconda3/bin/python3` ->
  `python3.13` (Python 3.13.13), a Conda interpreter — not the Ubuntu system
  interpreter. `/usr/bin/python3` -> `python3.10` (Python 3.10.12) is the
  Ubuntu system Python that the `mininet` apt package installs against.
  Before starting Mininet, this distinction must be checked explicitly and the
  Ubuntu Mininet package must not be invoked through the Conda Python, or
  imports/behavior may silently diverge from the packaged Mininet.
- System timezone is `America/New_York`, currently **UTC-04:00 (EDT)**, not
  UTC. All later experiment timestamps (controller logs, Mininet logs, pcaps,
  evidence `metadata.env`) must be normalized to UTC, or the local offset must
  be explicitly recorded and corrected for, before evidence collection and
  cross-run comparison.

Verification performed:
- Re-confirmed upstream worktree clean and matching `origin/master`.
- Re-confirmed all 8 required repository objects present.
- Confirmed no Floodlight/FRESCO Java process running (only unrelated system
  service `wazuh-indexer` observed).
- Confirmed `mn` and `ovs-vsctl` remain not installed.
- Confirmed no `sudo` or package install command was executed at any point
  during G0.
- Confirmed OpenFlow port (6653) and supported version list (1.0–1.4) directly
  from source/properties, not from documentation assumptions.
- Confirmed absence of TCP-flood and BotMiner/C2 terminology via exact,
  whole-repository, case-insensitive searches.
- Confirmed active `python3` path/version and contrasted with `/usr/bin/python3`.
- Confirmed system timezone and current UTC offset via `timedatectl`.

Recommended next action:
Gate G0 is formally closed as GO. Awaiting explicit approval before beginning
Gate G1 (bounded, non-invasive build attempt). No packages will be installed
and no build will be attempted until that approval is given.
