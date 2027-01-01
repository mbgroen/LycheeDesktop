"""Chooses another AirPlay speaker while Music plays, with the real parts of Music (speakers.py, player.py and
engine.py) and two pretend receivers. Used by check.py, parts "switch" and "switch-late" of tools/airplay-titles-test.sh."""
import http.server
import json
import os
import sys
import threading
import time
import wave
from pathlib import Path

sys.path[:0] = ["/src/apps/music", "/src/apps/common"]
from PySide6.QtCore import QCoreApplication, QProcess   # noqa: E402

app = QCoreApplication([])
from player import Player   # noqa: E402
from speakers import Speakers   # noqa: E402

part, loading = sys.argv[1], 0      # seconds that the station takes to begin
began, least = time.time(), [9]
with wave.open("/tmp/song.wav", "w") as w:
    w.setnchannels(2), w.setsampwidth(2), w.setframerate(44100)
    w.writeframes(bytes(44100 * 4 * 60))
song = open("/tmp/song.wav", "rb").read()


class Radio(http.server.BaseHTTPRequestHandler):
    def log_message(self, *_args):
        pass

    def do_GET(self):
        time.sleep(loading)
        self.send_response(200)
        self.send_header("Content-Type", "audio/x-wav")
        self.end_headers()
        try:
            for i in range(2000):      # comes a bit faster than it plays: buffers first
                at = i * 17640 % len(song)
                self.wfile.write(song[at:at + 17640])
                time.sleep(0.025 if i < 100 else 0.09)
        except OSError:
            pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Radio)
server.daemon_threads = True
threading.Thread(target=server.serve_forever, daemon=True).start()

log = open("/out/switch.log", "a", buffering=1)
targets = []


def say(*what):
    print(f"{time.time() - began:7.2f}", *what, file=log)


speakers, player = Speakers(), Player()


def follow():        # the Binding in Main.qml
    if speakers.node != player.target:
        say("target", speakers.node)
        targets.append(speakers.node)
        player.setTarget(speakers.node)


last = [None, None]


def changed():
    now = ([(s["id"], s["name"]) for s in speakers.speakers], speakers.node, speakers.volume, speakers.volumeKnown)
    if now != last[0]:
        say("speakers", *now)
        last[0] = now
    least[0] = min(least[0], len(speakers.speakers))
    follow()


speakers.changed.connect(changed)
speakers.lost.connect(lambda: (say("lost"), player.stop()))
player.failed.connect(lambda t: say("failed", t))
player.changed.connect(lambda: last[1] == player.state or (say("state", player.state), last.__setitem__(1, player.state)))


def spin(seconds, test=lambda: False):
    end = time.time() + seconds
    while time.time() < end:
        if test():
            return True
        app.processEvents()
        time.sleep(0.01)
    return False


def hears(n):
    """Packets that receiver n heard in the last 2.5 seconds."""
    file = f"/out/{'' if n == 1 else 'second/'}speaker.jsonl"
    lines = [json.loads(x) for x in open(file) if x.endswith("}\n")]
    return sum(e["frames"] for e in lines if e["is"] == "heard" and e["t"] > time.time() - 2.5) // 352


bad = 0


def ok(what, good, more=""):
    global bad
    bad += not good
    say("ok" if good else "FAIL", what, more)
    print("ok  " if good else "FAIL", what + (f": {more}" if more != "" else ""), flush=True)


def one(n):
    return next((s["id"] for s in speakers.speakers if speakers._nodes[s["id"]].startswith(f"raop_sink.speaker{'' if n == 1 else n}.local.")), None)


def move(what, n, seconds=10):
    """Chooses speaker n: it plays there, the other is silent, and no speaker leaves the list meanwhile."""
    name, same = speakers._nodes[one(n)], sorted(speakers._nodes)
    targets.clear()
    least[0] = 9
    speakers.choose(one(n))
    begin = time.time()
    good = spin(seconds, lambda: hears(n) > 200)
    ok(f"{what}: it plays there", good, f"{time.time() - begin:.1f} s, {player.state}")
    spin(2.7)
    ok("  the other is silent", hears(3 - n) == 0, hears(3 - n))
    ok("  Music went there once, and never back", targets == [name], [t.split(".")[1] if t else "nowhere" for t in targets])
    ok("  the speakers stayed in the list", least[0] == 2 and sorted(speakers._nodes) == same, f"{least[0]} of 2, {same} {sorted(speakers._nodes)}")


def first():
    speakers.choose(one(1))
    spin(3)
    player.playStation({"name": "Test", "url": f"http://127.0.0.1:{server.server_port}/"})
    ok("the first one plays", spin(10, lambda: hears(1) > 200))


if part == "switch":
    ok("Music finds both speakers", spin(15, lambda: one(1) and one(2)))
    first()
    move("another speaker", 2)
    move("and back", 1)
    spin(5, lambda: speakers._dump.state() == QProcess.NotRunning)
    speakers.refresh()
    spin(2, lambda: speakers._dump.state() == QProcess.Running)
    move("chosen just while Music looks at the speakers", 2)
    # A Pi that is busy: the choice takes a second to arrive
    Path("/tmp/slow").mkdir()
    Path("/tmp/slow/wpctl").write_text('#!/bin/sh\nsleep 1\nexec /usr/bin/wpctl "$@"\n')
    Path("/tmp/slow/wpctl").chmod(0o755)
    os.environ["PATH"] = "/tmp/slow:" + os.environ["PATH"]
    move("chosen on a busy Pi", 1)
    os.environ["PATH"] = os.environ["PATH"].removeprefix("/tmp/slow:")
    speakers.choose(one(2))
    spin(0.3)
    speakers.choose(one(1))
    spin(0.3)
    move("three clicks in a second", 2)
else:
    speakers._timer.setInterval(200)      # so a speaker that is away for a moment is never missed
    # The second speaker announces itself while the first one plays: the helper then wants to start
    # PipeWire again. The station takes a few seconds to begin, and nothing plays meanwhile
    ok("Music finds the first speaker", spin(15, lambda: one(1)))
    first()
    Path("/out/second/announce").touch()
    ok("another speaker turns up", spin(15, lambda: one(2)))
    spin(2)
    loading = 4
    move("the speaker that turned up", 2, 14)
    move("and back", 1, 14)
os._exit(bad > 0)
