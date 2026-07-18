# Gate G4 Source-Level Audit: `blacklist.fre`

- Generated at: 2026-07-18T14:20:00Z (UTC)
- Source commit (upstream and adaptation, identical): `fedbe41838ff7e7f81766b8295c1fd252fce637a`
- `fresco_apps/blacklist.fre` SHA-256 (adaptation worktree, identical to
  upstream): `20317c7c02ca668c4d3a9a8bb983e99c106a1c88297083035e8d5d6dfc9f6d17`

## 1. What exact modules does `blacklist.fre` invoke?

Three modules, wired as a linear graph (`fresco_apps/blacklist.fre`):
1. `FM_flow_sourceIP` (id 1, event `INCOMMING_FLOW`, no parameters) — extracts
   the source IP of the triggering packet.
2. `FM_match_ip` (id 2, event `PUSH`, parameter `["10.0.0.2"]`, input `1:1:1`)
   — compares module 1's output IP against the hardcoded value `10.0.0.2`.
3. `FM_drop_flow` (id 3, event `PUSH`, input `1:2:1`) — takes module 2's
   boolean result and calls `library.DROP()` if true, `library.FORWARD()` if
   false.

All three classes exist at
`src/main/java/edu/frescoplus/module/{FM_flow_sourceIP,FM_match_ip,FM_drop_flow}.java`
— read in full, confirmed present and functionally complete.

## 2. What input fields or parameters does it require?

Only one external parameter: the IP address string in `FM_match_ip`'s
`parameters` array (`"10.0.0.2"`). Everything else is derived from the live
packet (source IP via `FP_LibFloodlight.getSrcIP()`,
`FP_LibFloodlight.java:309-323`, which reads the Ethernet/IPv4 or Ethernet/ARP
payload from the PacketIn).

## 3. Does it blacklist a source IP, destination IP, or another field?

**Source IP.** `FM_flow_sourceIP` explicitly extracts the *source* address
(`ipv4.getSourceAddress()` / `arp.getSenderProtocolAddress()`). The app
blocks any flow whose source IP is `10.0.0.2` — in our topology, **h2**.
This is directional: traffic *originating from* h2 is blocked; traffic
*destined to* h2 is not directly matched (but see finding under Q12 — the
round trip still fails because h2's reply is itself blocked).

## 4. Where is the blacklist value configured?

Hardcoded in the `.fre` file itself (`"parameters": ["10.0.0.2"]`), parsed by
`FM_match_ip`'s constructor (`FM_match_ip.java:27-29`,
`this.matchIP = library.parseIPv4(ip_to_match)`, which calls
`IPv4.toIPv4Address(s)`). Not read from any external config, REST call, or
environment variable.

## 5. Is the value hard-coded, interactive, API-provided, or from another module?

Hard-coded in the released `.fre` file at rest. To target a different IP the
`.fre` file's JSON would need to be edited — not required for this test since
`10.0.0.2` already matches h2's planned address exactly.

## 6. How is `blacklist.fre` loaded?

`FP_FloodlightRTE.startUp()` (`FP_FloodlightRTE.java:839-843`) calls
`parseScripts()` **exactly once**, at controller startup:
```java
public void startUp(FloodlightModuleContext context) {
    floodlightProvider.addOFMessageListener(OFType.PACKET_IN, this);
    parseScripts();
}
```
`parseScripts()` (`FP_FloodlightRTE.java:731-746`) lists all files in
`FRESCO_SCRIPTS_LOCATION = "fresco_apps/enable"` — a **relative path**,
resolved the same way as the main config file, i.e. against the process's
current working directory (`controller/fresco-adapted`). Any file ending in
`.fre` in that directory is parsed and loaded via `parseScript()`
(`FP_FloodlightRTE.java:748-786`): read bytes → Jackson `ObjectMapper` decodes
into `FP_script` → for each declared module, reflectively load
`edu.frescoplus.module.<Type>`, construct it via its
`(FP_LibFloodlight, String id, String type, String event, String[] pars, String[] inputs)`
constructor, add it to an `FPM_Graph`, and register its `event` string with
`FP_EventManager`.

**There is no REST endpoint, CLI command, or directory watcher for loading
apps** (confirmed: no `RestletRoutable` implementation exists anywhere under
`edu.frescoplus`; `parseScripts()` is called from exactly one place, and
nowhere is it scheduled or re-invoked). **Loading requires: place the `.fre`
file in `fresco_apps/enable/`, then (re)start the controller process.**
Unloading requires: remove the file, then restart. This is a real, documented
constraint of the released implementation, not an orchestration choice.

