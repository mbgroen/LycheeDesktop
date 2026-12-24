#!/usr/bin/env python3
"""Tests apps/common/hardware.py, which finds out what this computer has, on pretend
/sys and /proc folders. Runs anywhere, also on a Mac: no Pi, no PC and no root needed.

    tools/hardware-test.py
"""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
FILE = REPO / "apps" / "common" / "hardware.py"
sys.dont_write_bytecode = True
sys.path.insert(0, str(FILE.parent))
import hardware  # noqa: E402

bad = 0


def check(what, got, wanted=True):
    global bad
    bad += got != wanted
    print("ok  " + what if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


def look(files):
    """What hardware.py finds in a folder with these files."""
    with tempfile.TemporaryDirectory() as folder:
        for name, text in files.items():
            path = Path(folder, name)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text + "\n")
        return hardware.look(Path(folder))


def bits(*numbers):
    """A set of bits as the kernel writes it: words, the highest first."""
    size = 64 if os.uname().machine.endswith("64") else 32
    number, words = sum(1 << n for n in numbers), []
    while number or not words:
        words.insert(0, f"{number & (1 << size) - 1:x}")
        number >>= size
    return " ".join(words)


def device(n, keys=(), axes=(), switches=(), properties=()):
    at = f"sys/class/input/input{n}/"
    return {at + "capabilities/key": bits(*keys), at + "capabilities/abs": bits(*axes),
            at + "capabilities/sw": bits(*switches), at + "properties": bits(*properties)}


def pi(model):
    found = look({"proc/device-tree/model": model + "\0"})
    return [found[k] for k in ("kind", "pi", "generation", "pi5", "gpio", "bootloader", "nvmeBoot")]


# ---- Raspberry Pis
check("Pi 5", pi("Raspberry Pi 5 Model B Rev 1.0"), ["pi", "5", 5, True, True, True, True])
check("Pi 500", pi("Raspberry Pi 500 Rev 1.0"), ["pi", "500", 5, True, True, True, True])
check("Compute Module 5", pi("Raspberry Pi Compute Module 5 Rev 1.0"), ["pi", "CM5", 5, True, True, True, True])
check("Pi 4", pi("Raspberry Pi 4 Model B Rev 1.4"), ["pi", "4", 4, False, True, True, False])
check("Pi 400", pi("Raspberry Pi 400 Rev 1.0"), ["pi", "400", 4, False, True, True, False])
check("Compute Module 4", pi("Raspberry Pi Compute Module 4 Rev 1.0"), ["pi", "CM4", 4, False, True, True, True])
check("Pi 3", pi("Raspberry Pi 3 Model B Plus Rev 1.3"), ["pi", "3", 3, False, True, False, False])
check("Pi Zero 2 W", pi("Raspberry Pi Zero 2 W Rev 1.0"), ["pi", "Zero 2 W", 3, False, True, False, False])

# ---- the parts
FINGER, PEN, TOUCH, LEFT = 0x145, 0x140, 0x14a, 0x110
touchpad = device(5, keys=(LEFT, FINGER, TOUCH), axes=(0, 1, 0x2f, 0x35), properties=(0, 2))
laptop = look({"sys/class/dmi/id/sys_vendor": "Dell Inc.", "sys/class/dmi/id/product_name": "Latitude E6420",
               "sys/class/dmi/id/chassis_type": "9",
               "sys/class/power_supply/AC/type": "Mains",
               "sys/class/power_supply/BAT0/type": "Battery", "sys/class/power_supply/BAT0/present": "1",
               "sys/class/backlight/intel_backlight/max_brightness": "4437",
               "sys/power/state": "freeze mem disk",
               "sys/class/hwmon/hwmon3/fan1_input": "0", **device(0, switches=(0,)), **touchpad})
check("a laptop has it all, but nothing of a Pi", laptop, {
    "name": "Dell Inc. Latitude E6420", "kind": "laptop", "pi": "", "generation": 0, "pi5": False, "gpio": False,
    "bootloader": False, "nvmeBoot": False, "battery": True, "lid": True, "backlight": True, "touchpad": True, "fan": True,
    "sleep": True, "sensor": "", "stick": False})
check("the stick of the installer", look({"run/live/medium/.disk/info": "Lychee"})["stick"], True)
check("a PC with a wireless mouse has no battery",
      look({"sys/class/power_supply/hidpp_battery_0/type": "Battery",
            "sys/class/power_supply/hidpp_battery_0/scope": "Device"})["battery"], False)
