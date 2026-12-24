#!/usr/bin/env python3
"""What this computer has. The one place that finds out; the shell, the apps and the
root helpers ask here, and never look at the model or the processor themselves.

    name        what it is called: "Raspberry Pi 5 Model B Rev 1.0", "LENOVO ThinkPad T480"
    kind        "pi", "laptop" or "pc"
    pi          which Raspberry Pi: "5", "500", "400", "CM4", "Zero 2 W"…; "" when it is none
    generation  the generation of its processor: 5 for a Pi 5, 500 and CM5; 0 when it is no Pi
    pi5         generation 5: fan connector, PCIe, a limit on the current for USB
    gpio        the GPIO pins of a Raspberry Pi
    bootloader  the bootloader in a chip of its own (EEPROM), with a boot order: Pi 4 and newer
    nvmeBoot    it can start from an NVMe SSD through that bootloader
    battery     a battery of its own (not the one in a wireless mouse)
    lid         a lid that opens and closes
    backlight   a screen whose brightness can be set
    touchpad    a touchpad, built in or plugged in
    fan         a fan that tells how fast it turns
    sleep       it can sleep: the kernel knows how, and nobody turned it off in systemd
    sensor      the file with the temperature of the processor, in thousandths of a degree;
                "" when there is none (a virtual machine)
    stick       it runs from the USB stick or DVD of the installer, which forgets everything
                and where nobody knows the password

In Python: computer()["gpio"]. The shell and the scripts use it as a command:

    hardware.py             everything, as JSON
    hardware.py has gpio    exit code 0 when it has this, else 1

For tests, LYCHEE_COMPUTER=pi5, pi4, pi3, laptop or pc pretends to be that computer.
Root does not listen to it: a helper looks at the real computer. Only Python's own
modules are used, since it also runs as root.
"""
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path("/")

NOTHING = {"name": "PC", "kind": "pc", "pi": "", "generation": 0, "pi5": False, "gpio": False, "bootloader": False,
           "nvmeBoot": False, "battery": False, "lid": False, "backlight": False, "touchpad": False, "fan": False,
           "sleep": False, "sensor": "", "stick": False}
LAPTOPS = {"8", "9", "10", "14", "30", "31", "32"}      # chassis_type: portable, laptop, notebook, tablet, 2-in-1…
FILLERS = re.compile(r"^(|to be filled by o\.?e\.?m\.?|system (product name|manufacturer|version)|default string"
                     r"|not (specified|applicable)|none|unknown|o\.?e\.?m\.?|invalid|0+)$", re.I)

# Numbers of the kernel (linux/input-event-codes.h)
SW_LID, PROP_DIRECT, ABS_X, ABS_Y, BTN_TOOL_PEN, BTN_TOOL_FINGER = 0, 1, 0, 1, 0x140, 0x145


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
            "gpio": True, "bootloader": generation >= 4, "nvmeBoot": generation == 5 or which == "CM4"}


# ---- another computer -------------------------------------------------------------

def _pc_name(root):
    dmi = root / "sys/class/dmi/id"
    maker, product, version = (_text(dmi / f) for f in ("sys_vendor", "product_name", "product_version"))
    for sign, program in (("QEMU", "QEMU"), ("VMware", "VMware"), ("VirtualBox", "VirtualBox"), ("Virtual Machine", "Hyper-V")):
        if sign in (maker, product) or product.startswith(sign):
            return f"Virtual computer ({program})"
    if maker.upper() == "LENOVO" and not FILLERS.match(version):
        product = version                    # there product_name is only a number, like 20L5CTO1WW
    if FILLERS.match(product):
        return _text(root / "proc/device-tree/model") or NOTHING["name"]
    if FILLERS.match(maker) or product.lower().startswith(maker.lower()):
        return product
    return f"{maker} {product}"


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


PI_SENSOR = "/sys/class/thermal/thermal_zone0/temp"


def _sensor(root):
    """The temperature of the processor. The zones of the kernel come first (a Pi, Intel), then the
    chips that measure (AMD), and last what the BIOS says, which can be anything in the computer."""
    zones = {_text(z / "type"): z / "temp" for z in reversed(_files(root / "sys/class/thermal", "thermal_zone*"))}
    chips = {_text(c / "name"): c / "temp1_input" for c in reversed(_files(root / "sys/class/hwmon", "hwmon*"))}
    for found, names in ((zones, ("cpu-thermal", "x86_pkg_temp")), (chips, ("coretemp", "k10temp", "zenpower")), (zones, ("acpitz",))):
        for name in names:
            if name in found and re.fullmatch(r"\d+", _text(found[name])) and _text(found[name]) != "0":
                return "/" + str(found[name].relative_to(root))
    return ""


def _can_sleep(root):
    """What systemctl suspend needs. A unit that points to /dev/null is turned off."""
    units = root / "etc/systemd/system"
    return "mem" in _text(root / "sys/power/state").split() and not any(
        os.path.islink(units / u) and os.readlink(units / u) == "/dev/null"
        for u in ("sleep.target", "suspend.target", "systemd-suspend.service"))


def _parts(root):
    inputs = _files(root / "sys/class/input", "input*")
    return {
        # "Device" is the battery of something that is connected, like a mouse
        "battery": any(_text(p / "type") == "Battery" and _text(p / "scope") != "Device" and _text(p / "present") != "0"
                       for p in _files(root / "sys/class/power_supply", "*")),
        "lid": any(_bits(i / "capabilities/sw") >> SW_LID & 1 for i in inputs),
        "backlight": bool(_files(root / "sys/class/backlight", "*/max_brightness")),
        "touchpad": any(_is_touchpad(i) for i in inputs),
        "fan": bool(_files(root / "sys/class/hwmon", "hwmon*/fan*_input")),
        "sleep": _can_sleep(root),
        "sensor": _sensor(root),
        "stick": (root / "run/live/medium").is_dir(),
    }


def look(root=ROOT):
    """Looks at the real computer (or, in a test, at the files in another folder)."""
    found = {**NOTHING, **_parts(root)}
    pi = pi_facts(_text(root / "proc/device-tree/model"))
    if pi:
        return {**found, **pi}
    laptop = found["lid"] or _text(root / "sys/class/dmi/id/chassis_type") in LAPTOPS
    return {**found, "name": _pc_name(root), "kind": "laptop" if laptop else "pc"}


# ---- a pretend computer, for tests ------------------------------------------------

PRETEND = {
    "pi5": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 5 Model B Rev 1.0"), "fan": True},
    "pi4": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 4 Model B Rev 1.4")},
    "pi3": {**NOTHING, "sensor": PI_SENSOR, **pi_facts("Raspberry Pi 3 Model B Rev 1.2")},
    "laptop": {**NOTHING, "sensor": PI_SENSOR, "name": "Pretend Laptop", "kind": "laptop", "battery": True, "lid": True,
               "backlight": True, "touchpad": True, "fan": True, "sleep": True},
    "pc": {**NOTHING, "name": "Pretend PC", "fan": True, "sleep": True},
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
