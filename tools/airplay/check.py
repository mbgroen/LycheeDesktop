"""The Pi in tools/airplay-titles-test.sh: PipeWire 1.4.2, session/lychee-airplay, and a pretend
program that tells what it plays (MPRIS). `check.py <part> [seconds]`; see that script."""

import json
import os
import subprocess
import sys
import threading
import time
from pathlib import Path

part, seconds = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 20
direct = part.startswith("direct")      # a speaker that takes no titles: PipeWire plays to it itself
OUT, NOW = Path("/out"), Path("/tmp/now.json")
PLAYER = str(Path(__file__).with_name("player.py"))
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


def slow():
    subprocess.run(["sh", "-c", f'python3 -c "$SOUND" 2>/dev/null | head -c {192000 * (seconds + 40)} > /tmp/sound.raw'], env={**os.environ, "SOUND": SOUND})
    kids["play"] = subprocess.Popen(f"(sleep 4; cat /tmp/sound.raw) | exec pacat -p -d {node()[0]} --raw --format=s16le --rate=48000 --channels=2",
                                    shell=True, start_new_session=True, stdout=open(OUT / "play.log", "a"), stderr=subprocess.STDOUT)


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
    """The real one, a copy: PipeWire 1.4.2 cannot do the encryption shairport-sync asks for (RSA, with
    today's OpenSSL), so that is turned off, except for the strict receiver."""
    subprocess.run("mkdir -p /tmp/session /tmp/home/.config/lychee; cp /src/session/*airplay* /tmp/session", shell=True)
    if not part.endswith(("auth", "race", "volume", "stubborn", "yamaha", "switch", "switch-late")):
        p = Path("/tmp/session/lychee-airplay")
        p.write_text(p.read_text().replace("create-stream = { ", "create-stream = { raop.encryption.type = none "))
    if part in ("direct", "direct-slow", "direct-busy", "direct-speaker-gone"):
        # shairport-sync always says it takes titles; "direct-auth" does not say so
        Path("/tmp/session/lychee_airplay_titles.py").unlink()
    if PASSWORD:
        Path("/tmp/home/.config/lychee/airplay-passwords").write_text(json.dumps({"speaker.local": PASSWORD}))
    path = os.environ["PATH"]
    if part == "switch-late":       # as on a Pi: PipeWire is not there again at once
        Path("/tmp/slower").mkdir(exist_ok=True)
        Path("/tmp/slower/pipewire").write_text('#!/bin/sh\nsleep 1\nexec /usr/bin/pipewire "$@"\n')
        Path("/tmp/slower/pipewire").chmod(0o755)
        path = "/tmp/slower:" + path
    start("helper", "python3", "/tmp/session/lychee-airplay", env={**os.environ, "PATH": path, "LYCHEE_AIRPLAY_LOG": "1"})


def helper_log():
    return (OUT / "helper.log").read_text()


def level():
    """The volume of the speaker in PipeWire, as on the slider: what everything shows. None: not known."""
    for n in json.loads(subprocess.run(["pw-dump"], capture_output=True, text=True).stdout or "[]"):
        info = n.get("info") or {}
        if str((info.get("props") or {}).get("node.name")).startswith("raop_sink."):
            v = next((p["channelVolumes"] for p in info["params"].get("Props", []) if "channelVolumes" in p), [])
            return round((sum(v) / len(v)) ** (1 / 3), 2) if v else None
    return None


def is_at(what, wanted, seconds=8):
    ok(what, bool(wait(lambda: level() is not None and abs(level() - wanted) < 0.02, seconds)), level())


def db(since=0.0):
    return [round(e["db"], 1) for e in news("volume", since)]


def knob(value):
    Path("/out/knob.new").write_text(str(value))
    Path("/out/knob.new").rename("/out/knob")


def choose(v):
    subprocess.run(["wpctl", "set-volume", str(node()[1]), str(v)])


def yamaha():
    """The knob of a Yamaha is followed both ways at once, and never worked against."""
    knob(20)                     # softer than the 30% of the Pi
    play()
    is_at("it starts at 20 of 161, softer than the Pi: that stays", 20 / 121)
    ok("and it is sent no volume", not db(), db())
    for units in (29, 12, 25):
        since = time.time()
        knob(units)
        is_at(f"the knob to {units}", units / 121, 4)
        time.sleep(2)
        ok("and nothing is sent back", not db(since), db(since))
    since = time.time()
    choose(0.19)                 # the complaint: a bit softer on the Pi made it louder first
    time.sleep(3)
    ok("a bit softer on the Pi: at once softer", bool(db(since)) and max(db(since)) <= 30 * 25 / 121 - 30, db(since))
    is_at("and the slider stays there", 0.19, 1)
    for units in range(20, 30):  # while the knob keeps turning
        knob(units)
        time.sleep(0.3)
    since = time.time()
    is_at("a knob that keeps turning", 29 / 121, 4)
    time.sleep(2)
    ok("is not worked against", not db(since), db(since))
    knob(150)
    is_at("louder than AirPlay goes: the slider is full", 1.0, 4)
    choose(0.1)
    time.sleep(3)
    stop_playing()
    time.sleep(8)
    knob(30)
    since = time.time()
    play()
    ok("playing again, with the Yamaha louder than the Pi: the softest wins", bool(wait(lambda: db(since))) and abs(db(since)[0] + 27) < 0.2, db(since))
    ok("without titles, which it did not ask for", not news("minm"))


