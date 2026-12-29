#!/usr/bin/env python3
"""The relay on a real receiver, with what Music plays on it now, on the Pi (backlog item 54).

    move.py <receiver's address> [seconds]

Music is not stopped: it follows the chosen speaker. This chooses a speaker of its own ("Trial") that
plays through the relay on the same receiver, for so many seconds, and then chooses the receiver
itself again. The relay passes no volume on, so the receiver keeps the volume it has. When something
goes wrong, or this is ended, it goes back at once. Nothing is installed; what it starts, it ends."""

import json
import os
import signal
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
HOST, SECONDS = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 180
API = f"http://{HOST}/YamahaExtendedControl/v1/"
TITLES = os.environ.get("TITLES")            # for the rehearsal: a file instead of Music
began = time.time()
kids = []


def say(*what):
    print(f"{time.time() - began:6.1f}", *what, flush=True)


def out(*command):
    return subprocess.run(command, capture_output=True, text=True, timeout=5).stdout


def yamaha(what):
    """What the receiver says of itself, or {} (another make, or no answer)."""
    try:
        with urllib.request.urlopen(API + what, timeout=2) as r:
            return json.load(r)
    except (OSError, ValueError):
        return {}


def nodes():
    """(id, name, state) of every output."""
    found = []
    for n in json.loads(out("pw-dump") or "[]"):
        info = n.get("info") or {}
        p = info.get("props") or {}
        if p.get("media.class") == "Audio/Sink":
            found.append((n["id"], str(p.get("node.name")), info.get("state")))
    return found


def normal():
    return next((n for n in nodes() if n[1].startswith("raop_sink.") and f".{HOST}." in n[1]), None)


def trial():
    return next((n for n in nodes() if n[1] == "lychee_trial"), None)


def wait(what, seconds):
    end = time.time() + seconds
    while time.time() < end:
        if r := what():
            return r
        time.sleep(0.1)
    return None


def playing():
    """Title and artist, from Music (MPRIS)."""
    if TITLES:
        return json.loads(Path(TITLES).read_text())
    try:
        m = json.loads(out("busctl", "--user", "--json=short", "get-property", "org.mpris.MediaPlayer2.lychee_music",
                           "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Metadata"))["data"]
    except (ValueError, KeyError):
        return None
    if "xesam:title" not in m:
        return None
    return {"title": m["xesam:title"]["data"], "artist": ", ".join(m.get("xesam:artist", {}).get("data", []))}


def tell(folder, last):
    now = playing()
    if now and now != last:
        (folder / "new.json").write_text(json.dumps(now))
        (folder / "new.json").rename(folder / "now.json")
        say("Music plays:", now["title"], "/", now["artist"])
    return now or last


def go_back(folder, volume):
    say("back to the normal way")
    (folder / "go").unlink(missing_ok=True)          # the relay lets the receiver go
    time.sleep(0.3)
    n = normal()
    if n is None:
        say("the normal speaker is not there: waiting for it")
        n = wait(normal, 15)
    if n is None:
        say("STILL NOT THERE: choose the receiver in Music by hand")
        return
    subprocess.run(["wpctl", "set-default", str(n[0])], timeout=5)
    # PipeWire sends its own volume at the start. The sound comes two seconds later: time to
    # put back what the receiver had
    end, plays, again = time.time() + 20, False, time.time() + 6
    while time.time() < end:
        if volume is not None and (v := yamaha("main/getStatus").get("volume")) is not None and v > volume:
            say(f"the receiver went to volume {v}: back to {volume}")
            yamaha(f"main/setVolume?volume={volume}")
        # The output runs also when nothing reaches the receiver (that happened on the Yamaha):
        # only the receiver knows. One that says nothing of itself: the output must do
        runs = (normal() or (0, 0, ""))[2] == "running"
        hears = yamaha("netusb/getPlayInfo").get("playback")
        if not plays and runs and hears in ("play", None):
            plays = True
            say("Music plays the normal way again")
        elif not plays and runs and time.time() > again:
            say("the receiver hears nothing: connecting again")
            subprocess.run(["pw-cli", "send-command", str(normal()[0]), "Suspend", "{}"], stdout=subprocess.DEVNULL, timeout=5)
            again = time.time() + 6
        time.sleep(0.15)
    if not plays:
        say("MUSIC DOES NOT PLAY AGAIN: press play in Music")
    say("receiver:", {k: v for k, v in yamaha("main/getStatus").items() if k in ("power", "volume", "input")})


