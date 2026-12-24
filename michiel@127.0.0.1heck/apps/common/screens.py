#!/usr/bin/env python3
"""The arrangement of the screens: chosen for a new set of screens, and remembered per set.

    screens.py settle      after a screen came or went (the shell runs it, shell/Screens.qml): puts
                           back what was kept for these screens, or chooses and keeps an arrangement
    screens.py next        the key for screens: side by side, the same picture, only the other
                           screen, only this one. Prints what it is now, as JSON
    screens.py login       for the login screen, which keeps nothing
    screens.py show        the screens as this file sees them, as JSON

kanshi puts an arrangement back the moment the screens change; this file writes its settings
(~/.config/kanshi/config) and does what kanshi cannot: choose one for screens it does not know.
Kept in ~/.config/lychee/screens.json: {"version": 2, "sets": {key: {"screens", "main",
"extend"}}, "old": {…}}. A screen is known by maker, model and serial number, so it is the same
one on another connector; without those, or with two the same, by its connector.

Settings → Screens uses the same functions. Only Python's own modules are used.
"""
import json
import os
import re
import signal
import subprocess
import sys
import time
from pathlib import Path

CONFIG = Path.home() / ".config" / "lychee"
STORE = CONFIG / "screens.json"
MAIN = CONFIG / "main-screen"                               # the shell watches it (ShellState.qml)
KANSHI = Path.home() / ".config" / "kanshi" / "config"
RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR", "/nonexistent"))
LID = RUNTIME / "lychee-lid-screen.json"                    # session/lychee-lid-screen: off because the lid is closed
TRIAL = RUNTIME / "lychee-screens-trial"                    # Settings waits for "Keep"
STALE = RUNTIME / "lychee-kanshi-stale"                     # kanshi has not read its new settings yet

SCALES = (1, 1.25, 1.5, 2)
TURNED = ("90", "270", "flipped-90", "flipped-270")
KEPT = ("id", "on", "virtual", "mode", "scale", "transform", "x", "y")


# ---- the screens now --------------------------------------------------------------

def is_virtual(name):
    return name.startswith(("NOOP", "HEADLESS"))


def is_own(name):
    """The computer's own screen: in the lid of a laptop, or a touch display on a Raspberry Pi."""
    return re.match(r"(eDP|LVDS|DSI)-", name) is not None


def mode_text(mode):
    return "%dx%d@%.3f" % (mode["width"], mode["height"], mode["refresh"]) if mode else ""


def pixels(mode):
    m = re.match(r"(\d+)x(\d+)", mode or "")
    return (int(m.group(1)), int(m.group(2))) if m else (1920, 1080)


def size(screen):
    """How large it is on the desktop: turned, and divided by the scale, cut off as labwc does."""
    w, h = pixels(screen["mode"])
    if screen["transform"] in TURNED:
        w, h = h, w
    scale = screen["scale"] or 1
    return int(w / scale + 1e-6), int(h / scale + 1e-6)


def understand(data):
    """The answer of wlr-randr --json as our own list, in a fixed order."""
    screens = []
    for o in data:
        modes = o.get("modes") or []
        now = next((m for m in modes if m.get("current")), None)
        best = next((m for m in modes if m.get("preferred")), None) or now or (modes[0] if modes else None)
        inches = o.get("physical_size") or {}
        parts = [o.get("make"), o.get("model"), o.get("serial")]
        # The name kanshi gives it. Quotes and backslashes cannot be written in its settings
        described = " ".join(p or "Unknown" for p in parts)
        known = any(parts) and not is_virtual(o["name"]) and not re.search(r'["\\\n]', described)
        place = o.get("position") or {}
        screens.append({
            "name": o["name"], "id": described if known else o["name"],
            "make": o.get("make") or "", "model": o.get("model") or "",
            "virtual": is_virtual(o["name"]), "own": is_own(o["name"]), "on": bool(o.get("enabled", True)),
            "mode": mode_text(now or best), "best": mode_text(best), "modes": [mode_text(m) for m in modes],
            # A screen without modes of its own (a virtual one) takes any size
            "free": not any(m.get("preferred") or m.get("refresh") for m in modes),
            "mm": (inches.get("width") or 0, inches.get("height") or 0),
            "scale": round(o.get("scale") or 1, 4), "transform": o.get("transform") or "normal",
            "x": place.get("x", 0), "y": place.get("y", 0)})
    ids = [s["id"] for s in screens]
    for s in screens:
        if ids.count(s["id"]) > 1:      # two of the same without a serial number
            s["id"] = s["name"]
    return sorted(screens, key=lambda s: s["name"])


