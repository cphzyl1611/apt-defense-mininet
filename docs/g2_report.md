Gate: G2

Status:
GO

G1 closure commit:
c5271917b32abf5b600793537135a4b12c05a4ab

G2 run ID:
g2-controller-20260718T121237Z (first attempt g2-controller-20260718T121151Z failed and is preserved as bounded-debugging evidence; see "Source changes" below)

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
Run from `/home/cph/apt-defense-mininet/controller/fresco-adapted` (required so
the default relative config-file path resolves correctly — see "Configuration
used" below). This mirrors the released `floodlight.sh` JVM options, with an
explicit Java 8 binary substituted for the bare `java` on `PATH`, and with the
literal `-XX:PreBlockSpin=8` flag removed (see "Source changes").

Java runtime:
`openjdk version "1.8.0_492"`, OpenJDK 64-Bit Server VM 25.492-b09,
`/usr/lib/jvm/java-8-openjdk-amd64/bin/java`. Global Java default unchanged.

Configuration used:
`src/main/resources/floodlightdefault.properties`. This is the release's
default (`CmdLineSettings.DEFAULT_CONFIG_FILE`), a **relative path** resolved
against the process's current working directory
(`FloodlightModuleLoader.loadModulesFromConfig` opens it via `new File(fName)`
+ `FileInputStream`, not a classpath resource) — confirmed by reading
`CmdLineSettings.java` and `FloodlightModuleLoader.java`. This is why the
controller must be started from `controller/fresco-adapted` and not from an
arbitrary directory or from `target/`. Verified content (not assumed):
- `net.floodlightcontroller.core.internal.FloodlightProvider.openFlowPort=6653`
- `net.floodlightcontroller.core.internal.OFSwitchManager.supportedOpenFlowVersions=1.0, 1.1, 1.2, 1.3, 1.4`
- `net.floodlightcontroller.restserver.RestApiServer.useHttp=YES`, `useHttps=NO`, `httpPort=8080`
- `floodlight.modules` includes `edu.frescoplus.core.FP_FloodlightRTE` and
  `edu.frescoplus.securitykernel.SecurityKernel`
- The JAR's `Main`/`CmdLineSettings` (args4j) accepts a config file override via
  `-cf`/`--configFile`; not used here since the default was appropriate.

Controller PID:
12903

Process alive after 10 seconds:
Yes (`evidence/g2-controller-20260718T121237Z/liveness.log`, checked
2026-07-18T12:12:47Z, `ps -fp 12903` succeeded).

Process alive after 60 seconds:
Yes (same file, checked 2026-07-18T12:13:37Z, `ps -fp 12903` succeeded).
Controller was kept running further (to ~12:18:47Z) to complete health checks
and REST tests, then stopped cleanly.

OpenFlow listener:
Listening. `ss -ltnp` shows `*:6653` owned by `("java",pid=12903)`. Matches
the port read directly from `floodlightdefault.properties`, not an assumed
6633/6653 default. Controller log confirms:
`INFO [n.f.c.i.Controller] OpenFlow port set to 6653` and
`INFO [n.f.c.i.OFSwitchManager] Listening for switch connections on /0.0.0.0:6653`.

REST/API listener:
Listening. `ss -ltnp` shows `*:8080` owned by `("java",pid=12903)`. Controller
log confirms: `INFO [o.r.C.I.Server] Starting the Simple [HTTP/1.1] server on
port 8080`. HTTPS is disabled per config (`useHttps=NO`, port 8081 unused) —
this is the released default, not a fault.

REST endpoint tested:
Three endpoints verified against source (`CoreWebRoutable.java`, `basePath=
/wm/core`, wired via `Controller.java:797` `addRestletRoutable`) before being
treated as authoritative:
- `GET /wm/core/health/json`
- `GET /wm/core/memory/json`
- `GET /wm/core/controller/switches/json`

REST result:
All three returned HTTP 200 with valid JSON, confirmed both by direct `curl`
output and by matching `LogService` access-log lines in `controller.log`:
- `/wm/core/health/json` → `{"healthy":true}` — valid non-empty response.
- `/wm/core/memory/json` → `{"total":2042626048,"free":1703483344}` — valid
  non-empty response.
- `/wm/core/controller/switches/json` → `[]` — valid **empty** response. This
  is expected at Gate G2: no OpenFlow switch has connected because Mininet has
  not been started. Not treated as a failure.

Modules loaded:
Per `floodlightdefault.properties`, and cross-checked live against
`/wm/core/module/loaded/json` (supplementary check; not one of the three
required candidate endpoints):
- Core Floodlight modules (`FloodlightProvider`, `RestApiServer`,
  `OFSwitchManager` (implicit), `TopologyManager`, `LinkDiscoveryManager`,
  `DeviceManagerImpl`, `StaticFlowEntryPusher`, `Firewall`, `ACL`,
  `LoadBalancer`, `StatisticsCollector`, `ThreadPool`, storage/debug services,
  `SyncManager`) all report `loaded:true`.
- `edu.frescoplus.securitykernel.SecurityKernel`: `loaded:true`.
- `edu.frescoplus.core.FP_FloodlightRTE`: `loaded:false` per this endpoint,
  **but** no corresponding error or exception appears anywhere in
  `controller.log`, and `FP_FloodlightRTE` does implement `IFloodlightModule`
  with `init()`/`startUp()` (confirmed by reading its source). If its `init()`
  had thrown, `FloodlightModuleLoader` would have logged
  `"Failed to run controller modules"` and the JVM would have exited(1) — that
  did not happen; the controller ran normally for the full session. Reading
  `ModuleLoaderResource.retrieveInternal()` shows this endpoint's `loaded`
  flag only detects modules that exported at least one `IFloodlightService`;
  both `SecurityKernel` and `FP_FloodlightRTE` declare `provides:{}` (no
  exported services), so this specific introspection heuristic is not a
  reliable signal for either of them, and the `true`/`false` split between the
  two is not fully explained by this reading alone. **This is flagged as an
  open item for Gate G4** (when a `.fre` app is actually enabled and exercised)
  rather than resolved here — it does not affect G2's pass criteria, since
  none of the six G2 GO conditions depend on this specific endpoint. Raw
  supplementary evidence preserved at
  `evidence/g2-controller-20260718T121237Z/module_loaded_supplementary.json`.
- `net.floodlightcontroller.jython.JythonDebugInterface`: `loaded:false`
  despite being listed in `floodlight.modules`. Not investigated further at
  G2; optional debug interface, unrelated to FRESCO or OpenFlow function.

Warnings:
- `WARN [n.f.r.RestApiServer] HTTPS disabled; HTTPS will not be used...` —
  expected, matches `useHttps=NO` in the released config.
- `WARN [n.f.r.RestApiServer] HTTP enabled; Allowing unsecure access...` —
  expected, matches `useHttp=YES`.
- `WARN [n.f.c.i.OFSwitchManager] SSL disabled. Using unsecure connections...`
  — expected, matches `useSsl=NO`.
All three are direct, correct consequences of the released default
configuration, not defects.

Fatal errors:
None. One non-fatal **ERROR**-level log entry was observed and is disclosed
in full (not hidden): `[o.s.s.i.c.DelegatingCCProvider] Failed to initialize
provider org.sdnplatform.sync.internal.config.SyncStoreCCProvider`, caused by
`Directory /var/lib/floodlight/SyncDB cannot be created` (a root-owned system
path we correctly did not create or chmod, per the no-`sudo` constraint for
this gate). This is the `SyncManager`'s optional persistent-clustering Derby
store; per the very next log line
(`INFO [o.s.s.i.c.FallbackCCProvider] Cluster not yet configured; using
fallback local configuration`), the controller gracefully degrades to local,
non-persistent, single-node configuration and continues normally. It does not
block controller startup, OpenFlow, the REST API, or FRESCO module loading,
and is unrelated to FRESCO/Floodlight security logic. Full stack trace
preserved verbatim in
`evidence/g2-controller-20260718T121237Z/controller.log` (lines 4–58).

Source changes:
None to FRESCO/Floodlight source. One bounded runtime-invocation correction
was required and is fully documented:
- **First attempt** (`g2-controller-20260718T121151Z`) failed immediately:
  `Unrecognized VM option 'PreBlockSpin=8'` / `Error: Could not create the
  Java Virtual Machine.` Root cause: `-XX:PreBlockSpin=8`, copied from the
  released `floodlight.sh`'s `JVM_OPTS`, is a legacy HotSpot flag removed from
  later JDK 8 update builds; this host's JDK (`1.8.0_492`, a late/backported
  build) rejects it at JVM launch, before any Floodlight/FRESCO code runs.
