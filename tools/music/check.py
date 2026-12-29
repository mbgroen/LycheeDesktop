"""Uses the player of Music (player.py and engine.py) with a real PipeWire and a pretend
speaker, one part per run. Used by tools/music-test.sh.

    python3 check.py <lychee folder> play|hang|still|never|gone|missing|close|again
"""
import http.server
import os
import signal
import sys
import threading
import time
import wave

code, part = sys.argv[1:3]
sys.path[:0] = [code + "/apps/music", code + "/apps/common"]
from PySide6.QtCore import QCoreApplication   # noqa: E402

app = QCoreApplication([])
from player import Player   # noqa: E402

song = os.environ["HOME"] + "/song.wav"
with wave.open(song, "w") as w:
    w.setnchannels(2), w.setsampwidth(2), w.setframerate(44100)
    w.writeframes(bytes(44100 * 4 * 60))
data = open(song, "rb").read()
asked = []


class Radio(http.server.BaseHTTPRequestHandler):
    """A station that goes silent after 6 seconds of music, the first time."""
    def log_message(self, *_args):
        pass

    def do_GET(self):
        asked.append(1)
        self.send_response(200)
        self.send_header("Content-Type", "audio/x-wav")
        self.end_headers()
        try:
            for i in range(600 if part == "again" else 0):      # comes a bit faster than it plays: buffers first
                self.wfile.write(data[i * 17640:(i + 1) * 17640])
                time.sleep(0.025)
            for i in range(0 if part == "again" else 60):
                if i == 6 and (len(asked) == 1 or part == "never"):
                    time.sleep(60)
                self.wfile.write(data[i * 176400:(i + 1) * 176400])
                time.sleep(0.8)
        except OSError:
            pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Radio)
server.daemon_threads = True
threading.Thread(target=server.serve_forever, daemon=True).start()
player = Player()
player.SILENT, player.STILL, player.WAITING = 3, 4, 4
failures = []
player.failed.connect(failures.append)
bad = 0


def until(what, test, seconds=12):
    global bad
    end, slowest = time.time() + seconds, 0
    while not (good := test()) and time.time() < end:
        t = time.time()
        app.processEvents()
        slowest = max(slowest, time.time() - t)
        time.sleep(0.02)
    if slowest > 1.2:
        good, what = False, f"{what} (the window stood still for {slowest:.1f} s)"
    bad += not good
    print("ok  " if good else "FAIL", part + ":", what, "" if good else f"{player.state} {player.elapsed:.1f} {failures}", flush=True)


def pid():
    return player._engine.processId() if player._engine else 0


def alive(p):
    try:
        return open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split()[0] != "Z"
    except OSError:
        return False


def songs(n=2):
    player.playList([{"title": f"Song {i}", "uri": "file://" + song, "kind": "song"} for i in range(n)], 0)


player.setTarget("nul")
if part == "play":
    songs()
    until("a song plays", lambda: player.state == "playing" and player.elapsed > 1)
    player.toggle()
    until("it pauses", lambda: player.state == "paused")
    at = player.elapsed
    player.toggle()
    until("and goes on", lambda: player.state == "playing" and player.elapsed > at + 1)
    player.seek(57)
    until("the next song comes after it", lambda: player.index == 1 and 1 < player.elapsed < 20, 15)
    player.seek(30)
    until("it jumps", lambda: 31 < player.elapsed < 40)
    player.setTarget("other")
    until("it moves to another speaker, at the same spot", lambda: player.state == "playing" and 32 < player.elapsed < 45)
    player.toggle()
    player.setTarget("nul")
    until("and paused it stays paused", lambda: player.state == "paused" and player._n == 4)
    player.stop()
    until("it stops", lambda: player.state == "stopped")
elif part == "hang":
    songs()
    until("a song plays", lambda: player.state == "playing" and player.elapsed > 4)
    first, at = pid(), player.elapsed
    os.kill(first, signal.SIGSTOP)
    until("after a hang a new engine goes on from there", lambda: pid() not in (0, first) and player.state == "playing" and player.elapsed > at + 1)
    until("the old one is gone", lambda: not alive(first))
    first = pid()
    os.kill(first, signal.SIGSTOP)
    player.toggle()
    player.toggle()
    until("a click while it hangs works too", lambda: pid() not in (0, first) and player.state == "playing" and player.elapsed > at + 2)
elif part == "still":
    player.playStation({"name": "Test", "url": f"http://127.0.0.1:{server.server_port}/"})
    until("a station plays", lambda: player.state == "playing" and player.elapsed > 1)
    until("silent, it is asked again and plays", lambda: len(asked) > 1 and player.state == "playing" and player.elapsed > 1, 30)
elif part == "never":
    Player.TRIES = 1
    player.playStation({"name": "Test", "url": f"http://127.0.0.1:{server.server_port}/"})
    until("a station that stays silent gives a message", lambda: failures and player.state == "stopped", 45)
elif part == "gone":
    songs()
    until("a song plays", lambda: player.state == "playing" and player.elapsed > 1)
    os.system("pw-cli destroy nul >/dev/null")
    until("the speaker goes away: silence and a message", lambda: failures and player.state == "stopped")
    until("and nothing plays on the other speaker", lambda: "other:playback" not in os.popen("pw-link -l").read(), 1)
elif part == "missing":
    player.setTarget("not-there")
    songs()
    until("a speaker that is not there gives a message", lambda: failures and player.state == "stopped", 40)
    until("and it plays nowhere", lambda: ":playback" not in os.popen("pw-link -l").read(), 1)
elif part == "again":
    def heard():
        """Packets of sound in the last two seconds (125 each second)."""
        lines = [line.split() for line in open(os.environ["HOME"] + "/speaker")]
        return sum(int(x[2]) for x in lines if x[1] == "PACKETS" and float(x[0]) > time.time() - 2.2)
    player.setTarget(os.environ["SPEAKER"])
    for i in range(5):
        player.playStation({"name": "Test", "url": f"http://127.0.0.1:{server.server_port}/"})
        until("the AirPlay speaker gets sound" + (" again, after a while of silence" if i else ""), lambda: heard() > 150, 8)
        player.stop()
        end = time.time() + 5.6         # after 5 seconds PipeWire closes the connection
        while time.time() < end:
            app.processEvents()
            time.sleep(0.02)
elif part == "close":
    songs()
    until("a song plays", lambda: player.state == "playing" and player.elapsed > 1)
    os.kill(pid(), signal.SIGSTOP)
    print("engine", pid(), flush=True)
    os.kill(os.getpid(), signal.SIGKILL)       # the worst way to end
os._exit(bad)
