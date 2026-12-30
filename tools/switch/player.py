"""A pretend player for tools/switch-test.sh: tells the desktop that it plays, in the way Music does (its own
apps/music/mpris.py), until someone pauses it."""
import sys

sys.path.insert(0, "/usr/share/lychee/apps/music")
from gi.repository import GLib      # noqa: E402
from mpris import Mpris             # noqa: E402


class Signal:
    def __init__(self):
        self.connect = lambda slot: setattr(self, "emit", slot)


class Player:
    state, now, index, duration, elapsed, hasNext = "playing", {"title": "Silence"}, 0, 0, 0, False

    def __init__(self):
        self.changed, self.position = Signal(), Signal()

    def toggle(self):
        self.state = "paused" if self.state == "playing" else "playing"
        self.changed.emit()


mpris = Mpris(Player())
GLib.MainLoop().run()
