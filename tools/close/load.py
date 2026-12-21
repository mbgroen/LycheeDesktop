"""Measures how busy Music is: `idle` with its window open, or `play`ing a song, without sound.
Prints the share of one core and how far the song came. Used by tools/close-test.sh load.

    python3 load.py <lychee folder> idle|play <seconds>
"""
import os
import sys

code, what, seconds = sys.argv[1], sys.argv[2], int(sys.argv[3])
sys.path[:0] = [code + "/apps/music", code + "/apps/common"]
sys.argv = [code + "/apps/music/music.py"]
import music   # noqa: E402
from PySide6.QtCore import QTimer   # noqa: E402

load = music.load_window
START = 8      # starting up does not count


def load_and_measure(app, qml, context):
    engine = load(app, qml, context)
    player = context["player"]
    before = []
    if what == "play":
        from gi.repository import Gst
        sink = Gst.ElementFactory.make("fakesink", "silent")
        sink.set_property("sync", True)
        player._bin.set_property("audio-sink", sink)
        player._sink = None      # no speaker needed
        song = os.path.expanduser("~/song.wav")
        player.playList([{"title": "Test", "artist": "", "album": "", "art": "", "uri": "file://" + song, "kind": "song"}], 0)

    def done():
        if what == "play" and player._state != "playing":
            print("music, play: FAIL, nothing played")
        used = sum(os.times()[:2]) - before[0]
        print(f"music, {what}: {100 * used / seconds:.1f}% of a core over {seconds} s, "
              f"{player._state} at {player._pos:.0f} s", flush=True)
        engine.rootObjects()[0].close()

    QTimer.singleShot(START * 1000, lambda: before.append(sum(os.times()[:2])))
    QTimer.singleShot((START + seconds) * 1000, done)
    return engine


music.load_window = load_and_measure
sys.exit(music.main())
