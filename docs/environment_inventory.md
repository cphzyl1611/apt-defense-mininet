# Environment Inventory

- Collected at: 2026-07-18T05:47:57-04:00
- Hostname: UBU-MONITOR01

## Operating System
```text
PRETTY_NAME="Ubuntu 22.04.5 LTS"
NAME="Ubuntu"
VERSION_ID="22.04"
VERSION="22.04.5 LTS (Jammy Jellyfish)"
VERSION_CODENAME=jammy
ID=ubuntu
ID_LIKE=debian
HOME_URL="https://www.ubuntu.com/"
SUPPORT_URL="https://help.ubuntu.com/"
BUG_REPORT_URL="https://bugs.launchpad.net/ubuntu/"
PRIVACY_POLICY_URL="https://www.ubuntu.com/legal/terms-and-policies/privacy-policy"
UBUNTU_CODENAME=jammy
```

## CPU and Memory
```text
Architecture:                            x86_64
CPU op-mode(s):                          32-bit, 64-bit
Address sizes:                           45 bits physical, 48 bits virtual
Byte Order:                              Little Endian
CPU(s):                                  4
On-line CPU(s) list:                     0-3
Vendor ID:                               GenuineIntel
Model name:                              Intel(R) Core(TM) Ultra 5 230F
CPU family:                              6
Model:                                   198
Thread(s) per core:                      1
Core(s) per socket:                      2
Socket(s):                               2
Stepping:                                2
BogoMIPS:                                6758.40
Flags:                                   fpu vme de pse tsc msr pae mce cx8 apic sep mtrr pge mca cmov pat pse36 clflush mmx fxsr sse sse2 ss ht syscall nx pdpe1gb rdtscp lm constant_tsc arch_perfmon rep_good nopl xtopology tsc_reliable nonstop_tsc cpuid tsc_known_freq pni pclmulqdq ssse3 fma cx16 pcid sse4_1 sse4_2 x2apic movbe popcnt aes xsave avx f16c rdrand hypervisor lahf_lm abm 3dnowprefetch pti ssbd ibrs ibpb stibp fsgsbase tsc_adjust bmi1 avx2 smep bmi2 erms invpcid rdseed adx smap clflushopt clwb sha_ni xsaveopt xsavec xgetbv1 xsaves avx_vnni arat umip gfni vaes vpclmulqdq rdpid movdiri movdir64b fsrm md_clear serialize flush_l1d arch_capabilities
Hypervisor vendor:                       VMware
Virtualization type:                     full
L1d cache:                               192 KiB (4 instances)
L1i cache:                               256 KiB (4 instances)
L2 cache:                                12 MiB (4 instances)
L3 cache:                                48 MiB (2 instances)
NUMA node(s):                            1
NUMA node0 CPU(s):                       0-3
Vulnerability Gather data sampling:      Not affected
Vulnerability Indirect target selection: Mitigation; Aligned branch/return thunks
Vulnerability Itlb multihit:             Not affected
Vulnerability L1tf:                      Mitigation; PTE Inversion
Vulnerability Mds:                       Mitigation; Clear CPU buffers; SMT Host state unknown
Vulnerability Meltdown:                  Mitigation; PTI
Vulnerability Mmio stale data:           Unknown: No mitigations
Vulnerability Reg file data sampling:    Not affected
Vulnerability Retbleed:                  Mitigation; IBRS
Vulnerability Spec rstack overflow:      Not affected
Vulnerability Spec store bypass:         Mitigation; Speculative Store Bypass disabled via prctl
Vulnerability Spectre v1:                Mitigation; usercopy/swapgs barriers and __user pointer sanitization
Vulnerability Spectre v2:                Mitigation; IBRS; IBPB conditional; STIBP disabled; RSB filling; PBRSB-eIBRS Not affected; BHI SW loop, KVM SW loop
Vulnerability Srbds:                     Not affected
Vulnerability Tsa:                       Not affected
Vulnerability Tsx async abort:           Not affected
Vulnerability Vmscape:                   Not affected
               total        used        free      shared  buff/cache   available
Mem:           7.7Gi       3.3Gi       1.4Gi        48Mi       3.1Gi       4.1Gi
Swap:          3.1Gi       1.0Mi       3.1Gi
```

## Network Interfaces
```text
lo               UNKNOWN        127.0.0.1/8 ::1/128 
ens33            UP             192.168.93.128/24 fe80::e8dc:18d0:c68f:330a/64 
```

### Git
```text
git version 2.34.1
```

### Java Runtime
```text
MISSING: java
```

### Java Compiler
```text
MISSING: javac
```

### Ant
```text
MISSING: ant
```

### Maven
```text
MISSING: mvn
```

### Python
```text
Python 3.13.13
```

### Mininet
```text
MISSING: mn
```

### Open vSwitch
```text
MISSING: ovs-vsctl
```

### Docker
```text
MISSING: docker
```

## Relevant APT Package Candidates
```text
openjdk-8-jdk:
  Installed: (none)
  Candidate: 8u492-ga~us2-0ubuntu1~22.04.1
  Version table:
     8u492-ga~us2-0ubuntu1~22.04.1 500
        500 http://us.archive.ubuntu.com/ubuntu jammy-updates/universe amd64 Packages
        500 http://security.ubuntu.com/ubuntu jammy-security/universe amd64 Packages
     8u312-b07-0ubuntu1 500
        500 http://us.archive.ubuntu.com/ubuntu jammy/universe amd64 Packages
ant:
  Installed: (none)
  Candidate: 1.10.12-1
  Version table:
     1.10.12-1 500
        500 http://us.archive.ubuntu.com/ubuntu jammy/universe amd64 Packages
        500 http://us.archive.ubuntu.com/ubuntu jammy/universe i386 Packages
maven:
  Installed: (none)
  Candidate: 3.6.3-5
  Version table:
     3.6.3-5 500
        500 http://us.archive.ubuntu.com/ubuntu jammy/universe amd64 Packages
        500 http://us.archive.ubuntu.com/ubuntu jammy/universe i386 Packages
mininet:
  Installed: (none)
  Candidate: 2.3.0-1ubuntu1
  Version table:
     2.3.0-1ubuntu1 500
        500 http://us.archive.ubuntu.com/ubuntu jammy/universe amd64 Packages
openvswitch-switch:
  Installed: (none)
  Candidate: 2.17.9-0ubuntu0.22.04.2
  Version table:
     2.17.9-0ubuntu0.22.04.2 500
        500 http://us.archive.ubuntu.com/ubuntu jammy-updates/main amd64 Packages
     2.17.9-0ubuntu0.22.04.1 500
        500 http://security.ubuntu.com/ubuntu jammy-security/main amd64 Packages
     2.17.0-0ubuntu1 500
        500 http://us.archive.ubuntu.com/ubuntu jammy/main amd64 Packages
tcpdump:
  Installed: 4.99.1-3ubuntu0.2
  Candidate: 4.99.1-3ubuntu0.2
  Version table:
 *** 4.99.1-3ubuntu0.2 500
        500 http://us.archive.ubuntu.com/ubuntu jammy-updates/main amd64 Packages
        100 /var/lib/dpkg/status
     4.99.1-3build2 500
        500 http://us.archive.ubuntu.com/ubuntu jammy/main amd64 Packages
```
