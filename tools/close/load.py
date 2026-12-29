"""Measures how busy Music is: `idle` with its window open, or `play`ing a song, without sound.
Prints the share of one core and how far the song came. Used by tools/close-test.sh load.

    python3 load.py <lychee folder> idle|play <seconds>
"""
import os
import sys

code, what, seconds = sys.argv[1], sys.argv[2], int(sys.argv[3])
sys.path[:0] = [code + "/apps/music", code + "/apps/common"]
sys.argv = [code + "/apps/music/music.py"]
os.environ["LYCHEE_MUSIC_SILENT"] = "1"
import music   # noqa: E402
from PySide6.QtCore import QTimer   # noqa: E402

load = music.load_window


def cpu(player):
    """Seconds of processor time so far, of the app and of the engine that plays."""
    used = sum(os.times()[:2])
    if player._engine is not None:
        with open(f"/proc/{player._engine.processId()}/stat") as f:
            used += sum(map(int, f.read().rsplit(")", 1)[1].split()[11:13])) / os.sysconf("SC_CLK_TCK")
    return used

START = 8      # starting up does not count


def load_and_measure(app, qml, context):
    engine = load(app, qml, context)
    player = context["player"]
    before = []
    if what == "play":
        player._target = "silent"      # no speaker needed
        song = os.path.expanduser("~/song.wav")
        player.playList([{"title": "Test", "artist": "", "album": "", "art": "", "uri": "file://" + song, "kind": "song"}], 0)

    def done():
        if what == "play" and player._state != "playing":
            print("music, play: FAIL, nothing played")
        used = cpu(player) - before[0]
        print(f"music, {what}: {100 * used / seconds:.1f}% of a core over {seconds} s, "
              f"{player._state} at {player._pos:.0f} s", flush=True)
        engine.rootObjects()[0].close()

    QTimer.singleShot(START * 1000, lambda: before.append(cpu(player)))
    QTimer.singleShot((START + seconds) * 1000, done)
    return engine


music.load_window = load_and_measure
sys.exit(music.main())
