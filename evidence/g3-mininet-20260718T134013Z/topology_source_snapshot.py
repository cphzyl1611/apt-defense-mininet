#!/usr/bin/python3
"""Gate G3 minimal topology and evidence collector.

One OVS switch (OpenFlow10, secure fail mode), one remote controller
(127.0.0.1:6653), two hosts with deterministic MACs. No NAT, no external
interface attachment, no automatic Mininet controller.

Runs the full Gate G3 handshake/evidence sequence in a single process so
timing around the live bridge (which disappears on net.stop()) stays
deterministic: build topology -> wait for handshake -> dump OVS/Floodlight
state before ping -> pingAll -> dump OVS/Floodlight state after ping ->
stop cleanly.

Must be run as root (Mininet requirement) using /usr/bin/python3, e.g.:
    sudo /usr/bin/python3 g3_minimal_topology.py --evidence-dir <dir>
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


def run(cmd, out_path=None):
    """Run a command, print it, optionally save combined output to out_path."""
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
    parser.add_argument(
        "--cli", action="store_true",
        help="Enter the Mininet CLI after evidence collection (off by default).",
    )
    args = parser.parse_args()
    out = args.evidence_dir

    setLogLevel("info")
    net = build_network()
    try:
        bridge = net.switches[0].name
        print(f"*** Bridge under test: {bridge}")

        print("*** Waiting for controller<->switch handshake")
        time.sleep(5)

        run(["ovs-vsctl", "show"], f"{out}/ovs-vsctl-show.txt")
        run(["ovs-vsctl", "get-controller", bridge], f"{out}/ovs-controller-target.txt")
        run(["ovs-vsctl", "get", "Bridge", bridge, "protocols"], f"{out}/ovs-protocols.txt")
        ctrl_list = run(["ovs-vsctl", "list", "Controller"])
        with open(f"{out}/ovs-controller-status.txt", "w") as f:
            f.write(ctrl_list)

        run(["ovs-ofctl", "-O", "OpenFlow10", "show", bridge], f"{out}/ovs-ofctl-show.txt")
        run(["ovs-ofctl", "-O", "OpenFlow10", "dump-flows", bridge], f"{out}/ovs-flows-before.txt")

        rest_get("/wm/core/controller/switches/json", f"{out}/floodlight-switches-after.json")

        print("*** Baseline pingAll")
        loss = net.pingAll()
        with open(f"{out}/pingall.txt", "w") as f:
            f.write(f"PING_LOSS_PERCENT={loss}\n")
        print(f"PING_LOSS_PERCENT={loss}")

        run(["ovs-ofctl", "-O", "OpenFlow10", "dump-flows", bridge], f"{out}/ovs-flows-after.txt")

        run(["ps", "-ef"], f"{out}/process-list.txt")
        run(["ss", "-ltnp"], f"{out}/listening-ports.txt")

        if args.cli:
            CLI(net)
    finally:
        net.stop()

    return 0


if __name__ == "__main__":
    sys.exit(main())
