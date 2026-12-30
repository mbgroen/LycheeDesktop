"""A player that stands for Music in tools/keys-test.sh: apps/music/mpris.py with no sound."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(sys.argv[1]) / "apps" / "music"))
from PySide6.QtCore import QCoreApplication, QObject, Signal   # noqa: E402
from mpris import Mpris   # noqa: E402


class Player(QObject):
    changed, position = Signal(), Signal()
    songs = [{"title": "First song", "artist": "Lychee"}, {"title": "Second song", "artist": "Lychee"}]
    state, index, duration, elapsed = "playing", 0, 0, 0
    now = property(lambda self: self.songs[self.index])
    hasNext = property(lambda self: self.index + 1 < len(self.songs))

    def toggle(self):
        self.state = "paused" if self.state == "playing" else "playing"
        self.changed.emit()

    def stop(self):
        self.state = "stopped"
        self.changed.emit()

    def next(self):
        self.index = min(1, self.index + 1)
        self.changed.emit()

    def previous(self):
        self.index = 0
        self.changed.emit()


app = QCoreApplication(sys.argv)
player = Player()
mpris = Mpris(player)
sys.exit(app.exec())
