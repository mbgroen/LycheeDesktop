"""Playing: radio streams, songs on this computer and songs on a media server (DLNA).
What plays and what comes next is decided here; the sound itself is made by engine.py, a
process of its own (GStreamer), so the window never waits for it. The sound goes where the
quick panel says (PipeWire's default output), so AirPlay speakers work as well as HDMI or
headphones.

The engine is watched: when it no longer answers, or the music stands still while it
should play, it is ended and a new one goes on with the same station or song.
"""

import json
import sys
from pathlib import Path

from PySide6.QtCore import QCoreApplication, QObject, QProcess, QTimer, Property, Signal, Slot

from lychee_app import _

ENGINE = Path(__file__).resolve().parent / "engine.py"


class Player(QObject):
    changed = Signal()          # what plays, and how
    position = Signal()         # every quarter of a second while playing
    failed = Signal(str)

    # In seconds; the test makes them shorter
    SILENT = 5        # the engine says nothing at all: it hangs
    STILL = 8         # it should play, but the music does not move (AirPlay starts after 2)
    WAITING = 20      # the same, while it loads or waits for the network
    TRIES = 3         # times to start again without any music in between
    TICK = 1000       # ms

    def __init__(self):
        super().__init__()
        self._engine = None
        self._rest = b""
        self._n = 0                 # the number of the last play command
        self._silent = self._still = self._moving = self._tries = 0
        self._buffering = False
        self._target = ""
        self._queue = []        # [{title, artist, album, art, uri, kind}]
        self._index = -1
        self._state = "stopped"     # stopped, loading, playing, paused
        self._hold = False          # loading, to be paused as soon as it can
        self._live = {}             # what a radio station says is playing now
        self._pos = self._seen = 0.0
        self._dur = 0.0
        self._repeat = False
        self._watch = QTimer(self)
        self._watch.setInterval(self.TICK)
        self._watch.timeout.connect(self._check)
        if QCoreApplication.instance():
            QCoreApplication.instance().aboutToQuit.connect(self._end)

    # -- the engine ---------------------------------------------------------------
    def _send(self, **command):
        if self._engine is None:
            if command["do"] != "play":
                return
            self._rest, self._silent = b"", 0
            self._engine = QProcess(self)
            self._engine.setProcessChannelMode(QProcess.ForwardedErrorChannel)
            self._engine.readyReadStandardOutput.connect(self._read)
            self._engine.finished.connect(self._gone)
            self._engine.errorOccurred.connect(self._broken)
            self._engine.start(sys.executable, [str(ENGINE)])
            self._watch.start()
        self._engine.write(json.dumps(command).encode() + b"\n")

    def _end(self):
        """Ends the engine, also one that hangs."""
        old, self._engine = self._engine, None
        self._watch.stop()
        if old is not None:
            old.readyReadStandardOutput.disconnect(self._read)
            old.finished.disconnect(self._gone)
            old.errorOccurred.disconnect(self._broken)
            old.kill()
            old.waitForFinished(1000)
            old.deleteLater()

    def _gone(self, *_args):
        self._end()
        if self._state in ("playing", "loading"):
            self._again()
        elif self._state == "paused":
            self.stop()

    def _broken(self, error):
        if error == QProcess.FailedToStart:
            self._gone()

    def _check(self):
        """Every second: does the engine still answer, and does the music move?"""
        self._silent += 1
        if self._silent > self.SILENT:
            print("music: the engine hangs, starting a new one", file=sys.stderr)
            self._gone()
            return
        if self._state not in ("playing", "loading"):
            self._still = 0
            return
        if self._pos != self._seen:
            self._seen, self._still = self._pos, 0
            self._moving += 1
            if self._moving >= 10:
                self._tries = 0
            return
        self._still += 1
        self._moving = 0
        if self._still > (self.WAITING if self._buffering or self._state == "loading" else self.STILL):
            print("music: the music stands still, starting again", file=sys.stderr)
            self._end()
            self._again()

    def _again(self):
        """The same station or song once more, from where it was."""
        self._tries += 1
        if self._tries > self.TRIES:
            self._fail("")
            return
        self._play(0 if self.current.get("kind") == "radio" else self._pos, self._hold)

    def _play(self, at=0.0, hold=False):
        self._n += 1
        self._still = self._moving = 0
        self._buffering = False
        self._pos = self._seen = at
        self._state, self._hold = "loading", hold
        self._send(do="play", n=self._n, uri=self.current["uri"], target=self._target, at=at, hold=hold)
        self.changed.emit()
        self.position.emit()

    def _fail(self, why):
        self.stop()
        self.failed.emit((_("This station does not play right now.") if self.current.get("kind") == "radio"
                          else _("This song could not be played.")) + (" (" + why + ")" if why else ""))

    # -- what to play -------------------------------------------------------------
    @Slot("QVariantList", int)
    def playList(self, items, index):
        """Songs, one after the other, starting at `index`."""
        self._queue = [dict(i) for i in items if i.get("uri")]
        if not self._queue:
            return
        self._start(max(0, min(index, len(self._queue) - 1)))

    @Slot("QVariantMap")
    def playStation(self, station):
        self._queue = [{"title": station.get("name", ""), "artist": "", "album": "",
                        "art": station.get("favicon", ""), "uri": station.get("url", ""),
                        "kind": "radio", "uuid": station.get("uuid", "")}]
        self._start(0)

    def _start(self, index):
        self._index = index
        if not self._target:
            # No speaker chosen (or only a hidden AirPlay one): play nowhere, rather
            # than let PipeWire pick a speaker itself
            self.stop()
            self.failed.emit(_("Choose a speaker first: click the speaker button at the bottom right."))
            return
        self._live = {}
        self._dur = 0.0
        self._tries = 0
        self._play()

    @Slot(str)
    def setTarget(self, node):
        """The speaker to play on (its PipeWire node name), chosen here or in the
        quick panel. What plays moves along, from where it was."""
        if node == self._target:
            return
        self._target = node
        if self._state == "stopped":
            return
        if not node:
            self.stop()       # no speaker chosen any more: silence, never another one
            return
        self._tries = 0
        self._play(0 if self.current.get("kind") == "radio" else self._pos,
                   self._state == "paused" or self._hold)

    @Slot()
    def toggle(self):
        if self._index < 0:
            return
        if self._state in ("playing", "loading"):
            # A radio stream cannot wait: pausing it stops it, and play starts it fresh
            if self.current.get("kind") == "radio":
                self.stop()
            else:
                self._send(do="pause")
                self._state = "paused"
                self.changed.emit()
        elif self._state == "stopped":
            self._start(self._index)
        else:
            self._send(do="resume")
            self._state = "playing"
            self.changed.emit()

    @Slot()
    def stop(self):
        self._send(do="stop")
        self._state, self._hold = "stopped", False
        self._live = {}
        self._pos = 0.0
        self.changed.emit()
        self.position.emit()

    @Slot()
    def next(self):
        if self._index + 1 < len(self._queue):
            self._start(self._index + 1)
        elif self._repeat and self._queue:
            self._start(0)

    @Slot()
    def previous(self):
        # Like most players: back to the start of the song, unless it just began
        if self._pos > 3 or self._index == 0:
            self.seek(0)
        elif self._index > 0:
            self._start(self._index - 1)

    @Slot(float)
    def seek(self, seconds):
        if self.canSeek:
            self._send(do="seek", to=max(0, seconds))
            self._pos = max(0, seconds)
            self.position.emit()

    @Slot()
    def toggleRepeat(self):
        self._repeat = not self._repeat
        self.changed.emit()

    @Slot(int)
    def jump(self, index):
        if 0 <= index < len(self._queue):
            self._start(index)

    # -- what the engine says ------------------------------------------------------
    def _read(self):
        *lines, self._rest = (self._rest + bytes(self._engine.readAllStandardOutput())).split(b"\n")
        for line in lines:
            try:
                self._hear(json.loads(line))
            except ValueError:
                pass

    def _hear(self, m):
        self._silent = 0
        if m["n"] != self._n or self._state == "stopped":
            return              # about something that no longer plays
        what, radio = m["is"], self.current.get("kind") == "radio"
        if what == "beat":
            self._buffering = m["buffering"]
            if self._state == "playing":
                self._pos = m["pos"]
                if self._dur <= 0 < m["dur"]:
                    self._dur = m["dur"]
                    self.changed.emit()
                self.position.emit()
        elif what == "playing" and self._state == "loading":
            self._state = "paused" if self._hold else "playing"
            self._hold = False
            self.changed.emit()
        elif what == "end":
            if not radio and (self._index + 1 < len(self._queue) or self._repeat):
                self.next()
            else:
                self.stop()
        elif what == "error":
            self._fail(m["text"])
        elif what == "title" and radio and m["text"] != self._live.get("raw"):
            # Stations send "Artist - Title" as one line
            artist, sep, song = m["text"].partition(" - ")
            self._live = {"raw": m["text"], "title": song.strip() if sep else m["text"].strip(),
                          "artist": artist.strip() if sep else ""}
            self.changed.emit()

    # -- for the window --------------------------------------------------------------
    @property
    def current(self):
        return self._queue[self._index] if 0 <= self._index < len(self._queue) else {}

    def _now(self):
        c = dict(self.current)
        if c.get("kind") == "radio":
            # The station's name stays visible; the song it plays comes under it
            c["station"] = c.get("title", "")
            if self._live.get("title"):
                c["title"] = self._live["title"]
                c["artist"] = self._live.get("artist") or c["station"]
            else:
                c["artist"] = ""
        return c

    @property
    def canSeek(self):
        return self.current.get("kind") != "radio" and self._dur > 0

    state = Property(str, lambda self: self._state, notify=changed)
    now = Property("QVariantMap", lambda self: self._now(), notify=changed)
    queue = Property("QVariantList", lambda self: self._queue, notify=changed)
    index = Property(int, lambda self: self._index, notify=changed)
    hasNext = Property(bool, lambda self: self._index + 1 < len(self._queue) or (self._repeat and len(self._queue) > 1), notify=changed)
    seekable = Property(bool, lambda self: self.canSeek, notify=changed)
    duration = Property(float, lambda self: self._dur, notify=changed)
    elapsed = Property(float, lambda self: self._pos, notify=position)
    repeat = Property(bool, lambda self: self._repeat, notify=changed)
    target = Property(str, lambda self: self._target, setTarget, notify=changed)
