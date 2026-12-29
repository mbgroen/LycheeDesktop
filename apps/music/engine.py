#!/usr/bin/env python3
"""The part of Music that makes the sound: one GStreamer playbin, in a process of its own.

The sound goes to PipeWire through its PulseAudio side (pulsesink). PipeWire's own part for
GStreamer (pipewiresink, 1.4.2) loses count of its lock: it then stays silent, and the next
call waits forever, which froze the window. Should this process ever hang, player.py
notices, ends it and starts a new one.

Commands come in as lines of JSON, and news goes out as lines of JSON:
    {"do": "play", "n": 3, "uri": …, "target": <speaker>, "at": <seconds>, "hold": <start paused>}
    {"do": "pause"}  {"do": "resume"}  {"do": "stop"}  {"do": "seek", "to": <seconds>}
    {"n": 3, "is": "beat", "pos": …, "dur": …, "buffering": …}      four times a second, always
    {"n": 3, "is": "playing" | "end" | "error" | "title", "text": …}
`n` is the number of the play command the news is about.
"""

import ctypes
import json
import os
import select
import signal
import sys

import gi

gi.require_version("Gst", "1.0")
from gi.repository import Gst  # noqa: E402

BEAT = 0.25


class Engine:
    def __init__(self):
        self._bin = Gst.ElementFactory.make("playbin", "player")
        # Only sound: no video window for a stream that also has pictures
        flags = self._bin.get_property("flags")
        self._bin.set_property("flags", flags & ~(1 << 0) & ~(1 << 2))   # no video, no subtitles
        # Tied to the speaker that was chosen: when that one
        # goes away or refuses, the sound must not move to another speaker on its
        # own (maybe in a room where someone sleeps); it stays silent instead
        silent = os.environ.get("LYCHEE_TEST") and os.environ.get("LYCHEE_MUSIC_SILENT")
        self._sink = Gst.ElementFactory.make("fakesink" if silent else "pulsesink", "out")
        if silent:
            self._sink.set_property("sync", True)
        elif self._sink is not None:
            self._sink.set_property("client-name", "Music")
            # Half a second ahead (µs), so a busy computer does not make it stutter
            self._sink.set_property("buffer-time", 500000)
            # node.max-latency: PipeWire goes on in small steps. With that half second it
            # took steps of 8192, and then sends nothing at all to an AirPlay speaker.
            # As text: pulsesink leaves out anything else
            self._sink.set_property("stream-properties", Gst.Structure.new_from_string(
                "props,node.dont-reconnect=(string)true,node.dont-fallback=(string)true,"
                "node.max-latency=(string)1024/48000,media.role=(string)music"))
        if self._sink is not None:
            self._bin.set_property("audio-sink", self._sink)
        self._targeted = self._sink is not None and not silent
        self._bus = self._bin.get_bus()
        self._n = 0
        self._wanted = "stopped"     # stopped, playing, paused
        self._started = False        # this one has played
        self._buffering = False
        self._at, self._hold = 0.0, False

    def say(self, what, **more):
        sys.stdout.write(json.dumps({"n": self._n, "is": what, **more}) + "\n")
        sys.stdout.flush()

    def do(self, c):
        what = c.get("do")
        if what == "play":
            self.stop()
            self._bus.set_flushing(True)     # nothing left of the one before
            self._bus.set_flushing(False)
            self._n = c["n"]
            self._at, self._hold = float(c.get("at", 0)), bool(c.get("hold"))
            self._bin.set_property("uri", c["uri"])
            if self._targeted:
                self._sink.set_property("device", c["target"])
            # Always full: the volume is that of the speaker (see speakers.py)
            self._bin.set_property("volume", 1.0)
            self._wanted = "playing"
            self._bin.set_state(Gst.State.PLAYING)
        elif what == "stop":
            self.stop()
        elif what == "pause" and self._wanted == "playing":
            self._wanted = "paused"
            self._bin.set_state(Gst.State.PAUSED)
        elif what == "resume" and self._wanted == "paused":
            self._wanted = "playing"
            self._bin.set_state(Gst.State.PLAYING)
        elif what == "seek":
            self.seek(float(c["to"]))

    def stop(self):
        self._wanted, self._started, self._buffering = "stopped", False, False
        self._bin.set_state(Gst.State.NULL)

    def seek(self, seconds):
        self._bin.seek_simple(Gst.Format.TIME, Gst.SeekFlags.FLUSH | Gst.SeekFlags.KEY_UNIT,
                              int(max(0, seconds) * Gst.SECOND))

    def news(self):
        while (msg := self._bus.pop()) is not None:
            t = msg.type
            if t == Gst.MessageType.EOS:
                self.say("end")
            elif t == Gst.MessageType.ERROR:
                self.stop()
                self.say("error", text=msg.parse_error()[0].message)
            elif t == Gst.MessageType.TAG:
                ok, title = msg.parse_tag().get_string("title")
                if ok and title:
                    self.say("title", text=title)
            elif t == Gst.MessageType.STATE_CHANGED and msg.src == self._bin:
                if msg.parse_state_changed()[1] == Gst.State.PLAYING and not self._started:
                    self._started = True
                    if self._at > 1:         # back to where it was
                        self.seek(self._at)
                    if self._hold:
                        self.do({"do": "pause"})
                    self.say("playing")
            elif t == Gst.MessageType.BUFFERING:
                # A stream from the network: wait until there is enough to play smoothly
                self._buffering = msg.parse_buffering() < 100
                if self._wanted == "playing":
                    self._bin.set_state(Gst.State.PAUSED if self._buffering else Gst.State.PLAYING)

    def beat(self):
        pos = dur = 0
        if self._started:
            ok, p = self._bin.query_position(Gst.Format.TIME)
            pos = p / Gst.SECOND if ok else 0
            ok, d = self._bin.query_duration(Gst.Format.TIME)
            dur = d / Gst.SECOND if ok and d > 0 else 0
        self.say("beat", pos=pos, dur=dur, buffering=self._buffering)


def main():
    # Never left behind when Music ends in any way, also when this process hangs
    ctypes.CDLL(None).prctl(1, signal.SIGKILL)      # PR_SET_PDEATHSIG
    Gst.init(None)
    engine = Engine()
    rest = b""
    while True:
        if select.select([0], [], [], BEAT)[0]:
            data = os.read(0, 65536)
            if not data:
                return
            *lines, rest = (rest + data).split(b"\n")
            for line in lines:
                engine.do(json.loads(line))
        engine.news()
        engine.beat()


if __name__ == "__main__":
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        pass
    os._exit(0)       # not waiting for GStreamer's threads
