#!/usr/bin/env python3
"""The relay on a real receiver, for a minute: a soft tune with three titles, one after another.

    try.py <receiver's address> [port]

Runs on the Pi next to the installed Lychee, which it leaves alone: an output of its own ("Trial",
marked so Music and the quick panel leave it out, never the default) and a PipeWire client of its own.
It does not start while something plays on that receiver. The volume never goes over -25 dB. Whatever
happens, it stops within two minutes and leaves nothing running."""

import array
import json
import math
import os
import signal
import subprocess
import sys
import tempfile
import time
import wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
HOST, PORT = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "5000"
EACH = 20
TITLES = [("Hello from Lychee", "The Relay"), ("The second title", "Lychee Desktop"), ("Crème brûlée", "Zoë Ünal")]
kids = []


def tune(path, seconds):
    """Soft notes that fade, up and down a chord."""
    rate, notes = 48000, [262, 330, 392, 523, 392, 330]
    bar = array.array("h")
    for f in notes:
        for i in range(rate // 2):
            v = int(6000 * math.exp(-i / rate * 5) * min(1, i / 400) * math.sin(2 * math.pi * f * i / rate))
            bar.extend((v, v))
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(rate)
        for _ in range(seconds // 3 + 1):
            w.writeframes(bar.tobytes())


def output(name=None):
    """The state of our output, or of the installed one of this receiver."""
    for n in json.loads(subprocess.run(["pw-dump"], capture_output=True, text=True, timeout=5).stdout):
        info = n.get("info") or {}
        has = str((info.get("props") or {}).get("node.name"))
        if n["type"].endswith("Node") and (has == name if name else has.startswith("raop_sink.") and f".{HOST}." in has):
            return info.get("state")
    return None


def main(folder):
    if output() == "running":
        print("Something plays on this receiver: nothing done.")
        return 2
    now, conf = folder / "now.json", folder / "trial.conf"

    def tell(n):
        new = folder / "new.json"
        new.write_text(json.dumps({"title": TITLES[n][0], "artist": TITLES[n][1], "album": "Trial",
                                   "position": 0, "duration": EACH}))
        new.rename(now)

    tune(folder / "tune.wav", EACH * len(TITLES) + 5)
    tell(0)
    log = open(folder / "relay.log", "w")
    kids.append(subprocess.Popen([sys.executable, "-B", str(HERE / "relay.py"), "7199", HOST, PORT, str(now)],
                                 stderr=log, env={**os.environ, "LOUDEST": "-25"}))
    secure = os.environ.get("ENCRYPTION", "none")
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
        stream.props = { node.name = "lychee_trial" node.description = "Trial" lychee.airplay = "2"
                         priority.session = 1 priority.driver = 1 } } }
]
""" % secure)
    kids.append(subprocess.Popen(["pipewire", "-c", str(conf)]))
    end = time.time() + 10
    while output("lychee_trial") is None:
        if time.time() > end:
            print("The output did not come.")
            return 1
        time.sleep(0.3)
    time.sleep(1)
    play = subprocess.Popen(["pw-cat", "-p", "--target", "lychee_trial", str(folder / "tune.wav")])
    kids.append(play)
    for n in range(len(TITLES)):
        tell(n)
        print(f"now: {TITLES[n][0]} / {TITLES[n][1]}", flush=True)
        time.sleep(EACH)
    play.terminate()
    time.sleep(8)          # PipeWire lets go of the output, and tells the receiver goodbye (TEARDOWN)
    return 0


def stop(*_a):
    raise SystemExit(1)


for s in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT, signal.SIGALRM):
    signal.signal(s, stop)
signal.alarm(120)
with tempfile.TemporaryDirectory(prefix="lychee-trial-") as f:
    code = 1
    try:
        code = main(Path(f))
    finally:
        for k in reversed(kids):          # first the music, so the receiver is told that it ends
            if k.poll() is None:
                k.terminate()
                try:
                    k.wait(4)
                except subprocess.TimeoutExpired:
                    k.kill()
        if (r := Path(f) / "relay.log").exists():
            print(r.read_text()[-3000:])
sys.exit(code)
