#!/usr/bin/env python3
"""What this computer has. The one place that finds out; the shell, the apps and the
root helpers ask here, and never look at the model or the processor themselves.

    name        what it is called: "Raspberry Pi 5 Model B Rev 1.0"
    kind        "pi", or "other" (a container of the tests)
    pi          which Raspberry Pi: "5", "500", "400", "CM4", "Zero 2 W"…; "" when it is none
    generation  the generation of its processor: 5 for a Pi 5, 500 and CM5; 0 when it is no Pi
    pi5         generation 5: fan connector, PCIe, a limit on the current for USB
    gpio        the GPIO pins of a Raspberry Pi
    bootloader  the bootloader in a chip of its own (EEPROM), with a boot order: Pi 4 and newer
    nvmeBoot    it can start from an NVMe SSD through that bootloader
    composite   analogue video (a connector or pads); not on a Pi 400, 500 and CM5
    backlight   a screen whose brightness can be set
    touchpad    a touchpad, built in or plugged in
    touchscreen a screen you can touch
    fan         a fan that tells how fast it turns
    sensor      the file with the temperature of the processor, in thousandths of a degree;
                "" when there is none

In Python: computer()["gpio"]. The shell and the scripts use it as a command:

    hardware.py             everything, as JSON
    hardware.py has gpio    exit code 0 when it has this, else 1

For tests, LYCHEE_COMPUTER=pi5, pi5-display (a touch display and a touchpad), pi4, pi3 or other
pretends to be that computer.
Root does not listen to it: a helper looks at the real computer. Only Python's own
modules are used, since it also runs as root.
"""
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path("/")

NOTHING = {"name": "Computer", "kind": "other", "pi": "", "generation": 0, "pi5": False, "gpio": False, "bootloader": False,
           "nvmeBoot": False, "composite": False, "backlight": False, "touchpad": False, "touchscreen": False, "fan": False,
           "sensor": ""}

# Numbers of the kernel (linux/input-event-codes.h)
PROP_DIRECT, ABS_X, ABS_Y, BTN_TOOL_PEN, BTN_TOOL_FINGER, BTN_TOUCH = 1, 0, 1, 0x140, 0x145, 0x14a


def _text(path):
    try:
        return path.read_text(errors="replace").strip("\0\n ")
    except OSError:
        return ""


def _files(folder, pattern):
    try:
        return sorted(folder.glob(pattern))
    except OSError:
        return []


# ---- a Raspberry Pi ---------------------------------------------------------------

def pi_facts(model):
    """What follows from the name of a Raspberry Pi; {} for another computer."""
    m = re.match(r"Raspberry Pi (Compute Module )?(Zero 2 W|Zero W|Zero|\d+S?\+?)", model)
    if not m:
        return {}
    which = ("CM" if m.group(1) else "") + m.group(2)
    if which.startswith("Zero"):
        generation = 3 if which == "Zero 2 W" else 1
    else:
        generation = int(m.group(2)[0])      # 500 → 5, 4S → 4
    return {"name": model, "kind": "pi", "pi": which, "generation": generation, "pi5": generation == 5,
            "gpio": True, "bootloader": generation >= 4, "nvmeBoot": generation == 5 or which == "CM4",
            "composite": not which.startswith(("400", "500", "CM5"))}


# ---- the parts --------------------------------------------------------------------

def _bits(path):
    """A set of bits of an input device, as one number. The kernel writes it in words
    of 64 (or 32) bits, the highest first, without the zeros in front."""
    size = 64 if os.uname().machine.endswith("64") else 32
    number = 0
    try:
        for word in _text(path).split():
            number = number << size | int(word, 16)
    except ValueError:
        return 0
    return number


def _is_touchpad(device):
    keys, axes = _bits(device / "capabilities/key"), _bits(device / "capabilities/abs")
    return bool(keys >> BTN_TOOL_FINGER & 1 and not keys >> BTN_TOOL_PEN & 1 and axes >> ABS_X & 1
                and axes >> ABS_Y & 1 and not _bits(device / "properties") >> PROP_DIRECT & 1)


def _is_touchscreen(device):
    keys, axes = _bits(device / "capabilities/key"), _bits(device / "capabilities/abs")
    return bool(keys >> BTN_TOUCH & 1 and not keys >> BTN_TOOL_PEN & 1 and axes >> ABS_X & 1
                and axes >> ABS_Y & 1 and _bits(device / "properties") >> PROP_DIRECT & 1)


PI_SENSOR = "/sys/class/thermal/thermal_zone0/temp"


def _sensor(root):
    """The temperature of the processor, among the zones the kernel measures."""
    for zone in _files(root / "sys/class/thermal", "thermal_zone*"):
        if _text(zone / "type") == "cpu-thermal" and re.fullmatch(r"[1-9]\d*", _text(zone / "temp")):
            return "/" + str((zone / "temp").relative_to(root))
    return ""


def _parts(root):
    inputs = _files(root / "sys/class/input", "input*")
    return {
        "backlight": bool(_files(root / "sys/class/backlight", "*/max_brightness")),
        "touchpad": any(_is_touchpad(i) for i in inputs),
        "touchscreen": any(_is_touchscreen(i) for i in inputs),
        "fan": bool(_files(root / "sys/class/hwmon", "hwmon*/fan*_input")),
        "sensor": _sensor(root),
    }


def look(root=ROOT):
    """Looks at the real computer (or, in a test, at the files in another folder)."""
    found = {**NOTHING, **_parts(root)}
    pi = pi_facts(_text(root / "proc/device-tree/model"))
    if pi:
        return {**found, **pi}
    return found


# ---- a pretend computer, for tests ------------------------------------------------

PRETEND = {
    "pi5": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 5 Model B Rev 1.0"), "fan": True},
    "pi5-display": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 5 Model B Rev 1.0"), "fan": True, "backlight": True, "touchpad": True, "touchscreen": True},
    "pi4": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 4 Model B Rev 1.4")},
    "pi3": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 3 Model B Rev 1.2")},
    "other": {**NOTHING},
}


def computer():
    """What this computer has, or the pretend one of LYCHEE_COMPUTER."""
    wanted = os.environ.get("LYCHEE_COMPUTER", "")
    if wanted and os.geteuid() != 0:
        if wanted in PRETEND:
            return dict(PRETEND[wanted])
        print(f"LYCHEE_COMPUTER is one of {', '.join(PRETEND)}.", file=sys.stderr)
    return look()


def main(args):
    if not args:
        print(json.dumps(computer()))
        return 0
    if len(args) == 2 and args[0] == "has" and args[1] in NOTHING:
        return 0 if computer()[args[1]] else 1
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
