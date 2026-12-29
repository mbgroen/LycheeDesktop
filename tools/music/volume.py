"""For the part "volume" of tools/music-test.sh: the volume of an AirPlay speaker that never played, in Music
(speakers.py) and in the shell (shell/Audio.qml, through volume.qml). `volume.py <folder with the code>`"""

import os
import subprocess
import sys
import time
from pathlib import Path

code, speaker = Path(sys.argv[1]), os.environ["SPEAKER"]
sys.path[:0] = [str(code / "apps/music"), str(code / "apps/common")]
from PySide6.QtCore import QCoreApplication      # noqa: E402

app = QCoreApplication([])
from speakers import Speakers      # noqa: E402


def ok(what, good, more=""):
    print("ok  " if good else "FAIL", "volume:", what, more, flush=True)


def wait(what, seconds=12):
    end = time.time() + seconds
    while time.time() < end and not what():
        app.processEvents()
        time.sleep(0.05)
    return bool(what())


log = open(Path.home() / "shell.log", "w+")
shell = subprocess.Popen(["qs", "-p", str(code / "shell/volume.qml")], stdout=log, stderr=log)


def bar():
    log.flush()
    told = [line.split("SHELL ")[1].strip() for line in Path(log.name).read_text().splitlines() if "SHELL " in line]
    return told[-1] if told else ""


m = Speakers()
subprocess.run(["pactl", "set-default-sink", speaker])
ok("Music does not know it before it plays, and shows no 100%", wait(lambda: m.node == speaker and not m.volumeKnown) and m.volume == 0, m.volume)
m.setVolume(0.9)
ok("the bar and the quick panel neither", wait(lambda: bar() == "known=false volume=0.00"), bar())
play = subprocess.Popen(["pw-cat", "-p", "--raw", "--target", speaker, "/dev/zero"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
ok("it plays at 30%, and Music shows that", wait(lambda: m.volumeKnown and abs(m.volume - 0.3) < 0.02), m.volume)
ok("the bar and the quick panel too", wait(lambda: bar() == "known=true volume=0.30"), bar())
m.setVolume(0.25)
ok("chosen in Music, seen in the bar", wait(lambda: bar() == "known=true volume=0.25"), bar())
play.kill()
shell.kill()