def look():
    try:
        done = subprocess.run(["wlr-randr", "--json"], capture_output=True, text=True, timeout=5)
        return understand(json.loads(done.stdout or "[]"))
    except (OSError, ValueError, KeyError, subprocess.SubprocessError):
        return []


def key_of(screens):
    return " + ".join(sorted(s["id"] for s in screens))


def lid_off(screens):
    """The names of the screens that are off only because the lid is closed."""
    try:
        names = {o["name"] for o in json.loads(LID.read_text())}
    except (OSError, ValueError, KeyError, TypeError):
        return set()
    off = {s["name"] for s in screens if not s["on"] and s["name"] in names}
    return off if any(s["on"] for s in screens) else set()


def as_open(screens):
    """The screens as they are with the lid open: what is kept, also when Settings is used
    with the lid closed."""
    off = lid_off(screens)
    if not off:
        return screens
    was = {s["name"]: s for s in understand(json.loads(LID.read_text()))}
    return [{**s, **{k: was[s["name"]][k] for k in ("on", "mode", "scale", "transform", "x", "y")}}
            if s["name"] in off else s for s in screens]


# ---- choosing an arrangement ------------------------------------------------------

def fitting_scale(screen, mode=None):
    """The scale at which text has a normal size. Whole and half steps only where they are
    needed: at 1 and 2 everything is sharpest."""
    w, h = pixels(mode or screen["best"] or screen["mode"])
    mm_w, mm_h = screen["mm"]
    long, short = max(w, h), min(w, h)
    # Some screens tell their shape (16 x 9) instead of their size, or nothing
    if min(mm_w, mm_h) < 50 or (mm_w, mm_h) in ((160, 90), (160, 100)):
        wanted = 1.5 if short >= 2000 else 1
    else:
        inch = (mm_w ** 2 + mm_h ** 2) ** 0.5 / 25.4
        dots = (w ** 2 + h ** 2) ** 0.5 / inch
        if screen["own"] or inch < 20:           # close to your eyes
            steps = ((225, 2), (200, 1.5), (170, 1.25))
        elif inch >= 40 and short >= 2000:       # a television: further away
            steps = ((0, 2 if inch >= 48 else 1.5),)
        else:
            steps = ((180, 2), (150, 1.5), (130, 1.25))
        wanted = next((scale for from_, scale in steps if dots >= from_), 1)
    # Room for the windows comes first, on a small screen with many dots
    return next((s for s in reversed(SCALES) if s <= wanted and long / s >= 1280 and short / s >= 720), 1)


def fresh(screen):
    """This screen as it is best, without looking at what was chosen before."""
    return {**screen, "on": True, "mode": screen["best"] or screen["mode"], "transform": "normal",
            "scale": 1 if screen["virtual"] else fitting_scale(screen), "x": 0, "y": 0}


def remembered(screen, sets):
    """This screen as it was last set among other screens, else as it is best."""
    start = fresh(screen)
    for kept in reversed(list(sets.values())):
        for old in kept.get("extend") or []:
            if old["id"] == screen["id"] and not screen["virtual"] and old.get("on", True) and usable(screen, old["mode"]):
                return {**start, "mode": old["mode"], "scale": old["scale"], "transform": old["transform"]}
    return start


def usable(screen, mode):
    return bool(mode) and (screen["free"] or mode in screen["modes"])


def side_by_side(screens, main=""):
    """From left to right: the main screen (or the computer's own) first, the others as they were."""
    x, out = 0, []
    for s in sorted(screens, key=lambda s: (s["name"] != main, not s["own"], s["x"], s["name"])):
        out.append({**s, "on": True, "x": x, "y": 0})
        x += size(s)[0]
    return out


def mirrored(screens, main):
    """Every screen shows the place of the main one, as large as fits."""
    first = next((s for s in screens if s["name"] == main), screens[0])
    w, h = size(first)
    out = []
    for s in screens:
        s = {**s, "on": True, "x": 0, "y": 0}
        if s["name"] != first["name"]:
            mine = size({**s, "scale": 1})
            s["scale"] = round(max(0.5, min(3, mine[0] / w, mine[1] / h)), 4)
        out.append(s)
    return out


