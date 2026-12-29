#!/usr/bin/env python3
"""Tests apps/common/hardware.py, which finds out what this computer has, on pretend
/sys and /proc folders. Runs anywhere, also on a Mac: no Pi and no root needed.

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


def device(n, keys=(), axes=(), properties=()):
    at = f"sys/class/input/input{n}/"
    return {at + "capabilities/key": bits(*keys), at + "capabilities/abs": bits(*axes),
            at + "properties": bits(*properties)}


def pi(model):
    found = look({"proc/device-tree/model": model + "\0"})
    return [found[k] for k in ("kind", "pi", "generation", "pi5", "gpio", "bootloader", "nvmeBoot")]


for name, there in (("4 Model B Rev 1.5", True), ("5 Model B Rev 1.0", True), ("Zero 2 W Rev 1.0", True), ("400 Rev 1.0", False),
                    ("500 Rev 1.0", False), ("Compute Module 5 Rev 1.0", False)):
    check(f"analogue video: {name}", look({"proc/device-tree/model": "Raspberry Pi " + name + "\0"})["composite"], there)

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
full = look({"proc/device-tree/model": "Raspberry Pi 5 Model B Rev 1.0\0", "sys/class/backlight/11-0045/max_brightness": "255",
             "sys/class/hwmon/hwmon3/fan1_input": "0", **touchpad})
check("a Pi with a touch display, a fan and a touchpad", [full[k] for k in ("backlight", "fan", "touchpad")], [True] * 3)
check("a mouse is no touchpad", look(device(1, keys=(LEFT,)))["touchpad"], False)
check("a touch screen is no touchpad", look(device(1, keys=(TOUCH, FINGER), axes=(0, 1), properties=(1,)))["touchpad"], False)
touch = device(1, keys=(TOUCH,), axes=(0, 1, 0x2f, 0x35), properties=(1,))
check("a touch screen", look(touch)["touchscreen"])
check("a touchpad and a mouse are no touch screen", [look(d)["touchscreen"] for d in (touchpad, device(1, keys=(LEFT,)))], [False] * 2)
check("a drawing tablet with a screen is no touch screen", look(device(1, keys=(TOUCH, PEN), axes=(0, 1), properties=(1,)))["touchscreen"], False)
check("a drawing tablet is no touchpad", look(device(1, keys=(TOUCH, FINGER, PEN), axes=(0, 1)))["touchpad"], False)
check("a Pi with a touchpad plugged in", look({"proc/device-tree/model": "Raspberry Pi 5 Model B Rev 1.0\0", **touchpad})["touchpad"])

# ---- the temperature
zone = "sys/class/thermal/thermal_zone"
check("temperature: the processor", look({zone + "0/type": "cpu-thermal", zone + "0/temp": "51000"})["sensor"], "/sys/class/thermal/thermal_zone0/temp")
check("temperature: not another part", look({zone + "0/type": "other", zone + "0/temp": "25000"})["sensor"], "")
check("temperature: a sensor that does not work", look({zone + "0/type": "cpu-thermal", zone + "0/temp": "0"})["sensor"], "")
nothing = look({})
check("nothing to be found: another computer", nothing, hardware.NOTHING)

# ---- as a command, and the pretend computers


def run(*args, **env):
    return subprocess.run([sys.executable, "-I", "-B", FILE, *args], capture_output=True, text=True, env=dict(os.environ, **env))


for name, wanted in hardware.PRETEND.items():
    check(f"pretend {name}", json.loads(run(LYCHEE_COMPUTER=name).stdout), wanted)
check("every pretend computer knows every word", {tuple(p) for p in hardware.PRETEND.values()}, {tuple(hardware.NOTHING)})
check("has: yes, no, unknown", [run("has", k, LYCHEE_COMPUTER="pi4").returncode for k in ("gpio", "pi5", "wings")], [0, 1, 2])
os.environ["LYCHEE_COMPUTER"], real = "pi3", os.geteuid
os.geteuid = lambda: 0
check("root looks at the real computer", hardware.computer()["name"] != hardware.PRETEND["pi3"]["name"])
os.geteuid = real

# ---- the only place
found = subprocess.run(["git", "-C", REPO, "grep", "-lE", "device-tree/model|is_pifive|Raspberry Pi 5\" in", "--", "shell", "session", "apps"],
                       capture_output=True, text=True).stdout.split()
check("nobody else looks at the model", found, ["apps/common/hardware.py"])
print("All good." if not bad else f"{bad} wrong.")
sys.exit(bool(bad))
