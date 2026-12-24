#!/usr/bin/env python3
"""Music: internet radio, the music in your Music folder and the music on media
servers in your network (DLNA), in the colours of the Lychee theme.

The sound goes to the speaker chosen here or in the quick panel (the same
setting), AirPlay speakers included. The window is QML (qml/Main.qml); the parts are:
    player.py    playing (GStreamer)
    radio.py     radio stations from radio-browser.info, and your favourites
    library.py   your own music, by album
    dlna.py      media servers on the network
    speakers.py  the speaker it plays on, and its volume
    mpris.py     the media keys (MPRIS)
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "common"))

from lychee_app import Theme, load_window, make_app, run_app   # noqa: E402
from dlna import Network   # noqa: E402
from library import Library   # noqa: E402
from mpris import Mpris   # noqa: E402
from player import Player   # noqa: E402
from radio import Radio   # noqa: E402
from speakers import Speakers   # noqa: E402


def main():
    app = make_app("Music", "lychee-music", HERE / "music.svg")
    player = Player()
    app._mpris = Mpris(player)     # for the media keys
    engine = load_window(app, HERE / "qml" / "Main.qml", {
        "theme": Theme(), "player": player, "radio": Radio(), "library": Library(),
        "network": Network(), "speakers": Speakers(),
    })
    return run_app(app, engine)


if __name__ == "__main__":
    sys.exit(main())
