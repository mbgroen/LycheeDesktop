#!/usr/bin/env python3
"""Tests by which name other computers find the Pi (apps/common/netname.py), with a pretend network, on this Mac.

    tools/netname-test.py
"""
import json
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "apps" / "common"))
import netname  # noqa: E402

bad = 0
box = Path(tempfile.mkdtemp())
(box / "net" / "wlan0" / "device").mkdir(parents=True)
(box / "net" / "tun0").mkdir()
netname.RESOLV, netname.SYS_NET = box / "resolv.conf", box / "net"
netname.socket.gethostname = lambda: "pi5"
LINKS = json.dumps([{"ifname": "wlan0", "addr_info": [{"local": "192.168.1.20"}]},
                    {"ifname": "tun0", "addr_info": [{"local": "10.8.0.2"}]}])


def check(what, resolv, dns, wanted, links=LINKS):
    global bad
    netname.RESOLV.write_text(resolv)
    netname._run = lambda *a: links if a[0] == "ip" else dns.get(a[-1], "")
    got = netname.network_name()
    if got != wanted:
        bad = 1
    print("ok   " + what if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


HERE = "192.168.1.20    STREAM pi5.lan\n192.168.1.20    DGRAM\n"
check("the domain of the network", "search lan\nnameserver 192.168.1.1\n", {"pi5.lan": HERE}, "pi5.lan")
check("no domain", "nameserver 192.168.1.1\n", {}, "pi5.local")
check("a domain that does not know the Pi", "search lan\n", {}, "pi5.local")
check("the name is of another computer", "search lan\n", {"pi5.lan": "192.168.1.99 STREAM pi5.lan\n"}, "pi5.local")
check("the domain of a VPN", "search work.example\n", {"pi5.work.example": "10.8.0.2 STREAM\n"}, "pi5.local")
check("the second domain", "search work.example home.arpa.\n", {"pi5.home.arpa": HERE}, "pi5.home.arpa")
check("not connected", "search lan\n", {"pi5.lan": HERE}, "pi5.local", "")
check("a strange domain", "search -x;y\n", {}, "pi5.local")


def dhcp(what, out, wanted):
    global bad
    netname._run = lambda *a: out
    got = netname.dhcp_name()
    if got != wanted:
        bad = 1
    print("ok   " + what if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


ASKED = "DHCP4.OPTION[1]:requested_host_name = 1\n"
dhcp("the name the router gives", ASKED + "DHCP4.OPTION[2]:host_name = kitchen\n", "kitchen")
dhcp("without its domain", "DHCP4.OPTION[2]:host_name = kitchen.lan\n", "kitchen")
dhcp("the router gives no name", ASKED, "")
dhcp("a strange name", "DHCP4.OPTION[2]:host_name = -x;y\n", "")
sys.exit(bad)
