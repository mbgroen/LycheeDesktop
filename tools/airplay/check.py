"""The computer in tools/airplay-titles-test.sh: PipeWire 1.4.2, the AirPlay helper with rules as
session/lychee-airplay writes them, and the relay. `check.py <part> [seconds]`; see that script."""

import json
import os
import subprocess
import sys
import threading
import time
from pathlib import Path

part, seconds = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 20
direct = part.startswith("direct") or part.startswith("rehearse")      # without the relay, to compare
OUT, NOW = Path("/out"), Path("/tmp/now.json")
SPEAKER, PORT = os.environ["SPEAKER"], 5000
os.environ.update(XDG_RUNTIME_DIR="/tmp/run", HOME="/tmp/home")
PASSWORD = "geheim 1" if part == "password" else None
bad = 0
kids = {}


def ok(what, good, more=""):
    global bad
    bad += not good
    print(("ok   " if good else "FAIL ") + what + (f": {more}" if more != "" else ""), flush=True)


def start(name, *command, **more):
    kids[name] = subprocess.Popen(command, stdout=open(OUT / f"{name}.log", "a"), stderr=subprocess.STDOUT, **more)
    return kids[name]


def news(kind=None, since=0.0):
    out = []
    for line in (OUT / "speaker.jsonl").read_text().splitlines():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if e["t"] >= since and kind in (None, e["is"]):
            out.append(e)
    return out


def wait(what, seconds=20):
    end = time.time() + seconds
    while time.time() < end:
        if r := what():
            return r
        time.sleep(0.2)
    return None


stood_still = []


def watch():
    """Notes when the whole test computer stood still a moment (Docker on a busy Mac)."""
    os.sched_setscheduler(0, os.SCHED_FIFO, os.sched_param(80))      # this thread only
    while True:
        before = time.time()
        time.sleep(0.005)
        if (late := time.time() - before - 0.005) > 0.02:
            stood_still.append((before, late))
            with open(OUT / "stood-still.txt", "a") as f:
                f.write(f"{before:.2f} {late * 1000:.0f} ms\n")


def told(kind, text, since=0.0, seconds=10):
    return bool(wait(lambda: any(e["text"] == text for e in news(kind, since)), seconds))


def play_now(**now):
    NOW.with_suffix(".new").write_text(json.dumps(now))
    NOW.with_suffix(".new").rename(NOW)


def relay():
    start("relay", "python3", "-B", "/src/tools/airplay/relay.py", "7100", SPEAKER, str(PORT), str(NOW),
          *([PASSWORD] if PASSWORD else []))


def node():
    nodes = json.loads(subprocess.run(["pw-dump"], capture_output=True, text=True).stdout or "[]")
    for n in nodes:
        name = n.get("info", {}).get("props", {}).get("node.name", "") if n["type"].endswith("Node") else ""
        if name.startswith("raop_sink."):
            return name, n["id"]
    return None


SOUND = """
import sys, numpy as np
n = 0
while True:
    a = 2 * np.pi * 441 * np.arange(n, n + 4800) / 48000
    sys.stdout.buffer.write((np.stack([np.sin(a), np.cos(a)], 1) * 16000).astype('<i2').tobytes())
    n = (n + 4800) % 48000
"""


def play():
    # From a file, so a busy computer has nothing to make; an hour comes through a pipe
    make = f'python3 -c "$SOUND" | head -c {192000 * (seconds + 40)} > /tmp/sound.raw; exec' if not part.endswith("long") and seconds < 300 \
        else 'python3 -c "$SOUND" |'
    kids["play"] = subprocess.Popen(f"{make} pw-cat -p --raw --format s16 --rate 48000 --channels 2 --target {node()[0]} "
                                    + ("- < /tmp/sound.raw" if "exec" in make else "-"), shell=True,
                                    env={**os.environ, "SOUND": SOUND},
                                    start_new_session=True, stdout=open(OUT / "play.log", "a"), stderr=subprocess.STDOUT)


def stop_playing():
    os.killpg(kids["play"].pid, 15)
    kids["play"].wait()


def heard(since, skip=0):
    return [e for e in news("heard", since) if e["frames"]][skip:]


WRAP = 2 ** 20 / 44100


def missing(since):
    """(gaps, those of PipeWire). PipeWire 1.4.2 itself spoils one packet each time its buffer is
    full, every 23.8 s, without the relay too (repaired in PipeWire in September 2026, merge request
    2984): those come at that rhythm, and are not the relay's."""
    begin = max([e["t"] for e in news("pbeg") if e["t"] <= time.time()] or [0])
    t = [e["t"] for e in news("jump", max(since, begin))]
    own = max(([x for x in t if abs((x - y + WRAP / 2) % WRAP - WRAP / 2) < 0.4] for y in t), key=len, default=[])
    own = [x for i, x in enumerate(own) if not i or x - own[i - 1] > 1]
    return len(t) - len(own), len(own)


