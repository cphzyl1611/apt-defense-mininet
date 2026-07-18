# Gate G3 Preflight Check

- Collected at: 2026-07-18T12:25:00Z (UTC)
- Collected without sudo, no packages installed, no system state changed.

## Mininet

- `mn`: **not installed** (`command -v mn` found nothing).
- `dpkg -s mininet`: package not installed, no information available.

## Open vSwitch

- `ovs-vsctl`: **not installed**.
- `ovs-ofctl`: **not installed**.
- `dpkg -s openvswitch-switch`: package not installed, no information available.
- `systemctl status openvswitch-switch`: unit could not be found (service does
  not exist because the package is not installed).

## Python paths and versions

- `which python3` → `/home/cph/miniconda3/bin/python3` (Conda), `Python 3.13.13`.
- `/usr/bin/python3 --version` → `Python 3.10.12` (Ubuntu system Python — this
  is what the `mininet` apt package installs against).
- **Per the controlling instructions, `/usr/bin/python3` will be used
  explicitly for the G3 topology script and its launcher, not the Conda
  `python3` found on `PATH`.**

## Proxy environment

Active in the current shell:
- `http_proxy=http://192.168.93.1:39683`
- `https_proxy=http://192.168.93.1:39683`
- `HTTP_PROXY=http://192.168.93.1:39683`
- `HTTPS_PROXY=http://192.168.93.1:39683`
- `ALL_PROXY=socks5://192.168.93.1:39683`
- `no_proxy`/`NO_PROXY` includes `127.0.0.1`, `localhost`, `10.0.0.0/8` (covers
  the planned `10.0.0.0/24` Mininet host subnet) and `192.168.93.0/24`.

As with G2, these will be unset only within the scope of the controller/
topology orchestration scripts, not globally. `no_proxy` already covers
`127.0.0.1` and `10.0.0.0/8`, so `curl --noproxy '*'` will still be used
explicitly for REST calls per the G3 instructions, as a belt-and-suspenders
measure.

## Conclusion

Both `mininet` and `openvswitch-switch` packages are missing. Per Phase 3 of
the G3 plan, package installation requires explicit approval before any
`sudo` command is run. Stopping here to request that approval.
