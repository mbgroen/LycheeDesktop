"""Run by tools/update-test.sh on the Pi: python3 update-test.py <lychee folder>."""
import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import guard  # tools/market-safe

guard.only_pretend()
code = Path(sys.argv[1])
sys.path[:0] = [str(code / "apps/market"), str(code / "apps/common")]
import jobs  # noqa: E402
import market  # noqa: E402

failed = []


def check(what, got, want):
    print(("ok   " if got == want else "FAIL ") + what + ("" if got == want else f": {got!r}, not {want!r}"))
    if got != want:
        failed.append(what)


def load_helper():
    loader = importlib.machinery.SourceFileLoader("helper", str(code / "session/lychee-packages"))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader("helper", loader))
    loader.exec_module(module)
    return module


# ---- a newer kernel means: restart ----
installed = ["6.18.41+rpt-rpi-2712", "6.18.41+rpt-rpi-v8", "6.18.65+rpt-rpi-v8"]
check("newer kernel of this kind", market.newer_kernel("6.18.34+rpt-rpi-2712", installed), True)
check("newer kernel of another kind only", market.newer_kernel("6.18.41+rpt-rpi-2712", installed), False)

# ---- applications and system ----
sources = {"vlc": "vlc", "vlc-plugin-base": "vlc", "libc6": "glibc"}
group = lambda p: market.update_group(p, {"vlc"}, {"vlc": "1"}, sources)
check("an application", group("vlc"), "apps")
check("part of an application", group("vlc-plugin-base"), "apps")
check("the system", group("libc6"), "system")

# ---- the bootloader (also tested on a PC, which has none) ----
real_computer, jobs.computer = jobs.computer, lambda: {**real_computer(), "bootloader": True}
tmp = Path(tempfile.mkdtemp())
jobs.BOOTLOADER_WAITS = tmp / "waits"
answer = ["BOOTLOADER: update available\n CURRENT: x (1793836800)\n  LATEST: y (1796169600)\n", 1]
real_run = subprocess.run
market.subprocess.run = lambda *a, **k: subprocess.CompletedProcess(a, answer[1], answer[0], "")
check("bootloader update", market.bootloader(), {"from": "2026-11-05", "to": "2026-12-02", "waiting": False})
answer[1] = 0
check("bootloader up to date", market.bootloader(), {})
jobs.BOOTLOADER_WAITS.touch()
check("bootloader waits for a restart", market.bootloader()["waiting"], True)
market.subprocess.run = real_run
jobs.computer = real_computer

# ---- updating only some packages ----
helper = load_helper()
calls, marks = [], [{"libfoo", "other"}, {"other"}]
helper.is_installed = lambda n: n in ("vlc", "libfoo")
helper.would_remove = lambda a: set()
helper.auto_marked = lambda: marks.pop(0)
helper.say = lambda *a: None
helper.run_apt = lambda args, *a: calls.append(args)
helper.subprocess.run = lambda args, **k: calls.append(args)
helper.update(["vlc", "libfoo"])
check("updates only the named ones", calls[0], ["install", "--only-upgrade", "vlc", "libfoo"])
check("keeps the automatic mark", calls[1], ["apt-mark", "auto", "libfoo"])
for bad in ("vlc-", "--reinstall", "notthere"):
    try:
        helper.update([bad])
        check("refuses " + bad, "done", "refused")
    except SystemExit:
        check("refuses " + bad, "refused", "refused")
helper.subprocess.run = real_run

# ---- the automatic update ----
helper = load_helper()
helper.LAST = str(tmp / "lib/auto-update.json")
market.AUTO_LAST = Path(helper.LAST)
helper.say = lambda *a: None
ran = []
helper.refresh = lambda: ran.append("refresh")
helper.upgrade = lambda: ran.append("upgrade")
out = ["Inst a [1] (2)\nInst b (1)\nConf a\n"]
helper.subprocess.run = lambda *a, **k: subprocess.CompletedProcess(a, 0, out[0], "")
helper.auto_run()
check("installs what is waiting", ran, ["refresh", "upgrade"])
check("notes the number", json.loads(Path(helper.LAST).read_text())["count"], 2)
ran.clear()
out[0] = ""
helper.auto_run()
check("nothing waiting, nothing installed", ran, ["refresh"])


def broken():
    helper.fail("apt-get failed", 1)


helper.refresh = broken
try:
    helper.auto_run()
except SystemExit:
    pass
check("notes that it failed", json.loads(Path(helper.LAST).read_text())["ok"], False)
market.subprocess.run = real_run
check("Market reads the note", market.automatic_updates()["last"]["ok"], False)

# The app of the week: not installed yet, another one every week, and it stays when installed
picks = ["a", "b", "c"]
check("app of the week is not installed yet", market.week_pick(picks, {"a": "1"}, {}, 0), "b")
check("another one the next week", market.week_pick(picks, {"a": "1"}, {}, 1), "c")
check("stays after installing it", market.week_pick(picks, {"a": "1", "b": "1"}, {"week": 0, "package": "b"}, 0), "b")
check("all installed: still one", market.week_pick(picks, {"a": 1, "b": 1, "c": 1}, {}, 4), "b")
check("no picks: none", market.week_pick([], {}, {}, 4), "")

# The kept list of apps is found again (it was not: tuples became lists)
market.CACHE, market.CATALOGUE = tmp / "cache", tmp / "catalogue"
market.CACHE.mkdir(), market.CATALOGUE.mkdir()
(market.CATALOGUE / "x.yml.gz").touch()
(market.CACHE / "market-catalogue.json").write_text(json.dumps({"key": market.catalogue_key(["en"]), "apps": []}))
check("kept list is still right", market.kept_catalogue(["en"]), ([], True))
os.utime(market.CATALOGUE / "x.yml.gz", (1, 1))
check("kept list is shown while it is read again", market.kept_catalogue(["en"]), ([], False))
check("not another language", market.kept_catalogue(["nl"]), (None, False))

sys.exit(1 if failed else 0)
