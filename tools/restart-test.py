#!/usr/bin/env python3
"""Restarts the installer for PCs many times in a row, to find a restart that hangs.

    tools/restart-test.py <the.iso> <folder for logs> [--minutes 20] [--console]

It installs once in a virtual machine, as tools/iso-test.py does, and freezes the machine at
the last page of the installer. From there it goes on again and again: Done without Restart
now, wait, restart. When a restart takes too long it looks inside, at what it waits for.
--console starts the kernel without the menu, with the log of the kernel on a second serial port.
"""
import argparse
import importlib.util
import subprocess
import sys
import time
from pathlib import Path

spec = importlib.util.spec_from_file_location("iso_test", Path(__file__).with_name("iso-test.py"))
iso = importlib.util.module_from_spec(spec)
spec.loader.exec_module(iso)
say = iso.say
SLOW_AFTER = 10     # seconds; a restart normally takes one or two
LOOK = ("systemctl list-jobs --no-pager; echo =====; ps axo pid,ppid,stat,etimes,wchan:32,user,unit:40,args; echo =====; "
        "journalctl -b --no-pager -o short-monotonic | tail -n 120; echo =====; "
        "for p in $(ps axo pid=,stat= | awk '$2 ~ /D/ {print $1}'); do echo \"$p $(cat /proc/$p/comm)\"; cat /proc/$p/stack; done")


def monitor(m, line):
    text = m.ask("human-monitor-command", **{"command-line": line})
    if text.strip():
        say(f"      {line}: {text.strip()[:300]}")
    return text


def ended(m, seconds):
    """How long until the machine restarts, or None. It then stands still, for the next round."""
    start = time.monotonic()
    while time.monotonic() - start < seconds:
        if not m.ask("query-status")["running"]:
            return time.monotonic() - start
        time.sleep(0.1)
    return None


def back(m):
    """Back to the last page of the installer. A machine that has stopped first wants a reset."""
    m.ask("stop")
    m.ask("set-action", reboot="reset")
    m.ask("system_reset")
    time.sleep(1)
    m.ask("set-action", reboot="shutdown")
    monitor(m, "loadvm done")
    m.buffer = b""


def look(m, name):
    m.picture(name)
    code, text = m.run(LOOK, 8)
    say(f"      the shell inside {'answers' if code is not None else 'does not answer'}")
    (m.out / f"{name}.txt").write_text(text)
    for key in "9wt":       # the kernel: everything on the console, what is blocked, all tasks
        m.key("alt", "sysrq", key)
        time.sleep(1)
    m.picture(name + "-kernel")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("iso", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--minutes", type=float, default=20)
    parser.add_argument("--console", action="store_true")
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    extra = ["-action", "reboot=shutdown,shutdown=pause"]
    if args.console:
        subprocess.run(["bsdtar", "-xf", str(args.iso.resolve()), "-C", str(out), "live/vmlinuz*", "live/initrd*"], check=True)
        words = next(line for line in subprocess.run(["bsdtar", "-xOf", str(args.iso), "boot/grub/grub.cfg"], capture_output=True, text=True, check=True)
                     .stdout.splitlines() if "boot=live" in line).split()
        words = " ".join(words[words.index("boot=live"):]).replace("${iso_path}", "")
        say("the kernel gets: " + words)
        extra += ["-kernel", str(next((out / "live").glob("vmlinuz*"))), "-initrd", str(next((out / "live").glob("initrd*"))),
                  "-append", words + " console=ttyS1 console=tty0 plymouth.ignore-serial-consoles",
                  "-serial", f"file:{out}/kernel.log"]
    m = iso.Machine(out, iso.new_disk(out), "bios", args.iso, extra)
    times, hung = [], 0
    try:
        iso.open_installer(m)
        iso.install(m, iso.erase)
        m.run("sysctl -w kernel.sysrq=1")
        m.click(*iso.RESTART)
        m.ask("stop")
        monitor(m, "savevm done")
        end = time.monotonic() + args.minutes * 60
        while time.monotonic() < end:
            number = len(times) + 1
            m.ask("cont")
            m.click(*iso.DONE)
            m.until("! pgrep -x calamares", 30, "Done closes the installer")
            time.sleep(number % 4 * 5)      # the test waited 15 seconds; a person can be faster
            m.run("systemctl --no-block reboot", 3)
            took = ended(m, SLOW_AFTER)
            if took is None:
                hung += 1
                start = time.monotonic()
                look(m, f"slow-{number}")
                more = ended(m, 200)
                took = SLOW_AFTER + time.monotonic() - start
                say(f"SLOW  restart {number}: " + (f"{took:.0f} seconds" if more is not None else f"not after {took:.0f} seconds"))
                m.picture(f"slow-{number}-end")
            times.append(took)
            say(f"      restart {number}: {took:.1f} seconds")
            back(m)
    except iso.Stop as error:
        iso.check(False, str(error))
    finally:
        m.stop()
    say(f"{len(times)} restarts, {hung} slow; the longest took {max(times, default=0):.1f} seconds")
    sys.exit(1 if hung or iso.failed or not times else 0)


if __name__ == "__main__":
    main()