## 7. How is application-loading success observed?

Two INFO-level log lines per successfully loaded app, both via the
already-in-use logback root logger (no config change needed):
- `"Loading Fresco Scripts: " + script.toString()` (once per `.fre` file)
- `"Loading " + moduleClass.getName() + " Module in the Floodlight controller."`
  (once per module in the file — 3 lines for `blacklist.fre`)

If the `enable/` directory has files but none end in `.fre`, nothing is
logged at all (silent no-op) — this is exactly what happened in every G2/G3
run, where `fresco_apps/enable/` contained only `readme.txt`. If the
directory were completely empty, `log.error("[FRESCO] No FRESCO script
found!")` would fire instead. If `parseScript()` throws (bad JSON, missing
module class, reflection failure), the exception is caught and only
`e.printStackTrace()` is called (`FP_FloodlightRTE.java:784-786`) — this
prints a raw Java stack trace to stderr (captured in `controller.log` via the
existing `2>&1` redirect) rather than a formatted log line, and does **not**
stop the controller or other apps from loading. Evidence collection must
therefore check for both the two INFO lines (success) and any
`edu.frescoplus`-prefixed stack trace (failure), not just controller
aliveness.

## 8. How is application execution observed?

Every PacketIn is delivered to `FP_FloodlightRTE.receive()`
(`FP_FloodlightRTE.java:126-171`), which calls
`fpeManager.raiseEvent(cntx, FP_Event.PACKET)` to run any registered app
graph, then checks `library.getForwardingDecesion(cntx)`. There is **no
per-packet log line** in the released code for a match/drop decision (no
`log.info` in `FM_match_ip`/`FM_drop_flow`/`getForwardingDecesion`) — the
released app is functionally silent per-packet. Execution must therefore be
observed indirectly: (a) the two startup log lines above, (b) the resulting
traffic behavior (see Q9), and (c) repeated PacketIn traffic to the
controller for the blocked direction (since no flow is ever cached for it —
see Q9), which will be visible only as an absence of a corresponding flow
entry plus continued controller-side packet handling.

## 9. How is the generated drop action translated into an OpenFlow rule?

**It is not.** `FP_LibFloodlight.DROP()` (`FP_LibFloodlight.java:542-545`) is
explicitly commented in the source: *"Drop a specific flow but not install
blocking rules"*. It only records `Command.STOP` in an in-memory map
(`commandDic`) keyed by the current packet's context. Back in `receive()`,
this causes an **early return of `Command.STOP`** (`FP_FloodlightRTE.java:
146-148`) — which, per Floodlight's `IOFMessageListener` contract, halts the
listener chain for this PacketIn **before** `net.floodlightcontroller.
forwarding.Forwarding` (a later-registered listener) ever sees it. Forwarding
is the module that installs `OFFlowMod`s; since it never runs for blocked
packets, **no flow-mod is installed for the blocked direction, ever** — not
a drop-action rule, not anything. Every subsequent packet matching
`src=10.0.0.2` independently re-triggers this same evaluate-and-stop cycle at
the controller (no switch-side caching of the decision).

Conversely, for **non-matching** traffic, `FM_drop_flow` calls
`library.FORWARD()` → `Command.CONTINUE` is returned → the packet falls
through to `Forwarding`, which installs a normal flow-mod exactly as observed
with zero FRESCO apps active in Gate G3.

**Consequence for evidence design:** the "generated defensive rule" for this
specific app is the *absence* of an ALLOW flow-mod for the blocked direction
(contrasted with a present ALLOW flow-mod for the unblocked direction), not a
DROP flow-mod with counters. This must be stated plainly in the G4 report
rather than assumed away — items 4-6 of the plan's "required causal evidence"
list (rule appears / matches input / counters increase) do not literally
apply to this app's architecture and will be marked "not applicable to this
app's design (verified from source)" rather than forced into a shape the
evidence cannot take.

## 10. How is the application stopped or removed?

Remove `blacklist.fre` from `fresco_apps/enable/` and restart the controller
process. There is no dynamic unload, no REST call, no signal handler for
this. `parseScripts()` runs only once, at `startUp()`.

## 11. Is the application compatible with OpenFlow 1.0?

Yes. The app never constructs an OpenFlow message itself — it only reads
already-decoded Ethernet/IPv4/ARP payloads from the PacketIn's bound context
(`IFloodlightProviderService.bcStore`), and its only OpenFlow-facing effect
(for non-blocked traffic) is to *not* interfere with `Forwarding`, which
Gate G3 already proved installs correct OpenFlow 1.0 flow-mods end-to-end
(`priority=1,ip,in_port=...` entries, `evidence/g3-mininet-20260718T134013Z/
ovs-flows-after.txt`). For blocked traffic, the effect is purely
controller-local (no OpenFlow message sent at all). No OF-version-specific
code path is touched.

