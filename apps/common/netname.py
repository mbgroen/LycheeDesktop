#!/usr/bin/env python3
"""The name other computers find this Pi by: pi5.lan when the network has a domain of its own and
its DNS server really knows this Pi by that name, otherwise pi5.local (mDNS). Avahi answers that one, and
it is asked which name it answers to: after a new name that is the old one until the Pi restarts, and
pi5-2.local when another device already has the name.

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


def avahi_name():
    """The name Avahi answers to now (pi5.local); "" when it does not run. Asking never starts it."""
    said = re.fullmatch(r's "([A-Za-z0-9][A-Za-z0-9-]{0,62}\.local)"', _run(
        "busctl", "--system", "--auto-start=no", "--timeout=2", "call", "org.freedesktop.Avahi", "/",
        "org.freedesktop.Avahi.Server", "GetHostNameFqdn").strip())
    return said.group(1) if said else ""


def dns_name(host):
    """host with a domain of the network (pi5.lan), when the DNS server there knows this Pi by it; else ""."""
    try:
        names = [f"{host}.{d}" for d in domains(RESOLV.read_text())]
    except (OSError, UnicodeDecodeError):
        names = []
    own = addresses() if names else set()
    for name in names[:3] if own else []:
        if own & {line.split()[0] for line in _run("getent", "ahostsv4", name).splitlines() if line.strip()}:
            return name
    return ""


def network_name():
    host = socket.gethostname().split(".")[0]
    return dns_name(host) or avahi_name() or host + ".local"


def dhcp_name():
    """The name the router has for this Pi (it can keep one for it), without its domain; "" when it gives none."""
    for line in _run("nmcli", "-t", "-f", "DHCP4.OPTION", "device", "show").splitlines():
        found = re.search(r":host_name = (\S+)$", line)
        name = found.group(1).split(".")[0] if found else ""
        if re.fullmatch(r"[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?", name) and name.lower() != "localhost":
            return name
    return ""


if __name__ == "__main__":
    print(network_name())