def volumes():
    """Never louder than what the slider says, and the slider says what the speaker does."""
    ok("before it plays, no volume is shown", level() is None, level())
    play()
    ok("the first volume it is sent is that 30%", bool(wait(lambda: db())) and abs(db()[0] + 21) < 0.2, db())
    is_at("and the slider shows that", 0.3)
    time.sleep(5)
    if part == "stubborn":       # says "full" whatever it is sent: that must never be believed
        for v in (0.5, 0.4, 1.0, 0.6, 0.2):
            choose(v)
            time.sleep(5)
            is_at(f"it says 100%, and {v:.0%} stays", v, 1)
        ok("it was sent only what was chosen", db() == [-21.0, -15.0, -18.0, 0.0, -12.0, -24.0], db())
        return
    if part == "direct-volume":
        choose(0.5)
        ok("another volume reaches it", bool(wait(lambda: db()[-1] == -15.0)), db())
        return
    knob(-25.5)                  # at first only softer is believed
    is_at("the knob on the speaker turned down: 15%", 0.15)
    since = time.time()
    choose(0.14)
    ok("a bit down from there makes it softer, not louder", bool(wait(lambda: db(since))) and max(db(since)) <= -25.5, db(since))
    time.sleep(5)
    for v in (0.4, 0.6):
        choose(v)
        time.sleep(5)
        is_at(f"{v:.0%} chosen", v, 1)
    knob(-6)                     # it was seen to follow, so louder is believed too
    is_at("the knob on the speaker turned up: 80%", 0.8)
    choose(0.35)
    time.sleep(4)
    stop_playing()
    time.sleep(8)
    since = time.time()
    play()
    ok("playing again: the same volume", bool(wait(lambda: db(since))) and abs(db(since)[0] + 19.5) < 0.2, db(since))
    stop_playing()
    for _ in range(2):           # twice without playing: WirePlumber alone forgets it then
        kids["helper"].terminate()
        kids["helper"].wait()
        wait(lambda: node() is None)
        helper()
        wait(node, 40)
        time.sleep(3)
    since = time.time()
    play()
    ok("after the desktop started again twice: still 35%", bool(wait(lambda: db(since))) and abs(db(since)[0] + 19.5) < 0.2, db(since))
    is_at("and the slider shows it", 0.35)
    ok("nothing is left behind by the helper", int(subprocess.run("pgrep -cf 'pw-dump --monito[r]'", shell=True, capture_output=True, text=True).stdout) == 1)


