#!/usr/bin/env python3
"""Tests session/lychee-netmove (a PC's network from Debian's installer to NetworkManager)
in a pretend system. Runs on this Mac: python3 tools/netmove-test.py"""
import os
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

HELPER = Path(__file__).resolve().parent.parent / "session" / "lychee-netmove"
LO = """# This file describes the network interfaces available on your system
# and how to activate them. For more information, see interfaces(5).

source /etc/network/interfaces.d/*

# The loopback network interface
auto lo
iface lo inet loopback

# The primary network interface
"""
failed = 0


def check(what, good, more=""):
    global failed
    print(("ok    " if good else "FAIL  ") + what + ("" if good else f"\n{more}"))
    failed |= not good


def run(text):
    """(the new file, {name: connection}, the old file kept or None, what it said)"""
    with tempfile.TemporaryDirectory() as root:
        file = Path(root, "etc/network/interfaces")
        file.parent.mkdir(parents=True)
        file.write_text(text)
        file.chmod(0o600)
        env = dict(os.environ, LYCHEE_ROOT=root)
        done = subprocess.run([sys.executable, "-IB", str(HELPER)], env=env, capture_output=True, text=True)
        again = file.read_text()
        kept = Path(root, "etc/network/interfaces.before-lychee")
        folder = Path(root, "etc/NetworkManager/system-connections")
        made = {p.name: p.read_text() for p in folder.glob("*")} if folder.exists() else {}
        private = all(stat.S_IMODE(p.stat().st_mode) == 0o600 for p in [file, *folder.glob("*")] + ([kept] if kept.exists() else []))
        check("  (nothing others may read, no errors)", private and done.returncode == 0 and not done.stderr, done.stderr)
        # A second time changes nothing
        subprocess.run([sys.executable, "-IB", str(HELPER)], env=env, capture_output=True)
        check("  (a second time changes nothing)", file.read_text() == again)
        return again, made, kept.read_text() if kept.exists() else None, done.stdout


def moves(what, stanza, *lines, rest=LO):
    new, made, kept, said = run(LO + stanza)
    text = "".join(made.values())
    check(what, new == rest and kept == LO + stanza and all(line in text.splitlines() for line in lines), new + text + said)


def stays(what, stanza):
    new, made, kept, said = run(LO + stanza)
    check(what, new == LO + stanza and not made and kept is None and "stays" in said, new + said)


WIFI = "allow-hotplug wlp2s0\niface wlp2s0 inet dhcp\n"
moves("Wi-Fi with a password", WIFI + "\twpa-ssid My Net;1\n\twpa-psk pass\\word 1\n",
      "ssid=77;121;32;78;101;116;59;49;", "psk=pass\\\\word 1", "key-mgmt=wpa-psk", "id=My Net;1")
moves("Wi-Fi with quotes and a key", WIFI + f'\twpa-ssid "Thuis"\n\twpa-psk {"a1" * 32}\n', "ssid=84;104;117;105;115;", "psk=" + "a1" * 32)
moves("Wi-Fi without a password", WIFI + "\t# wireless-* options are implemented by the wireless-tools package\n\twireless-mode managed\n\twireless-essid Open\n",
      "ssid=79;112;101;110;", rest=LO + "\t# wireless-* options are implemented by the wireless-tools package\n")
moves("a hidden network", WIFI + "\twpa-ssid Geheim\n\twpa-scan-ssid 1\n\twpa-psk 12345678\n", "hidden=true")
moves("a cable", "allow-hotplug eno1\niface eno1 inet dhcp\n# This is an autoconfigured IPv6 interface\niface eno1 inet6 auto\n",
      rest=LO + "# This is an autoconfigured IPv6 interface\n")
moves("a card next to another one", "auto eno1 br0\niface eno1 inet dhcp\niface br0 inet static\n\taddress 10.0.0.1/24\n",
      rest=LO + "auto br0\niface br0 inet static\n\taddress 10.0.0.1/24\n")
stays("a fixed address", "allow-hotplug eno1\niface eno1 inet static\n\taddress 192.168.1.5/24\n\tgateway 192.168.1.1\n")
stays("Wi-Fi with a fixed address", "iface wlp2s0 inet static\n\taddress 10.0.0.2/24\n\twpa-ssid A\n\twpa-psk 12345678\n")
stays("a bridge on the cable", "iface eno1 inet dhcp\niface br0 inet static\n\taddress 10.0.0.1/24\n\tbridge_ports eno1\n")
stays("a file of wpa_supplicant", WIFI + "\twpa-conf /etc/wpa.conf\n")
stays("an old WEP key", WIFI + "\twireless-essid Old\n\twireless-key1 1234567890\n")
stays("Wi-Fi without a name", WIFI)
stays("a command of its own", "iface eno1 inet dhcp\n\tup /usr/local/bin/x\n")
new, made, kept, said = run(LO)
check("nothing to move: silence", new == LO and not made and not said and kept is None, said)
sys.exit(failed)