def main(folder):
    was = normal()
    if was is None or was[2] != "running":
        say("Music does not play on this receiver now: nothing done")
        return 2
    last = tell(folder, None)
    say("receiver before:", {k: v for k, v in yamaha("netusb/getPlayInfo").items() if k in ("input", "playback", "artist", "track")})
    kids.append(subprocess.Popen([sys.executable, "-B", str(HERE / "relay.py"), "7199", HOST, was[1].rsplit(".", 1)[1],
                                  str(folder / "now.json")], stderr=open(folder / "relay.log", "w"),
                                 env={**os.environ, "GO": str(folder / "go"), "KEEP_VOLUME": "1"}))
    conf = folder / "trial.conf"
    conf.write_text("""context.properties = { log.level = 1 }
context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert  support.* = support/libspa-support }
context.modules = [
    { name = libpipewire-module-rt flags = [ ifexists nofail ] }
    { name = libpipewire-module-protocol-native }
    { name = libpipewire-module-client-node }
    { name = libpipewire-module-adapter }
    { name = libpipewire-module-raop-sink args = {
        raop.ip = "127.0.0.1" raop.port = 7199 raop.name = "Trial" raop.hostname = "trial.local"
        raop.transport = udp raop.encryption.type = "%s" raop.audio.codec = PCM
        stream.props = { node.name = "lychee_trial" node.description = "Trial with titles"
                         priority.session = 1 priority.driver = 1 } } }
]
""" % os.environ.get("ENCRYPTION", "auth_setup"))
    kids.append(subprocess.Popen(["pipewire", "-c", str(conf)]))
    mine = wait(trial, 10)
    if mine is None:
        say("the trial speaker did not come: nothing changed")
        return 1
    time.sleep(1.5)                                  # WirePlumber and Music must have seen it
    volume = yamaha("main/getStatus").get("volume")
    log = lambda: (folder / "relay.log").read_text()
    code = 1
    try:
        say("switching: the sound drops a few seconds; volume of the receiver", volume)
        subprocess.run(["wpctl", "set-default", str(mine[0])], timeout=5)
        if not wait(lambda: (trial() or (0, 0, ""))[2] == "running", 10):
            say("Music did not move along")
            return 1
        if n := normal():
            subprocess.run(["pw-cli", "send-command", str(n[0]), "Suspend", "{}"], stdout=subprocess.DEVNULL, timeout=5)
        time.sleep(0.4)
        (folder / "go").touch()
        if not wait(lambda: "RECORD 200" in log(), 10):
            say("the receiver did not start")
            return 1
        say("PLAYS THROUGH THE RELAY: look at the display")
        end, seen = time.time() + SECONDS, None
        while time.time() < end:
            last = tell(folder, last)
            shows = {k: v for k, v in yamaha("netusb/getPlayInfo").items() if k in ("playback", "artist", "track", "album")}
            if shows and shows != seen:
                say("the receiver says it shows:", shows)
                seen = shows
            if "closed packets" in log() or kids[0].poll() is not None:
                say("the connection broke")
                return 1
            time.sleep(1)
        code = 0
    finally:
        now = yamaha("main/getStatus").get("volume")     # turned by hand meanwhile? Then that one
        go_back(folder, now if now is not None else volume)
    return code


def stop(*_a):
    signal.signal(signal.SIGTERM, signal.SIG_IGN), signal.signal(signal.SIGHUP, signal.SIG_IGN)
    raise SystemExit(1)


for s in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
    signal.signal(s, stop)
with tempfile.TemporaryDirectory(prefix="lychee-trial-") as f:
    code = 1
    try:
        code = main(Path(f))
    finally:
        for k in reversed(kids):
            k.terminate()
            try:
                k.wait(4)
            except subprocess.TimeoutExpired:
                k.kill()
        if (r := Path(f) / "relay.log").exists():
            print("--- relay\n" + "\n".join(x for x in r.read_text().splitlines() if "/feedback" not in x)[-2500:])
sys.exit(code)