def main():
    subprocess.run("mkdir -p /run/dbus /tmp/home; mkdir -pm 700 /tmp/run; dbus-daemon --system; avahi-daemon -D >/dev/null 2>&1",
                   shell=True)
    os.environ["DBUS_SESSION_BUS_ADDRESS"] = subprocess.run(
        ["dbus-daemon", "--session", "--fork", "--print-address"], capture_output=True, text=True).stdout.strip()
    start("pipewire", "pipewire")
    wait(lambda: Path("/tmp/run/pipewire-0").exists())
    time.sleep(0.5)
    start("wireplumber", "wireplumber")
    if part.endswith("slow"):
        start("pulse", "pipewire-pulse")
    play_now(title="Dream Ünïted 夢", artist="Zoë & the Test", album="Radio Pretend", position=30, duration=200)
    if part != "late":
        start("player", "python3", "-B", PLAYER, "one", str(NOW))
    began = time.time()
    helper()
    found = wait(node, 40)
    ok("the speaker is found, under its own address", bool(found) and (found[0] == f"raop_sink.speaker.local.{SPEAKER}.{PORT}" or part == "switch"), found and found[0])
    if not found:
        return
    # WirePlumber must know the speaker too, or the first sound goes nowhere
    ok("WirePlumber knows it", bool(wait(lambda: "Speaker" in subprocess.run(["wpctl", "status"], capture_output=True, text=True).stdout)))
    time.sleep(2)
    if part.endswith("busy"):
        for n in range(4):
            start(f"burn{n}", "python3", "-c", "while True: pass")
    if part == "late":       # it turned up after the helper started
        ok("PipeWire starts again for it", bool(wait(lambda: '"raop.ip": "127.0.0.1"' in Path("/tmp/run/lychee-airplay.conf").read_text()
                                                    or "raop.ip = " in Path("/tmp/run/lychee-airplay.conf").read_text(), 20)))
        wait(lambda: node() is None, 3)
        wait(node)
        time.sleep(3)
        start("player", "python3", "-B", PLAYER, "one", str(NOW))      # PipeWire does not start again while something says it plays
        began = time.time()
    if part.startswith("switch"):
        start("pulse", "pipewire-pulse")
        time.sleep(2)
        global bad
        bad += subprocess.run(["python3", "-B", "/src/tools/airplay/switch.py", part], stderr=open(OUT / "music.log", "w")).returncode != 0
        return
    if part.endswith(("volume", "stubborn", "yamaha")):
        yamaha() if part == "yamaha" else volumes()
        wrong = [e["text"] for e in news("wrong")]
        ok("every request belongs to the session, numbered on", not wrong, " ".join(wrong)[:300])
        return
    if part.endswith("race"):    # the sound stops while the speaker makes itself ready (it takes 2 s), and comes back
        play()
        wait(lambda: news("setup"))
        time.sleep(0.5)
        stop_playing()
        time.sleep(2.5)
    since = time.time()
    if part.endswith("slow"):    # a station that buffers first: the output is open, and no sound yet
        slow()
    else:
        play()
    even("playing", seconds, since)

    if part in ("titles", "password", "busy", "long", "auth", "late", "race"):
        ok("title, with special letters", told("minm", "Dream Ünïted 夢"))
        ok("artist", told("asar", "Zoë & the Test"))
        ok("album", told("asal", "Radio Pretend"))
        p = [e["text"].split("/") for e in news("prgr")]
        good = [x for x in p if x != ["0", "0", "0"]]
        good_at = next((e["t"] for e in news("prgr") if e["text"] != "0/0/0"), 0)
        a, b, c = map(int, good[0]) if good else (0, 0, 0)
        at = ((b - a) & 0xFFFFFFFF) / 44100 - (good_at - began)
        ok("progress: it began at 30 s of 200", abs(at - 30) < 1.5 and abs(((c - a) & 0xFFFFFFFF) / 44100 - 200) < 0.1)

    if part == "titles":
        since = time.time()
        for n in range(10):
            play_now(title=f"Song {n}", artist="Someone", position=5, duration=100)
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
        since = time.time()
        play_now(title="A station", artist="Someone")
        time.sleep(2)
        ok("from a song to a station: no more progress", [e["text"] for e in news("prgr", since)][-1:] == ["0/0/0"])
        now2 = Path("/tmp/now2.json")
        now2.write_text(json.dumps({"title": "A video", "artist": ""}))
        start("player2", "python3", "-B", PLAYER, "two", str(now2))
        ok("another program that starts later", told("minm", "A video", since))
        since2 = time.time()
        kids["player2"].kill()
        ok("and the first one again when that ends", told("minm", "A station", since2))
        play_now(title="A\nB\u0007" + "x" * 3000, artist="")
        ok("strange and long titles", bool(wait(lambda: any(e["text"].startswith("A B") and len(e["text"]) <= 500 for e in news("minm", since)))))
        stop_playing()
        time.sleep(9)
        since = time.time()
        play_now(title="After the pause", artist="Someone")
        play()
        even("after a pause", 8, since)
        ok("the new title is told", told("minm", "After the pause", since))

    if part == "auth":
        ok("auth-setup and feedback go through the relay", all(x in helper_log() for x in ("/auth-setup 200", "/feedback 200")))
        wrong = [e["text"] for e in news("wrong")]
        ok("every request belongs to the session, numbered on", not wrong, " ".join(wrong)[:300])
        since = time.time()
        play_now(title="Between the feedback", artist="Someone")
        ok("a title in between them", told("minm", "Between the feedback", since))

    if part.endswith("race"):
        ok("the helper noticed that it was not told to start", "trying again" in helper_log())

    if part == "password":
        ok("it asked with the password", "401" in helper_log())

    if part.endswith("-gone"):
        print("     (gone…)", flush=True)
        Path("/out/kill").touch()
        wait(lambda: not Path("/out/kill").exists())
        time.sleep(4)
        ok("the desktop's own sound still works", subprocess.run(["wpctl", "status"], capture_output=True, timeout=5).returncode == 0)
        ok("the helper still runs", kids["helper"].poll() is None)
        stop_playing()
        Path("/out/start").touch()
        wait(lambda: not Path("/out/start").exists())
        time.sleep(8)
        back = wait(node)
        ok("the speaker is in the list again", bool(back))
        if back:
            since = time.time()
            play()
            even("playing again", 6, since)

    if direct:
        ok("it plays without our relay", "PipeWire closed" not in helper_log() and "ANNOUNCE" not in helper_log())
    else:
        ok("it plays through our relay", "RECORD 200" in helper_log())
        cpu = sum(map(int, Path(f"/proc/{kids['helper'].pid}/stat").read_text().split()[13:15])) / os.sysconf("SC_CLK_TCK")
        rss = next(l for l in Path(f"/proc/{kids['helper'].pid}/status").read_text().splitlines() if l.startswith("VmRSS"))
        print(f"     helper: {cpu:.1f} s of processor time, {int(rss.split()[1]) // 1024} MB", flush=True)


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
