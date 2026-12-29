#!/usr/bin/env python3
"""Tests session/lychee-bootconfig (config.txt and rotation) on pretend files in
a temporary folder. Runs anywhere, also on a Mac: no Pi and no root needed.

    tools/bootconfig-test.py
"""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HELPER = Path(__file__).resolve().parent.parent / "session" / "lychee-bootconfig"
CONFIG = "# my file \xe9\ndtparam=audio=on\n[cm4]\notg_mode=1\n[pi5]\ndtoverlay=nospi10\n\n[all]\n".encode("latin-1")
CMDLINE = "console=tty1 root=PARTUUID=1234-02 rootfstype=ext4 rootwait quiet splash\n"
PI5, PI4, PI3 = "pi5", "pi4", "pi3"       # the pretend computers of apps/common/hardware.py
bad = 0


def check(what, ok):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what)


class Pi:
    def __init__(self, model, config=CONFIG, cmdline=CMDLINE):
        self.dir, self.model = Path(tempfile.mkdtemp()), model
        (self.dir / "config.txt").write_bytes(config)
        (self.dir / "cmdline.txt").write_text(cmdline)

    def run(self, *args):
        return subprocess.run([sys.executable, "-B", HELPER, *args], capture_output=True, text=True,
                              env=dict(os.environ, LYCHEE_BOOTCONFIG_DIR=str(self.dir), LYCHEE_COMPUTER=self.model))

    def ok(self, *args):
        return self.run(*args).returncode == 0

    def show(self):
        return json.loads(self.run("show").stdout)

    config = property(lambda self: (self.dir / "config.txt").read_bytes())
    cmdline = property(lambda self: (self.dir / "cmdline.txt").read_text())


p = Pi(PI5)
check("Pi 5: two profiles", p.show()["profiles"] == {"fast": 2600, "faster": 2800})
check("a profile is written", p.ok("overclock", "faster") and p.show()["overclock"] == "faster")
check("only for this model", b"[pi5]\narm_freq=2800\nover_voltage_delta=50000\n[all]\n" in p.config)
check("the rest is untouched", p.config.startswith(CONFIG.rstrip()))
check("the old file is kept", (p.dir / "config.txt.before-lychee").read_bytes() == CONFIG)
check("the same model filter hides it on a Pi 4", (setattr(p, "model", PI4), p.show()["overclock"])[1] == "none")
p.model = PI5
check("an extra next to it", p.ok("overlay", "bluetooth-off", "on") and p.show()["overlays"]["bluetooth-off"]["on"]
      and p.show()["overclock"] == "faster")
check("twice changes nothing", p.ok("overlay", "bluetooth-off", "on") and p.config.count(b"disable-bt") == 1)
check("one sound card at a time", p.ok("overlay", "sound-dac", "on") and p.ok("overlay", "sound-iqaudio", "on")
      and not p.show()["overlays"]["sound-dac"]["on"] and p.show()["overlays"]["sound-iqaudio"]["on"])
r = p.run("overlay", "infrared", "on")
check("the same pins are refused", r.returncode == 3 and r.stderr.strip() == "clash sound-iqaudio")
check("not for a Pi 5", not p.ok("overlay", "power-button", "on"))
for args in (("overlay", "bluetooth-off", "off"), ("overlay", "sound-iqaudio", "off"), ("overclock", "none")):
    p.ok(*args)
check("everything off gives the old file back", p.config.split() == CONFIG.split())
with open(p.dir / "config.txt", "ab") as f:
    f.write(b"dtoverlay=disable-wifi-pi5\narm_freq=2500\n")
check("lines made by hand are seen", p.show()["overlays"]["wifi-off"]["byHand"] and p.show()["ownSpeed"])
for wrong in (("overclock", "3000"), ("overclock", "fast\nx=1"), ("overlay", "x", "on"), ("overlay", "disable-wifi", "on"),
              ("rotate", "HDMI-A-1 init=/bin/sh", "90"), ("rotate", "HDMI-A-1", "45"), ("rotate", "HDMI-A-1\n", "90")):
    before = p.config, p.cmdline
    check(f"refused: {wrong}", not p.ok(*wrong) and (p.config, p.cmdline) == before)

p = Pi(PI4)
check("Pi 4: one profile, 2000 MHz", p.show()["profiles"] == {"fast": 2000} and not p.ok("overclock", "faster"))
check("4K at 60 Hz: only a Pi 4", p.ok("overlay", "hdmi-4k60", "on") and b"\nhdmi_enable_4kp60=1\n" in p.config
      and p.ok("overlay", "hdmi-4k60", "off") and not Pi(PI5).ok("overlay", "hdmi-4k60", "on"))
check("clock and I2C", p.ok("overlay", "clock-ds3231", "on") and b"dtparam=i2c_arm=on\ndtoverlay=i2c-rtc,ds3231" in p.config)
check("the clock and a sound card share I2C", p.ok("overlay", "sound-dacplus", "on"))
check("the power button needs pin 3", p.run("overlay", "power-button", "on").returncode == 3)
p = Pi(PI4, CONFIG + b"dtparam=i2c_arm=on\n")
check("also with I2C turned on elsewhere", p.run("overlay", "power-button", "on").stderr.strip() == "clash i2c")
p = Pi(PI3)
check("Pi 3: no profiles", p.show()["profiles"] == {} and not p.ok("overclock", "fast"))
p = Pi("Raspberry Pi Compute Module 4 Rev 1.0")
check("Compute Module 4: no profiles", p.show()["profiles"] == {})
p = Pi(PI4, CONFIG.replace(b"\n", b"\r\n"))
check("Windows line ends stay", p.ok("overclock", "fast") and b"arm_freq=2000\r\n" in p.config
      and p.config.count(b"\n") == p.config.count(b"\r\n"))
p = Pi(PI4, CONFIG + b"# >>> Lychee Desktop: made by Settings, Startup. Change it there.\narm_freq=1\ngpu_mem=64\n")
check("a block without an end loses nothing", p.ok("overclock", "fast") and b"gpu_mem=64" in p.config)

p = Pi(PI5)
check("rotate", p.ok("rotate", "HDMI-A-1", "90")
      and p.cmdline == CMDLINE.strip() + " video=HDMI-A-1:panel_orientation=right_side_up\n")
check("rotation is read back", p.show()["turns"] == {"HDMI-A-1": "90"})
check("a second screen", p.ok("rotate", "DSI-1", "180") and p.show()["turns"] == {"HDMI-A-1": "90", "DSI-1": "180"})
check("and back", p.ok("rotate", "HDMI-A-1", "0") and p.ok("rotate", "DSI-1", "0") and p.cmdline == CMDLINE)
p = Pi(PI5, cmdline=CMDLINE.strip() + " video=HDMI-A-1:1920x1080M@60,rotate=90\n")
check("a resolution set by hand stays", p.show()["turns"] == {"HDMI-A-1": "90"} and p.ok("rotate", "HDMI-A-1", "180")
      and p.cmdline.endswith("video=HDMI-A-1:1920x1080M@60,panel_orientation=upside_down\n"))
p = Pi(PI5, cmdline="\n")
check("a strange cmdline.txt is left alone", not p.ok("rotate", "HDMI-A-1", "90") and p.cmdline == "\n")
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))
