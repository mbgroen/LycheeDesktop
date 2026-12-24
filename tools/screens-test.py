#!/usr/bin/env python3
"""Tests how the arrangement of screens is chosen and kept (apps/common/screens.py), with
pretend monitors, on this Mac: a pretend wlr-randr that remembers what it was told.
tools/screens-test.sh plugs pretend screens in and out of a real labwc.

    tools/screens-test.py
"""
import json
import os
import sys
import tempfile
from pathlib import Path

os.environ["HOME"] = tempfile.mkdtemp()
os.environ["XDG_RUNTIME_DIR"] = tempfile.mkdtemp()
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "apps" / "common"))
import screens  # noqa: E402

bad = 0


def check(what, got, wanted):
    global bad
    if got != wanted:
        bad = 1
    print("ok   " + what if got == wanted else f"FAIL {what}: {got!r}, not {wanted!r}")


def monitor(name, make, model, serial, modes, mm):
    return {"name": name, "make": make, "model": model, "serial": serial, "physical_size": {"width": mm[0], "height": mm[1]},
            "enabled": True, "position": {"x": 0, "y": 0}, "transform": "normal", "scale": 1.0,
            "modes": [{"width": w, "height": h, "refresh": 60.0, "preferred": i == 0, "current": i == 0} for i, (w, h) in enumerate(modes)]}


FULL = [(1920, 1080), (1280, 720)]
UHD = [(3840, 2160), (2560, 1440), (1920, 1080)]
laptop = lambda: monitor("LVDS-1", "Seiko Epson", "0x4C54", None, [(1366, 768)], (309, 174))
dell = lambda name="HDMI-A-1": monitor(name, "Dell Inc.", "DELL U2720Q", "ABC123", UHD, (600, 340))
office = lambda name="HDMI-A-1": monitor(name, "Iiyama", "PL2483H", "77", FULL, (531, 299))


# ---- the scale that fits
def scale(modes, mm, name="HDMI-A-1"):
    return screens.fitting_scale(screens.understand([monitor(name, "A", "B", "C", modes, mm)])[0])


for what, got, wanted in (
        ("24 inch, 1080p", scale(FULL, (531, 299)), 1), ("27 inch, 1440p", scale([(2560, 1440)], (597, 336)), 1),
        ("27 inch, 4K", scale(UHD, (600, 340)), 1.5), ("32 inch, 4K", scale(UHD, (708, 399)), 1.25),
        ("24 inch, 4K", scale(UHD, (531, 299)), 2), ("television of 55 inch, 4K", scale(UHD, (1210, 680)), 2),
        ("television of 43 inch, 4K", scale(UHD, (941, 529)), 1.5), ("television, 1080p", scale(FULL, (1210, 680)), 1),
        ("size unknown, 4K", scale(UHD, (0, 0)), 1.5), ("only the shape, 4K", scale(UHD, (160, 90)), 1.5),
        ("laptop of 14 inch, 1080p", scale(FULL, (309, 174), "eDP-1"), 1),
        ("laptop of 13 inch, 2560 x 1600", scale([(2560, 1600)], (286, 179), "eDP-1"), 2),
        ("laptop of 13.5 inch, 2256 x 1504", scale([(2256, 1504)], (285, 190), "eDP-1"), 1.5),
        ("laptop of 11.6 inch, 1366 x 768", scale([(1366, 768)], (256, 144), "eDP-1"), 1),
        ("touch display of 7 inch, 720 x 1280", scale([(720, 1280)], (90, 151), "DSI-1"), 1)):
    check("fits: " + what, got, wanted)


# ---- a pretend desk
desk = []


def pretend(args, **_more):
    """wlr-randr: sets the pretend monitors, or tells how they are."""
    class Done:
        returncode, stderr, stdout = 0, "", ""
    if args == ["wlr-randr", "--json"]:
        Done.stdout = json.dumps(desk)
        return Done
    out, rest = None, list(args[1:])
    while rest:
        word = rest.pop(0)
        if word == "--output":
            name = rest.pop(0)
            out = next(o for o in desk if o["name"] == name)
        elif word in ("--on", "--off"):
            out["enabled"] = word == "--on"
        elif word == "--mode":
            size, rate = rest.pop(0).removesuffix("Hz").split("@")
            for m in out["modes"]:
                m["current"] = f"{m['width']}x{m['height']}" == size and f"{m['refresh']:.3f}" == rate
        elif word == "--pos":
            x, y = rest.pop(0).split(",")
            out["position"] = {"x": int(x), "y": int(y)}
        elif word == "--scale":
            out["scale"] = float(rest.pop(0))
        elif word == "--transform":
            out["transform"] = rest.pop(0)
    return Done


