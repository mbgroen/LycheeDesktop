#!/usr/bin/env python3
"""Music: internet radio, the music in your Music folder and the music on media
servers in your network (DLNA), in the colours of the Lychee theme.

The sound goes to the output chosen in the quick panel (Sound › …), so also to
AirPlay speakers. The window is QML (qml/Main.qml); the parts are:
    player.py    playing (GStreamer)
    radio.py     radio stations from radio-browser.info, and your favourites
    library.py   your own music, by album
    dlna.py      media servers on the network
"""

import os
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QObject, QTimer, Property, Signal, Slot

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from lychee_app import Theme, load_window, make_app   # noqa: E402
from dlna import Network   # noqa: E402
from library import Library   # noqa: E402
from player import Player   # noqa: E402
from radio import Radio   # noqa: E402

LYCHEE_DIR = os.environ.get("LYCHEE_DIR") or "/usr/share/lychee"


class Output(QObject):
    """The speaker the sound goes to, and a way to choose another."""
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._name = ""
        self._timer = QTimer(self)
        self._timer.setInterval(4000)
        self._timer.timeout.connect(self.refresh)
        self._timer.start()
        self.refresh()

    @Slot()
    def refresh(self):
        name = ""
        try:
            out = subprocess.run(["wpctl", "inspect", "@DEFAULT_AUDIO_SINK@"], capture_output=True,
                                 text=True, timeout=2).stdout
            for line in out.splitlines():
                key, _sep, value = line.strip().lstrip("*").strip().partition(" = ")
                if key in ("node.description", "node.nick") and value:
                    name = value.strip('"')
                    if key == "node.description":
                        break
        except (OSError, subprocess.SubprocessError):
            pass
        if name in ("Dummy Output", "auto_null"):
            name = ""
        if name != self._name:
            self._name = name
            self.changed.emit()

    @Slot()
    def choose(self):
        """Opens the list of speakers in the quick panel (with AirPlay speakers)."""
        shell = str(Path(LYCHEE_DIR) / "shell")
        subprocess.Popen(["sh", "-c", 'qs -p "$0" ipc call quickpanel open && qs -p "$0" ipc call quickpanel sound', shell],
                         start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    name = Property(str, lambda self: self._name, notify=changed)


def main():
    app = make_app("Music", "lychee-music", HERE / "music.svg")
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "player": Player(), "radio": Radio(), "library": Library(),
        "network": Network(), "output": Output(),
    })
    return app.exec() if engine else 1


if __name__ == "__main__":
    sys.exit(main())