## 12. Can the application be exercised using h1=10.0.0.1 and h2=10.0.0.2?

Yes, directly — the hardcoded blacklist value `10.0.0.2` already equals h2's
planned address exactly, no `.fre` edit needed. **Important directionality
finding:** because the match is on *source* IP:
- `h2 -> h1` (ICMP request, src=10.0.0.2): matched and dropped immediately at
  the controller; the packet never reaches h1.
- `h1 -> h2` (ICMP request, src=10.0.0.1): not matched, forwarded normally,
  reaches h2. But h2's ICMP **reply** (src=10.0.0.2) *is* matched and
  dropped, so `h1 ping h2` will still show as failed/100% loss even though
  the request got through — the failure is on the return leg.

The G4 traffic tests must explicitly test both `h1 -> h2` and `h2 -> h1`
pings (not just an aggregate `pingAll`) so the block's directionality is
unambiguous in the evidence, and must not misinterpret "h1's ping to h2
fails" as "h1's traffic was blocked" when the actual blocked packets are h2's
replies.

## 13. Does any step require editing released FRESCO/Floodlight source?

No. Loading is a matter of file placement (copying an existing, unmodified
`.fre` file into an existing, unmodified directory) plus a controller
restart using the exact same startup method already used and proven at
G2/G3. No `.java` file needs to change.

## 14. Does the released code contain everything required for this test?

Yes. All three module classes, the parser/loader (`FP_FloodlightRTE`), the
event manager (`FP_EventManager`), the graph representation (`FPM_Graph`),
and the `.fre` file itself are all present, unmodified, in the released
source tree at the audited commit.

## 15. Does loading `blacklist.fre` resolve or clarify the prior
    `FP_FloodlightRTE` `loaded:false` introspection discrepancy?

**Yes — fully resolved, with a definitive root cause, independent of running
any test.** `FP_FloodlightRTE.getModuleServices()` and `.getServiceImpls()`
(`FP_FloodlightRTE.java`, ~lines 789-799) both explicitly `return null` — the
module exports **zero** `IFloodlightService` implementations by design. The
`/wm/core/module/loaded/json` endpoint (`ModuleLoaderResource.
retrieveInternal()`) can only mark a module `loaded:true` if an instance of
it (or one of its exported services) appears among the Floodlight module
context's registered service attributes
(`FloodlightModuleLoader.initModules()`, which only ever calls
`context.addService(...)` for modules with non-empty `getServiceImpls()`).
Since `FP_FloodlightRTE` provides no service, it can **never** satisfy that
check, regardless of whether it started successfully — this is a REST
introspection blind spot in the released code, not a functional failure. By
contrast, `SecurityKernel.getServiceImpls()` explicitly registers
`ISecurityKernelService`, which is why *it* shows `loaded:true` — and its
`init()`/`startUp()` are both empty `// TODO Auto-generated method stub`
bodies, meaning SecurityKernel does nothing at runtime for this app; all of
`blacklist.fre`'s actual logic runs inside `FP_FloodlightRTE`. Confirmed
independently by re-reading the G2/G3 `controller.log` files: neither shows
any `FP_FloodlightRTE`/`FRESCO`-tagged log line, because `fresco_apps/
enable/` held only `readme.txt` (not `.fre`) at that time —
`parseScripts()`'s "no script found" error only fires when the directory is
*completely* empty, not merely free of `.fre` files, so the loop silently
found and skipped the one non-`.fre` file. This is fully consistent with
`FP_FloodlightRTE.startUp()` having run correctly every time.

---

## G4 Audit Decision

**BLACKLIST_READY**

- The exact application-loading mechanism is found and fully understood
  (file placement in `fresco_apps/enable/` + controller restart).
- All three referenced modules (`FM_flow_sourceIP`, `FM_match_ip`,
  `FM_drop_flow`) exist, are complete, and require no source changes.
- The blacklist parameter (`10.0.0.2`) is already deterministic and already
  matches the planned h2 address — no `.fre` edit needed.
- The defensive effect is observable, though not as a flow-table drop rule
  (see Q9) — as directional ping failure plus the presence/absence of
  startup log lines and forwarding flow-mods. This is disclosed precisely
  rather than assumed to look like a typical firewall rule.
- No core FRESCO/Floodlight source modification is required.
