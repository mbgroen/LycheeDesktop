"""Playing: one GStreamer playbin for radio streams, songs on this Pi and songs
on a media server (DLNA). The sound goes where the quick panel says (PipeWire's
default output), so AirPlay speakers work as well as HDMI or headphones.

The bus is read with a Qt timer, so GStreamer needs no GLib main loop of its own.
"""

import gi

gi.require_version("Gst", "1.0")
from gi.repository import Gst  # noqa: E402

from PySide6.QtCore import QObject, QTimer, Property, Signal, Slot  # noqa: E402

from lychee_app import _  # noqa: E402

Gst.init(None)


class Player(QObject):
    changed = Signal()          # what plays, and how
    position = Signal()         # every half second while playing
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._bin = Gst.ElementFactory.make("playbin", "player")
        # Only sound: no video window for a stream that also has pictures
        flags = self._bin.get_property("flags")
        self._bin.set_property("flags", flags & ~(1 << 0) & ~(1 << 2))   # no video, no subtitles
        # Straight to PipeWire, tied to the speaker that was chosen: when that one
        # goes away or refuses, the sound must not move to another speaker on its
        # own (maybe in a room where someone sleeps); it stays silent instead
        self._target = ""
        self._sink = Gst.ElementFactory.make("pipewiresink", "out")
        if self._sink is not None:
            self._sink.set_property("stream-properties", Gst.Structure.new_from_string(
                "props,node.dont-reconnect=true,node.dont-fallback=true,media.role=Music"))
            self._bin.set_property("audio-sink", self._sink)
        self._bus = self._bin.get_bus()
        self._queue = []        # [{title, artist, album, art, uri, kind}]
        self._index = -1
        self._state = "stopped"     # stopped, loading, playing, paused
        self._live = {}             # what a radio station says is playing now
        self._pos = 0.0
        self._dur = 0.0
        self._repeat = False
        self._timer = QTimer(self)
        self._timer.setInterval(250)
        self._timer.timeout.connect(self._poll)
        self._timer.start()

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
        if self._sink is not None and not self._target:
            # No speaker chosen (or only a hidden AirPlay one): play nowhere, rather
            # than let PipeWire pick a speaker itself
            self._bin.set_state(Gst.State.NULL)
            self._state = "stopped"
            self.changed.emit()
            self.failed.emit(_("Choose a speaker first: click the speaker button at the bottom right."))
            return
        self._live = {}
        self._pos = self._dur = 0.0
        self._bin.set_state(Gst.State.NULL)
        self._bin.set_property("uri", self._queue[index]["uri"])
        if self._sink is not None:
            self._sink.set_property("target-object", self._target)
        # Always full: the volume is that of the speaker (see speakers.py)
        self._bin.set_property("volume", 1.0)
        self._state = "loading"
        self._bin.set_state(Gst.State.PLAYING)
        self.changed.emit()
        self.position.emit()

    @Slot(str)
    def setTarget(self, node):
        """The speaker to play on (its PipeWire node name), chosen here or in the
        quick panel. What plays moves along, from where it was."""
        if node == self._target:
            return
        self._target = node
        if self._state not in ("playing", "loading", "paused") or self._sink is None:
            return
        if not node:
            self.stop()       # no speaker chosen any more: silence, never another one
            return
        was, pos = self._state, self._pos
        self._start(self._index)
        if self.current.get("kind") != "radio" and pos > 1:
            # Back to the same spot once the new stream can seek
            QTimer.singleShot(700, lambda: self.seek(pos))
        if was == "paused":
            QTimer.singleShot(800, self.toggle)

    @Slot()
    def toggle(self):
        if self._index < 0:
            return
        if self._state in ("playing", "loading"):
            # A radio stream cannot wait: pausing it stops it, and play starts it fresh
            if self.current.get("kind") == "radio":
                self.stop()
            else:
                self._bin.set_state(Gst.State.PAUSED)
                self._state = "paused"
                self.changed.emit()
        elif self._state == "stopped":
            self._start(self._index)
        else:
            self._bin.set_state(Gst.State.PLAYING)
            self._state = "playing"
            self.changed.emit()

    @Slot()
    def stop(self):
        self._bin.set_state(Gst.State.NULL)
        self._state = "stopped"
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
            self._bin.seek_simple(Gst.Format.TIME, Gst.SeekFlags.FLUSH | Gst.SeekFlags.KEY_UNIT,
                                  int(max(0, seconds) * Gst.SECOND))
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

    # -- GStreamer's messages ------------------------------------------------------
    def _poll(self):
        while True:
            msg = self._bus.pop()
            if msg is None:
                break
            t = msg.type
            if t == Gst.MessageType.EOS:
                if self.current.get("kind") == "radio":
                    self.stop()
                elif self._index + 1 < len(self._queue) or self._repeat:
                    self.next()
                else:
                    self.stop()
            elif t == Gst.MessageType.ERROR:
                err, _debug = msg.parse_error()
                self.stop()
                kind = self.current.get("kind")
                self.failed.emit((_("This station does not play right now.") if kind == "radio"
                                  else _("This song could not be played.")) + " (" + err.message + ")")
            elif t == Gst.MessageType.TAG and self.current.get("kind") == "radio":
                tags = msg.parse_tag()
                ok, title = tags.get_string("title")
                if ok and title and title != self._live.get("title"):
                    # Stations send "Artist - Title" as one line
                    artist, sep, song = title.partition(" - ")
                    self._live = {"title": song.strip() if sep else title.strip(),
                                  "artist": artist.strip() if sep else ""}
                    self.changed.emit()
            elif t == Gst.MessageType.STATE_CHANGED and msg.src == self._bin:
                _old, new, _pending = msg.parse_state_changed()
                if new == Gst.State.PLAYING and self._state == "loading":
                    self._state = "playing"
                    self.changed.emit()
            elif t == Gst.MessageType.BUFFERING:
                # A stream from the network: wait until there is enough to play smoothly
                pct = msg.parse_buffering()
                if self._state in ("playing", "loading"):
                    self._bin.set_state(Gst.State.PAUSED if pct < 100 else Gst.State.PLAYING)
        if self._state == "playing":
            ok, pos = self._bin.query_position(Gst.Format.TIME)
            if ok:
                self._pos = pos / Gst.SECOND
            if self._dur <= 0:
                ok, dur = self._bin.query_duration(Gst.Format.TIME)
                if ok and dur > 0:
                    self._dur = dur / Gst.SECOND
                    self.changed.emit()
            self.position.emit()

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
