"""USB drives that were ejected but may still be in their port, so Drives can connect them again.

Ejecting switches a drive off, and then nothing in the system knows it any more. So udisks.py
writes down here at which port it was, in the folder of this login: after logging out or a restart
the list is empty, and after a restart the drive is there by itself. Whether somebody has taken the
drive out meanwhile cannot be seen: that shows when it is connected again.
"""
import json
import os
import re
import subprocess
from pathlib import Path

DEVICES = Path("/sys/bus/usb/devices")
HELPER = "/usr/libexec/lychee/lychee-usb"


def _file():
    folder = os.environ.get("XDG_RUNTIME_DIR")
    return Path(folder) / "lychee-ejected.json" if folder else None


def port_of(device):
    """The USB port of a disk (/dev/sdb → "usb3-port1"), or "" when it is not at one."""
    path = os.path.realpath("/sys/class/block/" + os.path.basename(os.path.realpath(device)))
    names = [n for n in path.split("/") if re.fullmatch(r"\d+-\d+(\.\d+)*", n)]
    if not names:
        return ""
    port = DEVICES / names[-1] / "port"
    return port.resolve().name if port.exists() else ""


def _empty(port):
    """Is nothing connected to the port, as far as the kernel knows?"""
    for place in DEVICES.glob(f"*/{port}"):
        try:
            return (place / "state").read_text().strip() == "not attached"
        except OSError:
            break
    return False                             # its hub is gone too


def _read():
    try:
        told = json.loads(_file().read_text())
        return [e for e in told if isinstance(e, dict) and e.get("port")]
    except (OSError, ValueError, AttributeError, TypeError):
        return []


def _write(entries):
    file = _file()
    if file is None:
        return
    try:
        new = file.with_suffix(f".{os.getpid()}")
        new.write_text(json.dumps(entries))
        new.replace(file)
    except OSError:
        pass                                 # then it cannot be connected again from Drives


def remember(drive, port):
    """drive: as udisks.py lists it, right before it was ejected."""
    names = ", ".join(v["label"] for v in drive["volumes"] if v["label"])
    _write([e for e in _read() if e["port"] != port] + [{
        "port": port, "drive": drive["drive"], "device": drive["device"],
        "name": names, "model": drive["model"], "size": drive["size"]}])


def forget(port):
    _write([e for e in _read() if e["port"] != port])


def ejected(drives):
    """The ejected drives that did not come back. drives: what is connected, from udisks.py."""
    here = {d.get("drive") for d in drives}
    return [e for e in _read() if e.get("drive") not in here and _empty(e["port"])]


def empty_ports():
    """Every USB port with nothing at it, for looking for something that is not seen. Not where an
    ejected drive may be: that has to stay off until it is asked for, or somebody is pulling it out."""
    asleep = {e["port"] for e in _read()}
    found = []
    for port in DEVICES.glob("*/*-port*"):
        names = {port.name}
        if (port / "peer").exists():
            names.add((port / "peer").resolve().name)
        if not names & asleep and all(map(_empty, names)):
            found.append(port.name)
    return sorted(found)


def turn_off_and_on(*ports):
    """With the root helper. Returns "", "gone" (nothing came back) or "denied"."""
    try:
        done = subprocess.run(["sudo", "-n", HELPER, "again", *ports], capture_output=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return "gone"
    return {0: "", 3: "gone"}.get(done.returncode, "denied")
