#!/usr/bin/env python3
"""Tests what Lychee gives the terminal and Chromium (session/lychee-terminal and
lychee-chromium), on this computer, in a few seconds: the colours follow the theme, someone's
own colours and letter stay, and Chromium is only set up where there is no profile yet.

    tools/terminal-test.py
"""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
failed = 0


def check(what, ok):
    global failed
    failed += not ok
    print(("ok    " if ok else "FAIL  ") + what)


def settings(path):
    return dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)


with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    programs = tmp / "bin"
    programs.mkdir()
    for name in ("lxterminal", "chromium"):
        (programs / name).write_text("#!/bin/sh\n")
        (programs / name).chmod(0o755)
    env = {"HOME": str(tmp / "home"), "PATH": f"{programs}:{os.environ['PATH']}", "PYTHONDONTWRITEBYTECODE": "1"}
    conf = tmp / "home/.config/lxterminal/lxterminal.conf"

    def run(mode="light", accent="#B8304F", *more):
        subprocess.run([sys.executable, ROOT / "session/lychee-terminal", accent, "#8E1F3B", "#FBE4EA", mode, *more],
                       env=env, check=True)
        return settings(conf)

    now = run()
    light = now["bgcolor"]
    check("a new user gets the light colours", light == "rgb(255,255,255)" and now["color_preset"] == "Custom")
    check("and a clear letter", now["fontname"] == "DejaVu Sans Mono 11")
    now = run("dark")
    check("dark mode", now["bgcolor"] != light and now["palette_color_1"] != "rgb(179,43,43)")
    check("high contrast", run("dark", "#B8304F", "high")["fgcolor"] == "rgb(255,255,255)")
    check("and back", run()["bgcolor"] == light)

    # What LXTerminal writes on its first start: the standard colours, and other settings
    standard = ["[general]", "fontname=Monospace 10", "scrollback=5000", "color_preset=VGA", "bgcolor=rgb(0,0,0)",
                "fgcolor=rgb(170,170,170)", "palette_color_1=rgb(170,0,0)", "", "[shortcut]", "copy_accel=<Primary><Shift>c"]
    conf.write_text("\n".join(standard) + "\n")
    (tmp / "home/.config/lychee/terminal.json").unlink()
    now = run()
    check("the standard colours and letter are replaced", now["bgcolor"] == light and now["fontname"].startswith("DejaVu"))
    check("the other settings stay", now["scrollback"] == "5000" and now["copy_accel"] == "<Primary><Shift>c"
          and conf.read_text().index("palette_color_15") < conf.read_text().index("[shortcut]"))

    conf.write_text(conf.read_text().replace(f"bgcolor={light}", "bgcolor=rgb(0,40,0)"))
    now = run("dark")
    check("a colour someone chose stays, with all the others", now["bgcolor"] == "rgb(0,40,0)" and now["fgcolor"] != "rgb(241,240,245)")
    conf.write_text("\n".join(["[general]", "fontname=Hack 13", "color_preset=Tango"]) + "\n")
    now = run()
    check("a preset and a letter someone chose stay", now == {"fontname": "Hack 13", "color_preset": "Tango"})

    def chromium():
        subprocess.run(["sh", ROOT / "session/lychee-chromium"], env=env, check=True)

    preferences = tmp / "home/.config/chromium/Default/Preferences"
    system = any('"system_theme"' in p.read_text() for p in
                 (Path("/etc/chromium/initial_preferences"), Path("/etc/chromium/master_preferences")) if p.exists())
    chromium()
    if system:
        check("Chromium is left to the system here", not preferences.exists())
    else:
        check("Chromium gets the Lychee look before its first start",
              json.loads(preferences.read_text())["extensions"]["theme"]["system_theme"] == 1)
        preferences.write_text("{}")
        chromium()
        check("an existing profile is not touched", preferences.read_text() == "{}")

print("the terminal and Chromium: " + (f"{failed} failed" if failed else "all right"))
sys.exit(1 if failed else 0)