- **Fix**: removed `-XX:PreBlockSpin=8` from the JVM option list in
  `scripts/g2_start_controller.sh` (my own orchestration script — `floodlight.sh`
  itself, part of the released repository, was left untouched and unmodified).
  This is a JVM-invocation compatibility correction only; it does not alter
  FRESCO or Floodlight source, logic, thresholds, or module composition.
- Second attempt (`g2-controller-20260718T121237Z`) succeeded immediately.
  One bounded attempt used, within the two-attempt limit. First-failure
  evidence fully preserved at
  `evidence/g2-controller-20260718T121151Z/` (`controller.log`,
  `metadata.env`, `liveness.log`).
- `git -C controller/fresco-adapted status` / `diff --stat` after the run:
  no tracked changes (only the untracked `target/` build directory, as at G1).

Core logic affected:
No.

Evidence paths:
- `evidence/g2-controller-20260718T121151Z/` — first (failed) attempt,
  preserved as bounded-debugging evidence.
- `evidence/g2-controller-20260718T121237Z/` — successful run: `metadata.env`,
  `controller.log`, `liveness.log`, `healthcheck.txt`, `controller_tail.log`,
  `rest_tests.log`, `rest_wm_core_health_json.txt`,
  `rest_wm_core_memory_json.txt`, `rest_wm_core_controller_switches_json.txt`,
  `module_loaded_supplementary.json`, `stop_result.txt`.

Decision rationale:
All six G2 GO conditions are independently verified with fresh evidence: (1)
controller alive well beyond 60 seconds; (2) OpenFlow port 6653 (the actual
configured value, not an assumption) listening and owned by the controller
PID; (3) REST/API port 8080 listening and owned by the controller PID, per
the release config's `useHttp=YES`; (4) three valid local REST responses
obtained and cross-verified against `controller.log` access records; (5) no
fatal module-loading error — the only ERROR observed is an optional,
gracefully-degraded persistent-storage feature unrelated to FRESCO/OpenFlow
function; (6) zero FRESCO/Floodlight source changes — the only correction was
a JVM flag in a new orchestration script. Status: **GO**.

Recommended next action:
Awaiting explicit approval to proceed to Gate G3 (minimal Mininet/Open vSwitch
topology). No Mininet or Open vSwitch packages have been installed. The
`FP_FloodlightRTE` "loaded" introspection discrepancy noted above should be
kept in mind and re-examined once a `.fre` application is actually enabled at
Gate G4, but does not block G3.