check("a battery that was taken out does not count",
      look({"sys/class/power_supply/BAT0/type": "Battery", "sys/class/power_supply/BAT0/present": "0"})["battery"], False)
check("a kernel that only knows freeze and disk cannot sleep", look({"sys/power/state": "freeze disk"})["sleep"], False)
with tempfile.TemporaryDirectory() as folder:
    for name in ("sys/power", "etc/systemd/system"):
        Path(folder, name).mkdir(parents=True)
    Path(folder, "sys/power/state").write_text("mem\n")
    Path(folder, "etc/systemd/system/sleep.target").symlink_to("/dev/null")
    check("nor when sleep.target is turned off", hardware.look(Path(folder))["sleep"], False)
check("a mouse is no touchpad", look(device(1, keys=(LEFT,)))["touchpad"], False)
check("a touch screen is no touchpad", look(device(1, keys=(TOUCH, FINGER), axes=(0, 1), properties=(1,)))["touchpad"], False)
check("a drawing tablet is no touchpad", look(device(1, keys=(TOUCH, FINGER, PEN), axes=(0, 1)))["touchpad"], False)
check("the switch of a headphone socket is no lid", look(device(1, switches=(2,)))["lid"], False)
check("a Pi with a touchpad plugged in", look({"proc/device-tree/model": "Raspberry Pi 5 Model B Rev 1.0\0", **touchpad})["touchpad"])

# ---- names
dmi = "sys/class/dmi/id/"
check("a ThinkPad by its name", look({dmi + "sys_vendor": "LENOVO", dmi + "product_name": "20L5CTO1WW",
                                      dmi + "product_version": "ThinkPad T480"})["name"], "LENOVO ThinkPad T480")
check("the maker is not said twice", look({dmi + "sys_vendor": "HP", dmi + "product_name": "HP EliteBook 840"})["name"], "HP EliteBook 840")
check("a virtual computer", look({dmi + "sys_vendor": "QEMU", dmi + "product_name": "Standard PC (Q35 + ICH9, 2009)"})["name"], "Virtual computer (QEMU)")
check("a home-built PC", look({dmi + "sys_vendor": "To Be Filled By O.E.M.", dmi + "product_name": "System Product Name"})["name"], "PC")
zone, chip = "sys/class/thermal/thermal_zone", "sys/class/hwmon/hwmon"
check("temperature: a Pi", look({zone + "0/type": "cpu-thermal", zone + "0/temp": "51000"})["sensor"], "/sys/class/thermal/thermal_zone0/temp")
check("temperature: Intel, not the BIOS", look({zone + "0/type": "acpitz", zone + "0/temp": "25000", zone + "3/type": "x86_pkg_temp",
                                                zone + "3/temp": "48000"})["sensor"], "/sys/class/thermal/thermal_zone3/temp")
check("temperature: AMD, not the BIOS", look({zone + "0/type": "acpitz", zone + "0/temp": "25000", chip + "2/name": "k10temp",
                                              chip + "2/temp1_input": "44000"})["sensor"], "/sys/class/hwmon/hwmon2/temp1_input")
check("temperature: a sensor that does not work", look({zone + "0/type": "acpitz", zone + "0/temp": "0"})["sensor"], "")
nothing = look({})
check("nothing to be found: a plain PC", nothing, hardware.NOTHING)

# ---- as a command, and the pretend computers


def run(*args, **env):
    return subprocess.run([sys.executable, "-I", "-B", FILE, *args], capture_output=True, text=True, env=dict(os.environ, **env))


for name, wanted in hardware.PRETEND.items():
    check(f"pretend {name}", json.loads(run(LYCHEE_COMPUTER=name).stdout), wanted)
check("every pretend computer knows every word", {tuple(p) for p in hardware.PRETEND.values()}, {tuple(hardware.NOTHING)})
check("has: yes, no, unknown", [run("has", k, LYCHEE_COMPUTER="pi4").returncode for k in ("gpio", "pi5", "wings")], [0, 1, 2])
os.environ["LYCHEE_COMPUTER"], real = "laptop", os.geteuid
os.geteuid = lambda: 0
check("root looks at the real computer", hardware.computer()["name"] != "Pretend Laptop")
os.geteuid = real

# ---- the only place
found = subprocess.run(["git", "-C", REPO, "grep", "-lE", "device-tree/model|is_pifive|Raspberry Pi 5\" in", "--", "shell", "session", "apps"],
                       capture_output=True, text=True).stdout.split()
check("nobody else looks at the model", found, ["apps/common/hardware.py"])
print("All good." if not bad else f"{bad} wrong.")
sys.exit(bool(bad))