def is_mirrored(screens):
    lit = [s for s in screens if s["on"]]
    return len(lit) > 1 and len({(s["x"], s["y"]) for s in lit}) == 1


def main_of(screens, also_off=False):
    """The main screen: the chosen one, or as the shell does it the one at the top left."""
    lit = screens if also_off else [s for s in screens if s["on"]] or screens
    try:
        chosen = MAIN.read_text().strip()
    except OSError:
        chosen = ""
    if any(s["name"] == chosen for s in lit):
        return chosen
    first = min(lit, key=lambda s: (s["x"], s["y"]), default=None)
    return first["name"] if first else ""


def set_main(name):
    try:
        if MAIN.read_text().strip() == name:
            return
    except OSError:
        pass
    CONFIG.mkdir(parents=True, exist_ok=True)
    MAIN.write_text(name + "\n")


# ---- doing it ---------------------------------------------------------------------

def same(a, b):
    if not a["on"] and not b["on"]:
        return True
    return (a["on"] == b["on"] and a["mode"] == b["mode"] and abs(a["scale"] - b["scale"]) < 0.01
            and a["transform"] == b["transform"] and (a["x"], a["y"]) == (b["x"], b["y"]))


def arguments(screens):
    args = []
    for s in sorted(screens, key=lambda s: not s["on"]):     # on first, so never all of them off
        args += ["--output", s["name"]]
        if not s["on"]:
            args += ["--off"]
            continue
        args += ["--on"]
        if s["mode"]:
            args += ["--custom-mode", s["mode"].split("@")[0]] if s["free"] else ["--mode", s["mode"] + "Hz"]
        args += ["--pos", "%d,%d" % (s["x"], s["y"]), "--scale", "%g" % s["scale"], "--transform", s["transform"]]
    return args


def put(wanted):
    """Sets all screens at once. Returns "" or what went wrong; never leaves them all off."""
    if not any(s["on"] for s in wanted):
        return "no screen would be left"
    problem = ""
    for _try in range(3):       # again when labwc moved a screen while the others still moved
        now = {s["name"]: s for s in look()}
        todo = [s for s in wanted if s["name"] in now]
        if all(same(s, now[s["name"]]) for s in todo):
            return ""
        done = subprocess.run(["wlr-randr", *arguments(todo)], capture_output=True, text=True)
        problem = done.stderr.strip() or "unknown error" if done.returncode else ""
        time.sleep(0.1)
    now = look()
    if now and not any(s["on"] for s in now):
        light(now)
    return problem


def light(screens):
    """Something to look at, whatever happened: every screen on, as it is best."""
    for s in screens:
        subprocess.run(["wlr-randr", "--output", s["name"], "--on"], capture_output=True)


# ---- keeping it -------------------------------------------------------------------

def read_store():
    try:
        data = json.loads(STORE.read_text())
    except (OSError, ValueError):
        data = {}
    if not isinstance(data, dict):
        data = {}
    if data.get("version") == 2:
        return {"version": 2, "sets": dict(data.get("sets") or {}), "old": dict(data.get("old") or {})}
    # Until 1.15: {"HDMI-A-1,HDMI-A-2": [screens]}, by connector
    return {"version": 2, "sets": {}, "old": {k: v for k, v in data.items() if isinstance(v, list)}}


def kanshi_settings(store):
    lines = ["# Written by Lychee Desktop (Settings → Screens); changes here are overwritten.", ""]
    for screens in [kept["screens"] for kept in store["sets"].values()] + list(store["old"].values()):
        lines.append("profile {")
        for s in screens:
            name = s.get("id") or s["name"]
            if not s.get("on", True):
                lines.append(f'    output "{name}" disable')
                continue
            # The mode of a virtual screen has no refresh rate that means anything
            mode = "--custom " + s["mode"].split("@")[0] if s["virtual"] or s["mode"].endswith("@0.000") else s["mode"] + "Hz"
            lines.append(f'    output "{name}" enable mode {mode} position {s["x"]},{s["y"]}'
                         f' scale {s["scale"]:g} transform {s["transform"]}')
        lines += ["}", ""]
    return "\n".join(lines)


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    new = path.with_name(path.name + ".new")
    new.write_text(text)
    new.replace(path)