screens.subprocess.run = pretend
told = []
screens.reload_kanshi = lambda later=False: told.append(later)


def plug(*monitors):
    """These are connected now, as labwc shows them at first: next to each other, scale 1."""
    x = 0
    for m in monitors:
        m["position"] = {"x": x, "y": 0}
        x += m["modes"][0]["width"]
    desk[:] = monitors


def now():
    return {s["name"]: (s["mode"].split("@")[0], s["scale"], s["x"], s["y"]) if s["on"] else "off" for s in screens.look()}


def main_screen():
    return screens.MAIN.read_text().strip()


# ---- new screens
plug(laptop())
screens.settle()
check("laptop alone", now(), {"LVDS-1": ("1366x768", 1, 0, 0)})
plug(dell(), laptop())
screens.settle()
check("with a 4K monitor: to the right, sharp", now(), {"LVDS-1": ("1366x768", 1, 0, 0), "HDMI-A-1": ("3840x2160", 1.5, 1366, 0)})
check("the main screen is the laptop's own", main_screen(), "LVDS-1")
text = screens.KANSHI.read_text()
check("kanshi knows both sets", text.count("profile {"), 2)
check("by maker, model and number", 'output "Dell Inc. DELL U2720Q ABC123" enable mode 3840x2160@60.000Hz position 1366,0 scale 1.5' in text, True)
check("a missing number is Unknown", 'output "Seiko Epson 0x4C54 Unknown" enable' in text, True)

# ---- another arrangement, remembered per set
wanted = screens.look()
for s in wanted:
    s.update({"x": 2560, "y": 300} if s["own"] else {"x": 0, "y": 0})
screens.put(wanted)
screens.keep(screens.look(), "HDMI-A-1")
plug(laptop(), office())
screens.settle()
check("another monitor on the same connector: its own arrangement", now(), {"LVDS-1": ("1366x768", 1, 0, 0), "HDMI-A-1": ("1920x1080", 1, 1366, 0)})
check("and main screen", main_screen(), "LVDS-1")
plug(laptop(), dell("DP-3"))
screens.settle()
check("the first one on another connector (a dock)", now(), {"LVDS-1": ("1366x768", 1, 2560, 300), "DP-3": ("3840x2160", 1.5, 0, 0)})
check("and its main screen", main_screen(), "DP-3")
plug(laptop(), dell("DP-3"), office())
screens.settle()
check("all three: each as it was", now(), {"LVDS-1": ("1366x768", 1, 0, 0), "DP-3": ("3840x2160", 1.5, 1366, 0), "HDMI-A-1": ("1920x1080", 1, 3926, 0)})
plug(office("DP-1"), {**office("DP-2")})
screens.settle()
check("two of the same without a difference: by connector", 'output "DP-2" enable' in screens.KANSHI.read_text(), True)

# ---- the key for screens
plug(laptop(), dell())
screens.settle()
check("key: the same picture", screens.following()["kind"], "mirror")
places = now()
check("on the same place", (places["LVDS-1"][2:], places["HDMI-A-1"][2:]), ((0, 0), (0, 0)))
sizes = [screens.size(s) for s in screens.look()]
check("as large", all(abs(a - b) < 6 for a, b in zip(*sizes)), True)
check("key: only the other", screens.following(), {"kind": "others", "screen": "Dell Inc. DELL U2720Q"})
check("the laptop is off", now(), {"LVDS-1": "off", "HDMI-A-1": ("3840x2160", 1.5, 0, 0)})
check("key: only the laptop", screens.following(), {"kind": "first", "screen": "own"})
check("key: side by side, as it was arranged", (screens.following()["kind"], now()),
      ("extend", {"LVDS-1": ("1366x768", 1, 2560, 300), "HDMI-A-1": ("3840x2160", 1.5, 0, 0)}))
