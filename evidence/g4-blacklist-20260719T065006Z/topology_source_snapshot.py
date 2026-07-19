#!/usr/bin/python3
"""Gate G4 blacklist.fre experiment topology and evidence collector.

Identical topology definition to Gate G3 (one OVS switch, OpenFlow10, secure
fail mode, remote controller at 127.0.0.1:6653, h1=10.0.0.1, h2=10.0.0.2,
deterministic MACs). Run once per experiment state (a/b/c); the controller's
loaded FRESCO application differs between states (managed externally, since
FRESCO only loads .fre files at controller startup), not the topology
definition itself.

For each state this script builds the topology, waits for the handshake,
runs directional ping tests (h1->h2 and h2->h1, not just pingAll, because
blacklist.fre matches on *source* IP and the block is directional), dumps
OVS/Floodlight state, and tears down cleanly.

Must be run as root (Mininet requirement) using /usr/bin/python3:
    sudo /usr/bin/python3 g4_blacklist_topology.py --state a --evidence-dir <dir>
"""
import argparse
import json
import subprocess
import sys
import time
import urllib.request

from mininet.cli import CLI
from mininet.log import setLogLevel
from mininet.net import Mininet
from mininet.node import OVSSwitch, RemoteController

CONTROLLER_IP = "127.0.0.1"
CONTROLLER_PORT = 6653
REST_PORT = 8080

STATE_LABELS = {
    "a": "baseline",
    "b": "blacklist",
    "c": "removed",
}


def run(cmd, out_path=None):
    proc = subprocess.run(cmd, capture_output=True, text=True)
    output = proc.stdout + proc.stderr
    print(f"$ {' '.join(cmd)}")
    print(output)
    if out_path:
        with open(out_path, "w") as f:
            f.write(f"$ {' '.join(cmd)}\n")
            f.write(output)
    return output


def rest_get(path, out_path=None):
    url = f"http://127.0.0.1:{REST_PORT}{path}"
    try:
        with urllib.request.urlopen(url, timeout=5) as resp:
            body = resp.read().decode()
    except Exception as e:  # noqa: BLE001 - record failure as evidence, don't hide it
        body = json.dumps({"ERROR": str(e)})
    print(f"GET {url} -> {body}")
    if out_path:
        with open(out_path, "w") as f:
            f.write(body)
    return body


def ping_directional(net, src_name, dst_name, out_lines, count=3):
    src = net.get(src_name)
    dst = net.get(dst_name)
    result = src.cmd(f"ping -c {count} -W 1 {dst.IP()}")
    header = f"=== {src_name} ({src.IP()}) -> {dst_name} ({dst.IP()}) ==="
    print(header)
    print(result)
    out_lines.append(header)
    out_lines.append(result)
    # crude loss parse for a quick summary line
    loss = "unknown"
    for line in result.splitlines():
        if "packet loss" in line:
            loss = line.strip()
    out_lines.append(f"LOSS_SUMMARY: {loss}")
    return result


def build_network() -> Mininet:
    net = Mininet(
        controller=None,
        switch=lambda name, **params: OVSSwitch(
            name, protocols="OpenFlow10", failMode="secure", **params
        ),
        autoSetMacs=False,
        build=False,
    )

    c0 = net.addController(
        "c0",
        controller=RemoteController,
        ip=CONTROLLER_IP,
        port=CONTROLLER_PORT,
    )
    s1 = net.addSwitch("s1")
    h1 = net.addHost("h1", ip="10.0.0.1/24", mac="00:00:00:00:00:01")
    h2 = net.addHost("h2", ip="10.0.0.2/24", mac="00:00:00:00:00:02")

    net.addLink(h1, s1)
    net.addLink(h2, s1)

    net.build()
    c0.start()
    s1.start([c0])
    return net


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--evidence-dir", required=True)
    parser.add_argument("--state", required=True, choices=["a", "b", "c"])
    parser.add_argument(
        "--cli", action="store_true",
        help="Enter the Mininet CLI after evidence collection (off by default).",
    )
    args = parser.parse_args()
    out = args.evidence_dir
    label = STATE_LABELS[args.state]

    setLogLevel("info")
    net = build_network()
    try:
        bridge = net.switches[0].name
        print(f"*** State {args.state} ({label}): bridge under test: {bridge}")

        print("*** Waiting for controller<->switch handshake")
        time.sleep(5)

        run(["ovs-vsctl", "show"], f"{out}/ovs_state.txt")
        with open(f"{out}/ovs_state.txt", "a") as f:
            f.write("\n$ ovs-vsctl get-controller " + bridge + "\n")
        ctrl_target = run(["ovs-vsctl", "get-controller", bridge])
        with open(f"{out}/ovs_state.txt", "a") as f:
            f.write(ctrl_target)
            f.write("\n$ ovs-vsctl list Controller\n")
            f.write(run(["ovs-vsctl", "list", "Controller"]))

        rest_get("/wm/core/controller/switches/json", f"{out}/floodlight_switches.json")

        traffic_lines = [f"STATE={args.state} ({label})", f"TIMESTAMP_UTC={time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}"]
        ping_directional(net, "h1", "h2", traffic_lines)
        ping_directional(net, "h2", "h1", traffic_lines)
        with open(f"{out}/traffic_state_{args.state}_{label}.txt", "w") as f:
            f.write("\n".join(traffic_lines))

        run(["ovs-ofctl", "-O", "OpenFlow10", "dump-flows", bridge],
            f"{out}/flows_state_{args.state}_{label}.txt")

        run(["ps", "-ef"], f"{out}/process_list_state_{args.state}.txt")

        if args.cli:
            CLI(net)
    finally:
        net.stop()

    return 0


if __name__ == "__main__":
    sys.exit(main())