def even(what, seconds, since):
    """Nothing missing in the sound for so many seconds, after the first moments."""
    first = wait(lambda: heard(since))
    ok(f"{what}: sound arrives", bool(first), f"after {first[0]['t'] - since:.1f} s" if first else "")
    if not first:
        return
    begin = time.time() + 3
    time.sleep(seconds + 3)
    e = news("heard", begin)
    (jumps, own), silent = missing(begin), sum(x["silent"] for x in e)
    rate = sum(x["frames"] for x in e[1:]) / (e[-1]["t"] - e[0]["t"]) if len(e) > 1 else 0
    ok(f"{what}: {seconds} s without a gap", len(e) > seconds * 0.8 and jumps == 0 and silent == 0,
       f"{jumps} gaps ({own} of PipeWire itself), {silent} silent, {sum(x['one'] for x in e)} times one sample, {rate:.0f} frames a second")


def helper():
    rule = {"raop.password": PASSWORD} if PASSWORD else {}
    if not direct:
        rule |= {"raop.ip": "127.0.0.1", "raop.port": "7100",
                 "node.name": f"raop_sink.speaker.local.{SPEAKER}.{PORT}"}
    props = " ".join(f"{k} = {json.dumps(v)}" for k, v in {**rule, "raop.encryption.type": "auth_setup" if part.endswith("auth") else "none"}.items())
    rules = '{ matches = [ { raop.ip = "%s" } ] actions = { create-stream = { %s } } }' % (SPEAKER, props)
    text = Path("/src/session/pipewire-airplay.conf").read_text().replace(
        "{ name = libpipewire-module-raop-discover }",
        "{ name = libpipewire-module-raop-discover args = { stream.rules = [ %s ] } }" % rules)
    Path("/tmp/airplay.conf").write_text(text.replace("log.level = 1", "log.level = 3"))
    start("helper", "pipewire", "-c", "/tmp/airplay.conf")


def rehearse():
    """move.py, with something that follows the chosen speaker as Music does (looks every 2 seconds)."""
    def chosen():
        t = subprocess.run(["pw-metadata", "0", "default.configured.audio.sink"], capture_output=True, text=True).stdout
        return t.split('"name":')[1].split('"')[1] if '"name":' in t else None

    def music():
        plays, sound = None, None
        while True:
            if (n := chosen()) and n != plays:
                if sound:
                    sound.kill()
                plays = n
                sound = kids["music"] = subprocess.Popen(["pw-cat", "-p", "--raw", "--format", "s16", "--rate", "48000", "--channels", "2",
                                                          "--target", n, "-"], stdin=open("/tmp/sound.raw"))
            time.sleep(2)

    subprocess.run(["sh", "-c", f'python3 -c "$SOUND" 2>/dev/null | head -c {192000 * 90} > /tmp/sound.raw'], env={**os.environ, "SOUND": SOUND})
    subprocess.run(["wpctl", "set-default", str(node()[1])])
    threading.Thread(target=music, daemon=True).start()
    ok("it plays the normal way", bool(wait(lambda: heard(0))))
    time.sleep(4)
    move = subprocess.Popen(["python3", "-B", "/src/tools/airplay/move.py", SPEAKER, "20"],
                            env={**os.environ, "TITLES": str(NOW), "ENCRYPTION": "none"})
    time.sleep(16)
    play_now(title="The next one", artist="Someone")
    if part == "rehearse-broken":        # ended halfway, as when the connection is lost
        time.sleep(2)
        move.send_signal(1)
    move.wait()
    starts = [e["t"] for e in news("pbeg")]
    ends = [e["t"] for e in news("pend")]
    ok("normal, relay, normal", len(starts) == 3, len(starts))
    if len(starts) == 3:
        h = [e["t"] for e in heard(0)]
        quiet = [round(min(x for x in h if x > s) - max(x for x in h if x < s), 1) for s in starts[1:]]
        ok("the sound drops shortly", max(quiet) < 12, f"{quiet} s")
        # shairport-sync tells one of its own at every start; PipeWire's comes on top of that
        v = [sum(a <= e["t"] < b for e in news("pvol")) for a, b in zip(starts, starts[1:] + [time.time()])]
        ok("the relay told no volume", v[1] == v[0] - 1 == v[2] - 1, v)
        t = [e["text"] for e in news("minm")]
        ok("the titles", t == ["Dream Ünïted 夢", "The next one"], t)
        ok("it plays the normal way again", heard(0)[-1]["t"] > time.time() - 3)
    ok("nothing of it left running", subprocess.run(["pgrep", "-f", "relay.py|trial.conf"], stdout=subprocess.DEVNULL).returncode == 1)