check("and the main screen stayed", screens.read_store()["sets"][screens.key_of(screens.look())]["main"], "Dell Inc. DELL U2720Q ABC123")
screens.following(), screens.following()
plug(laptop())
desk[0]["enabled"] = False
screens.settle()
check("only the other, and that is unplugged: the laptop is on", now(), {"LVDS-1": ("1366x768", 1, 0, 0)})
check("key with one screen", screens.following()["kind"], "one")
plug(office("DP-1"), dell("DP-2"))      # a PC without a screen of its own
screens.settle()
check("a PC: the key goes round", [screens.following()["kind"] for _ in range(5)], ["mirror", "others", "first", "extend", "mirror"])

# ---- the lid
plug(laptop(), office())
screens.settle()
screens.LID.write_text(json.dumps([desk[0]]))
desk[0]["enabled"] = False
told.clear()
screens.settle()
check("lid closed: the laptop stays off", now()["LVDS-1"], "off")
desk[1]["modes"][0]["current"], desk[1]["modes"][1]["current"] = False, True
screens.keep(screens.look())
check("kept as with the lid open", [s["on"] for s in screens.read_store()["sets"][screens.key_of(screens.look())]["screens"]], [True, True])
check("kanshi hears it later", told, [True])
check("key with the lid closed", screens.following()["kind"], "one")
desk.pop(1)
screens.settle()
check("lid closed and the other unplugged: on", now()["LVDS-1"], ("1366x768", 1, 0, 0))
screens.LID.unlink()

# ---- no usable screen, and Settings that waits for an answer
check("never all off", screens.put([{**s, "on": False} for s in screens.look()]), "no screen would be left")
plug(laptop(), office())
screens.settle()
desk[0]["enabled"] = False
screens.TRIAL.write_text(json.dumps({"pid": os.getpid(), "key": screens.key_of(screens.look())}))
screens.settle()
check("Settings tries something: left alone", now()["LVDS-1"], "off")
screens.TRIAL.write_text(json.dumps({"pid": 99999999, "key": screens.key_of(screens.look())}))
screens.settle()
check("Settings is gone: back", now()["LVDS-1"], ("1366x768", 1, 0, 0))
screens.STORE.write_text("nonsense")
screens.settle()
check("a broken file", len(screens.read_store()["sets"]), 1)

# ---- what was kept until 1.15, by connector
screens.STORE.write_text(json.dumps({
    "HDMI-A-1,LVDS-1": [{"name": "LVDS-1", "virtual": False, "mode": "1366x768@60.000", "scale": 1.0, "transform": "normal", "x": 0, "y": 1440},
                        {"name": "HDMI-A-1", "virtual": False, "mode": "2560x1440@60.000", "scale": 1.0, "transform": "normal", "x": 0, "y": 0}],
    "NOOP-1": [{"name": "NOOP-1", "virtual": True, "mode": "1280x720", "scale": 1.0, "transform": "normal", "x": 0, "y": 0}]}))
plug(laptop(), dell())
screens.settle()
check("what was set before stays", now(), {"LVDS-1": ("1366x768", 1, 0, 1440), "HDMI-A-1": ("2560x1440", 1, 0, 0)})
text = screens.KANSHI.read_text()
check("the size for VNC too", 'output "NOOP-1" enable mode --custom 1280x720 position' in text, True)
check("each set once", text.count("profile {"), 2)
plug({**monitor("NOOP-1", None, None, None, [(1600, 900)], (0, 0))})
before = screens.STORE.read_text()
screens.settle()
check("without a monitor nothing is kept", screens.STORE.read_text(), before)

screens.KANSHI.write_text("profile mine {\n  output HDMI-A-1 scale 3\n}\n")
plug(laptop(), office("DP-9"))
desk[1]["scale"] = 3.0
screens.settle()
check("settings of kanshi written by hand stay", (now()["DP-9"][1], "profile mine" in screens.KANSHI.read_text()), (3, True))
screens.KANSHI.unlink()

# ---- the login screen
plug(laptop(), dell())
screens.login()
check("login: side by side and sharp", now(), {"LVDS-1": ("1366x768", 1, 0, 0), "HDMI-A-1": ("3840x2160", 1.5, 1366, 0)})
screens.lid_closed = lambda: True
screens.login()
check("login with the lid closed", now(), {"LVDS-1": "off", "HDMI-A-1": ("3840x2160", 1.5, 0, 0)})
plug(laptop())
desk[0]["enabled"] = False
screens.login()
check("and that one unplugged", now(), {"LVDS-1": ("1366x768", 1, 0, 0)})
print("All good." if not bad else "Something is wrong.")
sys.exit(bad)
