# FRESCO Static Audit — Summary

Curated summary of `docs/static_audit.md` (raw evidence, preserved unmodified).
Minified JavaScript, bundled web UI resources, and unrelated Floodlight core
classes are excluded here for readability.

- Generated at: 2026-07-18T06:35:00-04:00
- Source: `upstream/fresco-floodlight`

## Upstream commit

- Repository: `https://github.com/successlab/fresco-floodlight.git`
- Branch: `master`
- Commit: `fedbe41838ff7e7f81766b8295c1fd252fce637a`
- Commit date: `2017-01-24T13:14:20-06:00`

## Required repository objects

| Object | Status |
|---|---|
| `src` | PRESENT |
| `fresco_apps` | PRESENT |
| `lib` | PRESENT |
| `build.xml` | PRESENT |
| `pom.xml` | PRESENT |
| `LICENSE.txt` | PRESENT |
| `README.md` | PRESENT |
| `floodlight.sh` | PRESENT |

## Java source/target requirements

- `build.xml` (javadoc target): `source="1.7"`
- `pom.xml` (`maven-compiler-plugin`): `<source>1.7</source>`, `<target>1.7</target>`
- Consistent with the documented Java 7 build requirement.

## Actual OpenFlow listener configuration

- `src/main/resources/floodlightdefault.properties:28`:
  `net.floodlightcontroller.core.internal.FloodlightProvider.openFlowPort=6653`
- Same value in `neutron.properties` and `learningswitch.properties`.
- Hardcoded default in `Controller.java:139`:
  `private static TransportPort openFlowPort = TransportPort.of(6653);`
- **Actual configured port is 6653**, not 6633.

## Supported OpenFlow versions

- `src/main/resources/floodlightdefault.properties:39`:
  `net.floodlightcontroller.core.internal.OFSwitchManager.supportedOpenFlowVersions=1.0, 1.1, 1.2, 1.3, 1.4`
- Version-switch handling for `OF_10`–`OF_14` present in `StaticFlowEntries.java`,
  `StaticFlowEntryPusher.java`, `OFFlowModSerializer.java`, `StatsReplySerializer.java`.
- **Released configuration declares OpenFlow 1.0 through 1.4.**

## Bundled dependency summary

44 jars under `lib/`, including:
- OpenFlow protocol: `openflowj-2.0.0-SNAPSHOT.jar` (+ sources/javadoc)
- Networking: `netty-all-4.0.31.Final.jar`
- Serialization: `jackson-*-2.4.4.jar` (core/databind/annotations/cbor/csv/smile/xml/yaml)
- RPC/thrift: `libthrift-0.9.0.jar`, `packetstreamer-thrift.jar`
- REST: `org.restlet.jar` (+ ext.jackson/jsslutils/simple/slf4j)
- Scripting: `jython-2.5.2.jar`
- Logging: `slf4j-api-1.6.4.jar`, `logback-classic-1.0.0.jar`, `logback-core-1.0.0.jar`, `log4j-1.2.9.jar`
- Test/build tooling: `junit-4.8.2.jar`, `cobertura-1.9.4.1.jar`, `findbugs-*`, `org.easymock-3.1.jar`

Full list preserved in `docs/static_audit.md`.

## Exact released `.fre` applications (6 total)

| File | Description (from source) |
|---|---|
| `arp_guard.fre` | Protect from ARP Poisoning/Spoofing attacks |
| `blacklist.fre` | Block a specific host by IP address |
| `flow_monitor.fre` | Mirror new flow from a host to a switch port for analysis |
| `host_quarantine.fre` | Statically quarantine all traffic from a malicious host |
| `http_blocker.fre` | Block HTTP traffic (TCP/port 80) from a specific host |
| `reflector_net.fre` | Redirect a scanning host to a honeypot on `TCP_CONNECTION_FAIL` |

(`fresco_apps/enable/readme.txt` is documentation, not an application.)

## Exact FRESCO detection, blocking, quarantine, and redirection modules

| Capability | Module class | Used by |
|---|---|---|
| Scan detection | `FM_find_scan.java` | `reflector_net.fre` |
| ARP spoofing detection | `FM_find_arpSpoofing.java` | `arp_guard.fre` |
| Drop | `FM_drop_flow.java` | `arp_guard.fre`, `blacklist.fre`, `http_blocker.fre` |
| Block | `FM_block_ip.java`, `securityaction/BlockAction.java` | (block primitive; blocking apps use `FM_drop_flow`) |
| Quarantine | `FM_quarantine_ip.java`, `securityaction/QuarantineAction.java` | `host_quarantine.fre` |
| Redirect | `FM_redirect_ip.java`, `securityaction/RedirectAction.java` | `reflector_net.fre` |

Supporting/related classes present but not app-bound: `FM_tcp_failure.java`
(tracks TCP connection failure, feeds `TCP_CONNECTION_FAIL` event used by scan
detection — not a flood detector), `FM_count_ip.java` (generic IP counter
primitive), `securityaction/MirrorAction.java`.

## License conclusion

- `LICENSE.txt`: Apache License 2.0, full text present.
- `NOTICE.txt`: standard warranty disclaimer only, no additional restriction.
- **Conclusion: Apache-2.0 permits continued research reproduction and use,
  subject to the License's standard notice-preservation requirements.**

## Documentation-versus-source discrepancies

1. **No TCP flood detection/blocking module exists under any name.** Exact
   searches for `tcp.flood`, `tcpflood`, `synflood`, `syn.flood` (case-insensitive,
   across `.java`/`.fre`/`.properties`, whole repository) returned no matches.
   `FM_tcp_failure` is a connection-failure tracker, not a flood detector, and
   no shipped `.fre` app implements flood detection. **A TCP flood blocker must
   not be claimed as present in this release** unless a separate exact search
   later finds one.
2. **No BotMiner or C2-beacon capability exists.** Exact case-insensitive
   searches for `botminer`, `c2 beacon`, `command and control`, `botnet` across
   `src` and `fresco_apps` returned no matches. **Must not be claimed.**
3. Default OpenFlow port is `6653`, not the commonly assumed `6633`. Both are
   within the range anticipated by the controlling plan, but this must be used
   as the actual value in the G2/G3 controller and Mininet configuration.
