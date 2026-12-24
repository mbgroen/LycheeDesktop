#!/usr/bin/env python3
"""Writes down what happens around real sleep, one line for each change (see tools/sleep-real.sh)."""
import json
import os
import re
import subprocess
import time

SHELL = os.path.expanduser("~/lychee/shell")
if not os.path.isdir(SHELL):
    SHELL = "/usr/share/lychee/shell"


def out(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=5).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return "?"


def lit():         # with a VNC viewer connected only wayvnc may turn screens on and off, and wlopm cannot tell
    try:
        r = subprocess.run(["wlopm"], capture_output=True, text=True, timeout=5)
        return "unknown (VNC in use?)" if "failed" in r.stderr else r.stdout.strip().replace("\n", " ")
    except (OSError, subprocess.SubprocessError):
        return "?"


def slept():        # seconds asleep since the computer started
    return time.clock_gettime(time.CLOCK_BOOTTIME) - time.clock_gettime(time.CLOCK_MONOTONIC)


def state():
    try:
        screens = " ".join("%s=%s" % (o["name"], "on" if o["enabled"] else "off") for o in json.loads(out("wlr-randr", "--json")))
    except ValueError:
        screens = "?"
    return {
        "power": out("qs", "-p", SHELL, "ipc", "call", "power", "status"),
        "covered": out("qs", "-p", SHELL, "ipc", "call", "lock", "isCovered"),
        "outputs": screens,
        "lit": lit(),
        "wifi": "+".join(re.findall(r":wifi:([^:]*)", out("nmcli", "-t", "dev"))),
        "sound": " ".join(re.findall(r"\*\s+\d+\. (.*?)\s+\[vol", out("wpctl", "status"))),
    }


def say(text):
    print(time.strftime("%H:%M:%S"), text, flush=True)


before, asleep = {}, slept()
while True:
    now = slept()
    if now - asleep > 1:
        say("---- woke after %d seconds asleep" % (now - asleep))
    asleep = now
    new = state()
    for key, value in new.items():
        if before.get(key) != value:
            say("%s: %s" % (key, value))
    before = new
    time.sleep(0.3)
