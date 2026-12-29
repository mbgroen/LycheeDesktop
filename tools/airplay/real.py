"""On the Pi, for tools/airplay-real-test.sh: does a real Yamaha follow the slider, and the slider its knob?
It plays silence, and never sets the Yamaha louder than LIMIT of 161. `real.py <host-name.local> <helper>`"""

import json
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

host, helper = sys.argv[1:]
LIMIT = 27
SWITCH = Path.home() / ".config/lychee/airplay"
bad = 0


def ok(what, good, more=""):
    global bad
    bad += not good
    print("ok  " if good else "FAIL", what, more, flush=True)


def node():
    for o in json.loads(subprocess.run(["pw-dump"], capture_output=True, text=True).stdout or "[]"):
        i = o.get("info") or {}
        name = str((i.get("props") or {}).get("node.name"))
        if name.startswith(f"raop_sink.{host}."):
            v = next((p["channelVolumes"] for p in i["params"].get("Props", []) if p.get("channelVolumes")), None)
            return name, o["id"], round((sum(v) / len(v)) ** (1 / 3), 3) if v else None
    return None


def control(what):
    return json.loads(urllib.request.urlopen(f"http://{address}/YamahaExtendedControl/v1/main/{what}", timeout=3).read())


def units():
    return control("getStatus")["volume"]


def knob(to):
    assert to <= LIMIT
    control(f"setVolume?volume={to}")


def wait(what, seconds):
    end = time.time() + seconds
    while time.time() < end and not what():
        time.sleep(0.2)
    return bool(what())


found = node()
if not found:
    sys.exit("The speaker is not in the list.")
address = ".".join(found[0].split(".")[-5:-1])
before = units()
print(f"     the Yamaha is at {before}")
SWITCH.write_text("off\n")       # stops the helper of the desktop
kids = []
try:
    ok("the helper of the desktop stopped", wait(lambda: node() is None, 10))
    knob(15)
    kids.append(subprocess.Popen(["python3", "-B", helper], env={**os.environ, "LYCHEE_AIRPLAY_LOG": "1"}, stderr=open("/tmp/lychee-real.log", "w")))
    ok("the new one finds the speaker", wait(node, 30))
    time.sleep(3)
    kids.append(subprocess.Popen(["pw-cat", "-p", "--raw", "--target", node()[0], "/dev/zero"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    loudest, end = 0, time.time() + 8
    while time.time() < end:
        loudest = max(loudest, units())
        time.sleep(0.3)
    ok("it never starts louder than the knob", loudest <= 15, loudest)
    ok("and the slider says what it is", abs((node()[2] or 0) * 121 - units()) < 1.5, (node()[2], units()))
    for to in (24, 10, 20):
        knob(to)
        good = wait(lambda: abs(node()[2] * 121 - to) < 1, 5)
        time.sleep(2)
        ok(f"the knob to {to}: the slider follows, and the knob stays", good and units() == to, (node()[2], units()))
    was = units()
    subprocess.run(["wpctl", "set-volume", str(node()[1]), f"{node()[2] - 0.01:.3f}"])
    loudest, end = 0, time.time() + 3
    while time.time() < end:
        loudest = max(loudest, units())
        time.sleep(0.1)
    ok("one step softer on the Pi: never louder first", loudest <= was and units() < was, (was, loudest, units()))
finally:
    kids.reverse()
    for k in kids:
        k.terminate()
        try:
            k.wait(5)
        except subprocess.TimeoutExpired:       # pw-cat does not always stop when asked
            k.kill()
            k.wait()
    SWITCH.write_text("on\n")
    knob(min(before, LIMIT))
ok("the desktop's own helper is back", wait(node, 30))
print("GOOD" if not bad else f"{bad} FAILED")