def keep(screens, main=None):
    """Remembers how the screens are now, for the next time this set is connected."""
    if not any(s["on"] for s in screens):
        return
    lid = bool(lid_off(screens))
    screens = as_open(screens)
    store = read_store()
    key = key_of(screens)
    before = store["sets"].pop(key, {})          # the newest last
    main = main or main_of(screens, also_off=True)
    kept = {"screens": [{k: s[k] for k in KEPT} for s in screens],
            "main": next((s["id"] for s in screens if s["name"] == main), "")}
    # Side by side, for when the key for screens comes back to it
    extended = all(s["on"] for s in screens) and not is_mirrored(screens)
    kept["extend"] = kept["screens"] if extended else before.get("extend")
    store["sets"][key] = kept
    for oldest in list(store["sets"])[:-40]:
        del store["sets"][oldest]
    store["old"].pop(old_key(screens), None)
    write(STORE, json.dumps(store, indent=2))
    write(KANSHI, kanshi_settings(store))
    # kanshi would turn the screen in the closed lid on again: it reads this when the lid opens
    reload_kanshi(later=lid)


def old_key(screens):
    return ",".join(sorted(s["name"] for s in screens))


def reload_kanshi(later=False):
    """kanshi reads its settings again, or starts when it was not running. Only the one of
    this desktop: a test has its own."""
    try:
        if later:
            STALE.touch()
            return
        STALE.unlink(missing_ok=True)
    except OSError:
        pass
    mine = {k: os.environ.get(k, "") for k in ("XDG_RUNTIME_DIR", "WAYLAND_DISPLAY")}
    found = False
    for comm in Path("/proc").glob("[0-9]*/comm"):
        try:
            if comm.read_text().strip() != "kanshi":
                continue
            env = dict(e.split("=", 1) for e in (comm.parent / "environ").read_text(errors="replace").split("\0") if "=" in e)
            if all(env.get(k, "") == v for k, v in mine.items()):
                os.kill(int(comm.parent.name), signal.SIGHUP)
                found = True
        except (OSError, ValueError):
            pass
    if not found:
        try:
            subprocess.Popen(["kanshi"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                             start_new_session=True)
        except OSError:
            pass


def trial_runs(screens):
    """Settings tries something and waits for "Keep": do not put the old arrangement back."""
    try:
        trial = json.loads(TRIAL.read_text())
        os.kill(int(trial["pid"]), 0)
        return trial["key"] == key_of(screens)
    except (OSError, ValueError, KeyError, TypeError):
        return False


# ---- what a screen that comes or goes asks for -------------------------------------

def from_kept(screens, kept):
    """The kept arrangement on the screens of now, or None when one no longer fits."""
    old = {s.get("id") or s["name"]: s for s in kept}
    out = []
    for s in screens:
        was = old.get(s["id"]) or old.get(s["name"])
        if was is None:
            return None
        if not was.get("on", True):
            out.append({**s, "on": False})
            continue
        mode = was["mode"]
        if s["free"]:
            mode = mode.split("@")[0] + "@0.000"
        elif not usable(s, mode):
            return None
        out.append({**s, "on": True, "mode": mode, **{k: was[k] for k in ("scale", "transform", "x", "y")}})
    return out if any(s["on"] for s in out) else None


def arrange(screens, store):
    """(arrangement, name of the main screen, is it new) for this set of screens."""
    kept = store["sets"].get(key_of(screens))
    if kept:
        found = from_kept(screens, kept["screens"])
        if found:
            main = next((s["name"] for s in found if s["id"] == kept.get("main")), "")
            return found, main or main_of(found), False
    old = store["old"].get(old_key(screens))
    if old:
        found = from_kept(screens, old)
        if found:
            return found, main_of(found), True
    own = next((s["name"] for s in screens if s["own"]), "")
    main = own or main_of(screens)
    return side_by_side([remembered(s, store["sets"]) for s in screens], main), main, True


def by_hand():
    """Somebody wrote settings for kanshi: those stay, until something is changed in Settings."""
    try:
        text = KANSHI.read_text().strip()
    except OSError:
        return False
    return text != "" and not text.startswith("# Written by Lychee")


def settle():
    screens = look()
    if not screens or trial_runs(screens):
        return
    if all(s["virtual"] for s in screens):       # no monitor: session/lychee-screen-size
        return
    if by_hand() and any(s["on"] for s in screens):
        return
    store = read_store()
    wanted, main, new = arrange(screens, store)
    off = lid_off(screens)
    lit = [s for s in wanted if s["name"] not in off]
    if not any(s["on"] for s in lit):            # kept as off, but the lid closed over the other one
        lit = [{**s, "on": True} for s in lit]
    put(lit)
    if len(screens) > 1:
        set_main(main)
    if new:
        now = look()
        if key_of(now) == key_of(screens):       # nothing came or went in the meantime
            keep(now, main)
    elif STALE.exists() and not off:
        reload_kanshi()


def login():
    """The login screen: sharp, and never only on the screen in a closed lid."""
    screens = look()
    if not screens or all(s["virtual"] for s in screens):
        return
    wanted = side_by_side([fresh(s) for s in screens])
    if any(not s["own"] and not s["virtual"] for s in wanted) and lid_closed():
        wanted = [{**s, "on": False} if s["own"] else s for s in wanted]
        x = min(s["x"] for s in wanted if s["on"])
        wanted = [{**s, "x": s["x"] - x} if s["on"] else s for s in wanted]
    put(wanted)


def follow(app):
    """The login screen and Setup: again when a screen comes or goes."""
    from PySide6.QtCore import QProcess, QTimer
    later = QTimer(app, singleShot=True, interval=700)
    later.timeout.connect(lambda: QProcess.startDetached(sys.executable, ["-B", __file__, "login"]))
    app.screenAdded.connect(lambda _screen: later.start())
    app.screenRemoved.connect(lambda _screen: later.start())


def lid_closed():
    try:
        done = subprocess.run(["busctl", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1",
                               "org.freedesktop.login1.Manager", "LidClosed"], capture_output=True, text=True, timeout=3)
        return done.stdout.strip() == "b true"
    except (OSError, subprocess.SubprocessError):
        return False


# ---- the key for screens ------------------------------------------------------------

def kind(screens, first):
    """How they are used now: extend, mirror, others, first, or "" for something else."""
    lit = [s for s in screens if s["on"]]
    if len(lit) == len(screens):
        return "mirror" if is_mirrored(screens) else "extend"
    if [s["name"] for s in lit] == [first]:
        return "first"
    return "others" if len(lit) == len(screens) - 1 and all(s["name"] != first for s in lit) else ""


def ways(screens, store):
    """The arrangements the key goes through, and which one it is now."""
    own = next((s["name"] for s in screens if s["own"]), "")
    kept = store["sets"].get(key_of(screens), {})
    first = own or next((s["name"] for s in screens if s["id"] == kept.get("main")), "") or main_of(screens)
    best = [remembered(s, {key_of(screens): kept} if kept else {}) for s in screens]
    extended = from_kept(screens, kept["extend"]) if kept.get("extend") else None
    others = side_by_side([s for s in best if s["name"] != first])
    return {
        "extend": extended or side_by_side(best, first),
        "mirror": mirrored(best, first),
        "others": others + [{**s, "on": False} for s in best if s["name"] == first],
        "first": [{**s, "on": s["name"] == first, "x": 0, "y": 0} for s in best],
    }, kind(screens, first)


def following():
    """What the key for screens does. {"kind", "screen"}; kind "one" when there is one screen."""
    screens = look()
    off = lid_off(screens)
    # A virtual one is not in the way of real ones, and labwc stops when it is turned off and on
    here = [s for s in screens if s["name"] not in off and not s["virtual"]]
    if len(here) < 2:
        return {"kind": "one", "screen": ""}
    every, now = ways(here, read_store())
    order = list(every)
    chosen = order[(order.index(now) + 1) % len(order)] if now else "extend"
    problem = put(every[chosen])
    if problem:
        return {"kind": "failed", "screen": problem}
    result = look()
    keep(result)
    lit = [s for s in result if s["on"]]
    return {"kind": chosen, "screen": "" if len(lit) != 1 else "own" if lit[0]["own"] else label(lit[0])}


def label(screen):
    return " ".join(p for p in (screen["make"], screen["model"]) if p and p != "Unknown") or screen["name"]


def main(args):
    if args == ["settle"]:
        settle()
    elif args == ["login"]:
        login()
    elif args == ["next"]:
        print(json.dumps(following()))
    elif args == ["show"]:
        print(json.dumps(look(), indent=2))
    else:
        print(__doc__, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