def main():
    subprocess.run("mkdir -p /run/dbus /tmp/home; mkdir -pm 700 /tmp/run; dbus-daemon --system; avahi-daemon -D >/dev/null 2>&1",
                   shell=True)
    os.environ["DBUS_SESSION_BUS_ADDRESS"] = subprocess.run(
        ["dbus-daemon", "--session", "--fork", "--print-address"], capture_output=True, text=True).stdout.strip()
    start("pipewire", "pipewire")
    wait(lambda: Path("/tmp/run/pipewire-0").exists())
    time.sleep(0.5)
    start("wireplumber", "wireplumber")
    play_now(title="Dream Ünïted 夢", artist="Zoë & the Test", album="Radio Pretend", position=30, duration=200)
    if not direct:
        relay()
    helper()
    found = wait(node)
    ok("the speaker is found", bool(found), found[0] if found else "")
    if not found:
        return
    # WirePlumber must know the speaker too, or the first sound goes nowhere
    ok("WirePlumber knows it", bool(wait(lambda: "Speaker" in subprocess.run(["wpctl", "status"], capture_output=True, text=True).stdout)))
    time.sleep(2)
    if part.startswith("rehearse"):
        return rehearse()
    if part.endswith("busy"):
        for n in range(4):
            start(f"burn{n}", "python3", "-c", "while True: pass")
    since = time.time()
    play()
    even("playing", seconds, since)

    if part in ("titles", "password", "busy", "long", "auth"):
        ok("title, with special letters", told("minm", "Dream Ünïted 夢"))
        ok("artist", told("asar", "Zoë & the Test"))
        ok("album", told("asal", "Radio Pretend"))
        p = [e["text"].split("/") for e in news("prgr")]
        good = [x for x in p if x != ["0", "0", "0"]]
        a, b, c = map(int, good[0]) if good else (0, 0, 0)
        ok("progress 30 s of 200", abs(((b - a) & 0xFFFFFFFF) / 44100 - 30) < 0.1 and abs(((c - a) & 0xFFFFFFFF) / 44100 - 200) < 0.1)

    if part == "titles":
        since = time.time()
        for n in range(10):
            play_now(title=f"Song {n}", artist="Someone")
            time.sleep(1.5)
        time.sleep(3)
        ok("ten titles in a row, all told", [e["text"] for e in news("minm", since)] == [f"Song {n}" for n in range(10)])
        ok("no gap in the sound meanwhile", missing(since)[0] == 0 and not sum(e["silent"] for e in news("heard", since)))
        since = time.time()
        for v in ("0.3", "0.6", "0.5"):
            subprocess.run(["wpctl", "set-volume", str(node()[1]), v])
            time.sleep(0.7)
        v = [e["text"].split(",")[0] for e in news("pvol", since)]
        ok("the volume reaches the speaker", len(set(v)) == 3, " ".join(v))
        stop_playing()
        time.sleep(9)
        since = time.time()
        play_now(title="After the pause", artist="Someone")
        play()
        even("after a pause", 8, since)
        ok("the new title is told", told("minm", "After the pause", since))

    if part == "auth":
        ok("auth-setup and feedback go through the relay", all(x in (OUT / "relay.log").read_text() for x in ("/auth-setup 200", "/feedback 200")))
        wrong = [e["text"] for e in news("wrong")]
        ok("every request belongs to the session, numbered on", not wrong, " ".join(wrong)[:300])
        since = time.time()
        play_now(title="Between the feedback", artist="Someone")
        ok("a title in between them", told("minm", "Between the feedback", since))

    if part == "password":
        ok("the relay asked with the password", "401" in (OUT / "relay.log").read_text())

    if part.endswith("-gone"):
        print("     (gone…)", flush=True)
        if part == "relay-gone":
            kids["relay"].kill()
            kids["relay"].wait()
        else:
            Path("/out/kill").touch()
            wait(lambda: not Path("/out/kill").exists())
        time.sleep(4)
        ok("the desktop's own sound still works", subprocess.run(["wpctl", "status"], capture_output=True, timeout=5).returncode == 0)
        ok("the helper still runs", kids["helper"].poll() is None)
        stop_playing()
        if part == "relay-gone":
            relay()
        else:
            Path("/out/start").touch()
            wait(lambda: not Path("/out/start").exists())
        time.sleep(8)
        back = wait(node)
        ok("the speaker is in the list again", bool(back))
        if back:
            since = time.time()
            play()
            even("playing again", 6, since)

    if not direct:
        cpu = sum(map(int, Path(f"/proc/{kids['relay'].pid}/stat").read_text().split()[13:15])) / os.sysconf("SC_CLK_TCK")
        rss = next(l for l in Path(f"/proc/{kids['relay'].pid}/status").read_text().splitlines() if l.startswith("VmRSS"))
        print(f"     relay: {cpu:.1f} s of processor time, {int(rss.split()[1]) // 1024} MB", flush=True)


threading.Thread(target=watch, daemon=True).start()
try:
    main()
finally:
    for k in kids.values():
        k.poll() is None and k.kill()
if stood_still:
    print(f"note: Docker stood still {len(stood_still)} times, at most {max(x[1] for x in stood_still) * 1000:.0f} ms: a gap can come from that")
print("GOOD" if not bad else f"{bad} FAILED")
sys.exit(bool(bad))
