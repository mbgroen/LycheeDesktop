#!/usr/bin/env python3
"""Tests who counts as logged in (apps/common/people.py) and when restarting asks first, with a pretend
loginctl, on this Mac. tools/switch-test.sh does it with real people in a virtual machine.

    tools/people-test.py
"""
import os
import pwd
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "apps" / "common"))
import people  # noqa: E402

bad = 0


def check(what, got, wanted):
    global bad
    if got != wanted:
        bad = 1
    print("ok   " + what if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


def session(name, seat="seat0", kind="user", state="online"):
    return f"Name={name}\nSeat={seat}\nClass={kind}\nState={state}\n"


check("nobody", people.desktops(""), [])
check("two desktops, one on the screen", people.desktops("\n".join([session("bob", state="active"), session("anna")])), ["anna", "bob"])
check("not over SSH", people.desktops(session("anna", seat="")), [])
check("not the login screen or a helper", people.desktops("\n".join([session("lightdm", kind="greeter"), session("anna", kind="manager")])), [])
check("not who just logged out", people.desktops(session("anna", state="closing")), [])
check("each person once", people.desktops("\n".join([session("anna"), session("anna")])), ["anna"])

done = []


def run(answers, installing):
    def ask(words, **_):
        if words[-1] == "busy":     # the queue of Market
            return subprocess.CompletedProcess(words, 0, stdout=installing + b"\n")
        done.append(" ".join(words[:1] + words[3:] if words[0] == "qs" else words))
        return subprocess.CompletedProcess(words, answers)
    return ask


me = pwd.getpwuid(os.getuid()).pw_name
people.subprocess.Popen = lambda words, **_: done.append(" ".join([Path(words[2]).name, *words[3:]]))
ASK, RESTART = "qs ipc call power ask", "jobs.py then reboot"
for what, here, shell, installing, wanted in (
        ("alone: restarts at once", [me], 0, b"", [RESTART]),
        ("someone else is logged in: the desktop asks", [me, "someone-else"], 0, b"", [ASK]),
        ("software is being installed: the desktop asks", [me], 0, b"Krita", [ASK]),
        ("and when the desktop does not answer: restarts", [me, "someone-else"], 1, b"", [ASK, RESTART])):
    done.clear()
    people.logged_in = lambda here=here: here
    people.subprocess.run = run(shell, installing)
    people.restart_pi()
    check(what, done, wanted)
sys.exit(bad)
