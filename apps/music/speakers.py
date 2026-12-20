"""Where the sound goes: the speakers PipeWire knows (HDMI, headphones, USB,
Bluetooth, AirPlay), the one chosen, and its volume.

This is the same setting as the quick panel's Sound list, so both always show
the same speaker and volume:
- choosing one sets PipeWire's default output (`wpctl set-default`), as the
  panel does; WirePlumber remembers it
- the volume is that of the speaker itself (`wpctl set-volume`). For an AirPlay
  speaker PipeWire sends it to the device, so its own volume moves along
- AirPlay speakers are found while ~/.config/lychee/airplay says "on"; the
  shell watches that file and starts or stops the AirPlay helper
"""

import json
from pathlib import Path

from PySide6.QtCore import QObject, QProcess, QTimer, Property, Signal, Slot

AIRPLAY = Path.home() / ".config" / "lychee" / "airplay"


class Speakers(QObject):
    changed = Signal()

    def __init__(self):
        super().__init__()
        self._list = []          # [{id, name, airplay}]
        self._current = -1       # id of the chosen speaker
        self._volume = 0.0
        self._muted = False
        self._airplay = self._read_airplay()
        self._held = 0           # refreshes to skip while the slider is moved
        self._dump = QProcess(self)
        self._dump.finished.connect(self._parse)
        self._timer = QTimer(self)
        self._timer.setInterval(2000)
        self._timer.timeout.connect(self.refresh)
        self._timer.start()
        # Volume changes go out at most every 120 ms while the slider moves
        self._pending = None
        self._send = QTimer(self)
        self._send.setSingleShot(True)
        self._send.setInterval(120)
        self._send.timeout.connect(self._send_volume)
        self.refresh()

    # -- reading PipeWire ------------------------------------------------------------
    @Slot()
    def refresh(self):
        if self._dump.state() == QProcess.NotRunning:
            self._dump.start("pw-dump", [])

    def _parse(self):
        try:
            objects = json.loads(bytes(self._dump.readAllStandardOutput()).decode("utf-8", "replace"))
        except ValueError:
            return
        default = ""
        sinks = []
        for o in objects:
            props = (o.get("info") or {}).get("props") or {}
            if o.get("type") == "PipeWire:Interface:Metadata" and (o.get("props") or {}).get("metadata.name") == "default":
                for m in o.get("metadata") or []:
                    if m.get("key") == "default.audio.sink":
                        v = m.get("value")
                        default = v.get("name", "") if isinstance(v, dict) else str(v)
            elif props.get("media.class") == "Audio/Sink" and props.get("node.name") != "auto_null":
                params = (o.get("info") or {}).get("params") or {}
                vol = next((p for p in params.get("Props", []) if "channelVolumes" in p), {})
                sinks.append({"id": o["id"], "node": props.get("node.name", ""),
                              "name": props.get("node.description") or props.get("node.nick") or props.get("node.name", ""),
                              "airplay": props.get("node.name", "").startswith("raop_sink."),
                              "volumes": vol.get("channelVolumes") or [], "mute": bool(vol.get("mute"))})
        sinks.sort(key=lambda s: s["name"].lower())
        cur = next((s for s in sinks if s["node"] == default), None)
        new_list = [{"id": s["id"], "name": s["name"], "airplay": s["airplay"]} for s in sinks]
        changed = new_list != self._list or (cur["id"] if cur else -1) != self._current
        self._list = new_list
        self._current = cur["id"] if cur else -1
        if cur and cur["volumes"] and self._held <= 0:
            # wpctl's scale: the cube root of PipeWire's own volume, as ears hear it
            v = round((sum(cur["volumes"]) / len(cur["volumes"])) ** (1 / 3), 3)
            if abs(v - self._volume) > 0.005 or cur["mute"] != self._muted:
                self._volume, self._muted = v, cur["mute"]
                changed = True
        self._held -= 1
        air = self._read_airplay()
        if air != self._airplay:
            self._airplay, changed = air, True
        if changed:
            self.changed.emit()

    def _read_airplay(self):
        try:
            return AIRPLAY.read_text().strip() == "on"
        except OSError:
            return False

    # -- changing it -------------------------------------------------------------------
    @Slot(int)
    def choose(self, sink_id):
        QProcess.startDetached("wpctl", ["set-default", str(sink_id)])
        self._current = sink_id
        self.changed.emit()
        QTimer.singleShot(400, self.refresh)

    @Slot(float)
    def setVolume(self, v):
        if self._current < 0:
            return
        self._volume = max(0.0, min(1.0, v))
        self._pending = self._volume
        self._held = 2          # the next refreshes may still show the old volume
        if not self._send.isActive():
            self._send.start()
        self.changed.emit()

    def _send_volume(self):
        if self._pending is None or self._current < 0:
            return
        QProcess.startDetached("wpctl", ["set-volume", str(self._current), f"{self._pending:.3f}"])
        if self._muted and self._pending > 0:
            QProcess.startDetached("wpctl", ["set-mute", str(self._current), "0"])
            self._muted = False
        self._pending = None

    @Slot(bool)
    def setAirplay(self, on):
        try:
            AIRPLAY.parent.mkdir(parents=True, exist_ok=True)
            AIRPLAY.write_text(("on" if on else "off") + "\n")
        except OSError:
            return
        self._airplay = on
        self.changed.emit()

    def _name(self):
        return next((s["name"] for s in self._list if s["id"] == self._current), "")

    speakers = Property("QVariantList", lambda self: self._list, notify=changed)
    current = Property(int, lambda self: self._current, notify=changed)
    name = Property(str, _name, notify=changed)
    volume = Property(float, lambda self: self._volume, notify=changed)
    muted = Property(bool, lambda self: self._muted, notify=changed)
    airplay = Property(bool, lambda self: self._airplay, notify=changed)
