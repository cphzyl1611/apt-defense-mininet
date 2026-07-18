Gate: G1
Status: GO

Host environment:
- Ubuntu version: 22.04.5 LTS (Jammy Jellyfish), from `/etc/os-release`.

Upstream repository and commit:
- `https://github.com/successlab/fresco-floodlight.git`, branch `master`,
  commit `fedbe41838ff7e7f81766b8295c1fd252fce637a`.

Adaptation worktree commit:
- `controller/fresco-adapted`, branch `reproduction-adaptation`,
  commit `fedbe41838ff7e7f81766b8295c1fd252fce637a` — identical to the
  upstream commit (no adaptation commits exist; worktree tracked files are
  unmodified).

Java runtime and compiler:
- `java`: `openjdk version "1.8.0_492"`, OpenJDK 64-Bit Server VM 25.492-b09
  (`/usr/lib/jvm/java-8-openjdk-amd64/bin/java`)
- `javac`: `javac 1.8.0_492`
  (`/usr/lib/jvm/java-8-openjdk-amd64/bin/javac`)
- Selected explicitly via `JAVA_HOME`; the operating system's global Java
  default was not changed (`update-alternatives` not used).

Ant and Maven versions:
- Ant: `Apache Ant(TM) version 1.10.12` (`/usr/bin/ant`) — this is the build
  tool actually used.
- Maven: `Apache Maven 3.6.3` (`/usr/bin/mvn`) — present on the host but not
  invoked by the build; `build.xml`/Ant is the released project's build path
  that was exercised.

Exact build command:
- Script: `scripts/g1_first_build.sh`
- Effective command, run from `controller/fresco-adapted`:
  ```
  JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
  PATH=/usr/lib/jvm/java-8-openjdk-amd64/bin:/usr/bin:/bin
  timeout 20m /usr/bin/ant
  ```
- No `build.xml` targets or properties were overridden; the default Ant
  target was used unmodified.

Build run ID:
- `g1-build-20260718T105451Z`
- Started: 2026-07-18T10:54:51Z — Finished: 2026-07-18T10:55:01Z

Build exit code:
- `0` (confirmed in `evidence/g1-build-20260718T105451Z/build.exit`)

Compiled source counts (from `build.log`):
- Main sources: 584 files compiled to `target/bin`
- Test sources: 90 files compiled to `target/bin-test`
- 54 resource files copied to `target/bin`

Generated JAR path:
- `/home/cph/apt-defense-mininet/controller/fresco-adapted/target/floodlight.jar`
- (a companion `target/floodlight-test.jar` was also produced by the same
  default Ant target)

JAR size:
- 50,944,625 bytes (independently re-verified with `stat -c '%s'` against the
  live file, not just the recorded evidence)

JAR SHA-256:
- `de87b0fe646f18544e92de132e72334bb53071f72f07765b1f8480ac59c47550`
- (independently recomputed with `sha256sum` against the live file; matches
  the value recorded in `evidence/g1-build-20260718T105451Z/result.txt`)

Compiler warnings:
- 2 total, both non-fatal `javac` warnings:
  1. `[options] bootstrap class path not set in conjunction with -source 1.7`
     (main compile)
  2. `[options] bootstrap class path not set in conjunction with -source 1.7`
     (test compile)
- Informational `Note:` lines about deprecated/unchecked API usage were also
  emitted (not counted as warnings by Ant, no build impact).
- Zero occurrences of `error`, `exception`, or `FAILED` in the build log.

Tracked-source-change status:
- **None.** `git -C controller/fresco-adapted diff --stat` is empty and
  `git status` shows only the untracked `target/` build-output directory.
  `evidence/g1-build-20260718T105451Z/result.txt` records
  `TRACKED_SOURCE_CHANGES=no`, confirmed independently above.

Fidelity conclusion:

Original released source built successfully under Java 8 without source-code adaptation.

Note: G1 proves only source-build reproducibility. This is not a claim of
full system reproduction — the controller has not yet been started, no
OpenFlow handshake has occurred, and no FRESCO application has been loaded
or exercised. `docs/fidelity_ledger.md` remains unchanged (empty) because no
source-code adaptation occurred; recording a ledger entry for a build that
required no patch would misrepresent the ledger's purpose.

Evidence paths:
- `evidence/g1-build-20260718T105451Z/toolchain.txt`
- `evidence/g1-build-20260718T105451Z/build.log`
- `evidence/g1-build-20260718T105451Z/build.exit`
- `evidence/g1-build-20260718T105451Z/result.txt`
- `evidence/g1-build-20260718T105451Z/git_status_before.txt`
- `evidence/g1-build-20260718T105451Z/git_status_after.txt`
- `evidence/g1-build-20260718T105451Z/tracked_diff_before.txt`
- `evidence/g1-build-20260718T105451Z/tracked_diff_after.txt`
- `evidence/g1-build-20260718T105451Z/target_files.txt`
- `.last_g1_run` (points to the run ID above)

Recommended next action:
Proceed to Gate G2 (controller startup and health check) as authorized.
