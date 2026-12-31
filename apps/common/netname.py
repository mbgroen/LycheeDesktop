#!/usr/bin/env python3
"""The name other computers find this Pi by: pi5.lan when the network has a domain of its own and
its DNS server really knows this Pi by that name, otherwise pi5.local (mDNS, which Avahi answers).

    netname.py      prints the name (the shell uses this)
"""
import json
import re
import socket
import subprocess
from pathlib import Path

RESOLV = Path("/etc/resolv.conf")       # NetworkManager writes the domain that DHCP gives here
SYS_NET = Path("/sys/class/net")


def _run(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=2).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def domains(text):
    """The domains in a resolv.conf; the last `search` or `domain` line counts."""
    found = []
    for line in text.splitlines():
        words = line.split()
        if words and words[0] in ("search", "domain"):
            found = [w.strip(".").lower() for w in words[1:]]
    return [d for d in found if d != "local" and re.fullmatch(r"[a-z0-9_-]+(\.[a-z0-9_-]+)*", d)]


def addresses():
    """The IPv4 addresses on a real cable or Wi-Fi: not of a VPN or a container, where others cannot come."""
    try:
        links = json.loads(_run("ip", "-j", "-4", "addr", "show", "scope", "global") or "[]")
    except ValueError:
        return set()
    return {a["local"] for link in links if (SYS_NET / link.get("ifname", "?") / "device").exists()
            for a in link.get("addr_info", []) if a.get("local")}


def network_name():
    host = socket.gethostname().split(".")[0]
    try:
        names = [f"{host}.{d}" for d in domains(RESOLV.read_text())]
    except (OSError, UnicodeDecodeError):
        names = []
    own = addresses() if names else set()
    for name in names[:3] if own else []:
        if own & {line.split()[0] for line in _run("getent", "ahostsv4", name).splitlines() if line.strip()}:
            return name
    return host + ".local"


if __name__ == "__main__":
    print(network_name())
