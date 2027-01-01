"""Where the sound goes: the speakers PipeWire knows (HDMI, headphones, USB,
Bluetooth, AirPlay), the one chosen, and its volume.

This is the same setting as the quick panel's Sound list, so both always show
the same speaker and volume:
- choosing one sets PipeWire's default output (`wpctl set-default`), as the
  panel does; WirePlumber remembers it
- the volume is that of the speaker itself (`wpctl set-volume`). For an AirPlay
  speaker PipeWire sends it to the device, so its own volume moves along; the
  AirPlay helper sees to it that the speaker has one, and hears it when someone
  turns the knob on the speaker
- AirPlay speakers are found while ~/.config/lychee/airplay says "on"; the
  shell watches that file and starts or stops the AirPlay helper
- Macs and Apple TVs refuse AirPlay from devices outside their own Apple account
  unless told otherwise; the chosen speaker is asked once (never the others) and
  marked, so you get a message with the setting instead of silence
- a speaker that asks for a password gets it once: Music checks it with the
  speaker and keeps it in ~/.config/lychee/airplay-passwords
- when the speaker that plays goes away, the music stops: PipeWire would move it
  to another speaker, maybe in another room
"""

import hashlib
import json
import os
import re
import socket
import threading
import time
from pathlib import Path

from PySide6.QtCore import QObject, QProcess, QTimer, Property, Signal, Slot

from lychee_app import _

AIRPLAY = Path.home() / ".config" / "lychee" / "airplay"
# Macs, Apple TVs and HomePods only accept AirPlay 2, with a pairing PipeWire
# cannot do (they answer 403). session/lychee-airplay marks them with
# lychee.airplay = "2", and Music and the quick panel leave them out. AirPlay 1
# speakers (receivers, AirPort Express, speakers of other makes) show and play.
# Passwords of speakers that ask for one, {"Host-Name.local": "password"}; only
# the user can read it. session/lychee-airplay hands them to PipeWire.
PASSWORDS = Path.home() / ".config" / "lychee" / "airplay-passwords"
# A first question that every AirPlay speaker answers; 403 means it does not let
# this Pi play (Macs and Apple TVs allow only their own Apple account by default)
OPTIONS = (b"OPTIONS * RTSP/1.0\r\nCSeq: 1\r\nUser-Agent: LycheeDesktop-Music/1.0\r\n"
           b"Client-Instance: 4C59434845450001\r\nDACP-ID: 4C59434845450001\r\nActive-Remote: 1\r\n\r\n")


def address(node):
    """raop_sink.Name.local.192.168.0.12.7000 → ("192.168.0.12", 7000)"""
    parts = node.split(".")
    try:
        return ".".join(parts[-5:-1]), int(parts[-1])
    except ValueError:
        return None


def hostname(node):
    """raop_sink.Name.local.192.168.0.12.7000 → "Name.local" (as PipeWire's rules see it)"""
    parts = node.split(".")
    return ".".join(parts[1:-5])


def load_passwords():
    try:
        data = json.loads(PASSWORDS.read_text())
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def ask_speaker(where, password=""):
    """Sends OPTIONS, and again with the password when the speaker asks for one
    (Digest, as PipeWire does it, with the user name "iTunes"). Returns the status code."""
    with socket.create_connection(where, timeout=3) as s:
        s.sendall(OPTIONS)
        reply = s.recv(1000).decode("latin-1", "replace")
        code = reply.split("\r\n")[0].split(" ")[1] if " " in reply else ""
        if code != "401" or not password:
            return code
        head = next((l for l in reply.split("\r\n") if l.lower().startswith("www-authenticate:")), "")
        fields = dict(re.findall(r'(\w+)="([^"]*)"', head))
        if "digest" in head.lower():
            ha1 = hashlib.md5(f"iTunes:{fields.get('realm', '')}:{password}".encode()).hexdigest()
            ha2 = hashlib.md5(b"OPTIONS:*").hexdigest()
            resp = hashlib.md5(f"{ha1}:{fields.get('nonce', '')}:{ha2}".encode()).hexdigest()
            auth = (f'Digest username="iTunes", realm="{fields.get("realm", "")}", '
                    f'nonce="{fields.get("nonce", "")}", uri="*", response="{resp}"')
        else:
            import base64
            auth = "Basic " + base64.b64encode(f"iTunes:{password}".encode()).decode()
        again = OPTIONS.replace(b"CSeq: 1", b"CSeq: 2").replace(b"\r\n\r\n", f"\r\nAuthorization: {auth}\r\n\r\n".encode())
        s.sendall(again)
        reply = s.recv(1000).decode("latin-1", "replace")
        return reply.split("\r\n")[0].split(" ")[1] if " " in reply else ""


def answer(node, password=None):
    """'ok', 'refused' (403: not allowed at all), 'password' (401: asks for one),
    'wrong' (the password we have is not right) or 'gone', for one AirPlay speaker."""
    where = address(node)
    if not where:
        return "ok"
    if password is None:
        password = load_passwords().get(hostname(node), "")
    try:
        code = ask_speaker(where, password)
    except OSError:
        return "gone"
    if code == "403":
        return "refused"
    if code == "401":
        return "wrong" if password else "password"
    return "ok"


class Speakers(QObject):
    changed = Signal()
    warn = Signal(str)
    needsPassword = Signal(str, str, bool)    # speaker name, node, was the one we had wrong
    passwordSaved = Signal(str)               # speaker name
    lost = Signal()          # the speaker that played went away: stop, never move on

    ARRIVES = 6              # seconds that a choice gets to arrive on a busy Pi

    def __init__(self):
        super().__init__()
        self._list = []          # [{id, name, airplay}]
        self._current = -1       # id of the chosen speaker
        self._volume = 0.0
        self._known = True       # is its volume known?
        self._muted = False
        self._airplay = self._read_airplay()
        self._answers = {}       # AirPlay node name → ok / refused / password / gone
        self._nodes = {}         # sink id → node name
        self._node = ""          # node name of the chosen speaker
        self._configured = ""    # node name of the choice, as PipeWire told it last
        # A choice takes a moment to arrive. Until PipeWire tells it, what it still says about the speaker
        # before is old news: following that would send the music back to the other room, and here again
        self._choice = ""        # node name of a choice that is on its way
        self._before = set()     # what PipeWire may still say meanwhile
        self._until = 0.0        # and for how long that is believed
        self._asked = -1         # sink id that wpctl is busy with
        self._default = QProcess(self)
        self._default.finished.connect(self._default_set)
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
        chosen, fallback = "", ""
        sinks = []
        for o in objects:
            props = (o.get("info") or {}).get("props") or {}
            if o.get("type") == "PipeWire:Interface:Metadata" and (o.get("props") or {}).get("metadata.name") == "default":
                # default.configured.audio.sink is what someone chose (here or in the
                # quick panel); default.audio.sink can be PipeWire's own stand-in
                # when that one is gone, which this app never follows
                for m in o.get("metadata") or []:
                    v = m.get("value")
                    v = v.get("name", "") if isinstance(v, dict) else str(v or "")
                    if m.get("key") == "default.configured.audio.sink":
                        chosen = v
                    elif m.get("key") == "default.audio.sink":
                        fallback = v
            elif (props.get("media.class") == "Audio/Sink" and props.get("node.name") != "auto_null"
                  and str(props.get("lychee.airplay", "")) != "2"):   # PipeWire may give it as a number
                params = (o.get("info") or {}).get("params") or {}
                vol = next((p for p in params.get("Props", []) if "channelVolumes" in p), {})
                sinks.append({"id": o["id"], "node": props.get("node.name", ""),
                              "name": props.get("node.description") or props.get("node.nick") or props.get("node.name", ""),
                              "airplay": props.get("node.name", "").startswith("raop_sink."),
                              "volumes": vol.get("channelVolumes") or [], "mute": bool(vol.get("mute"))})
        sinks.sort(key=lambda s: s["name"].lower())
        self._configured = chosen
        if self._choice:
            busy = self._default.state() != QProcess.NotRunning
            if time.monotonic() < self._until and (busy or chosen in self._before):
                chosen = self._choice
                QTimer.singleShot(400, self.refresh)
            else:
                self._choice = ""
        # A hidden (AirPlay 2) speaker that is chosen counts as none: Music then plays nowhere
        cur = next((s for s in sinks if s["node"] == (chosen or fallback)), None)
        self._nodes = {s["id"]: s["node"] for s in sinks}
        # Only the chosen speaker is asked: the others hear nothing from this Pi
        # until someone picks them
        if cur and cur["airplay"] and cur["node"] not in self._answers:
            self._ask(cur["node"])
        # The chosen speaker went away (switched off, out of range, AirPlay off):
        # the player is told, and stops; it never moves on to another speaker
        new_node = cur["node"] if cur else ""
        if self._node and not new_node:
            self.lost.emit()
        if new_node != self._node:
            self._node = new_node
            changed = True
        new_list = [{"id": s["id"], "name": s["name"], "airplay": s["airplay"],
                     "refused": self._answers.get(s["node"]) == "refused",
                     "locked": self._answers.get(s["node"]) in ("password", "wrong")} for s in sinks]
        changed = new_list != self._list or (cur["id"] if cur else -1) != self._current
        self._list = new_list
        self._current = cur["id"] if cur else -1
        # PipeWire only shows the volume of an AirPlay speaker once it has played (the AirPlay
        # helper gave it one before). Until then none is shown, and not that of the speaker before
        known = not (cur and cur["airplay"] and not cur["volumes"])
        if known != self._known:
            self._known, changed = known, True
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

    # -- does an AirPlay speaker let this Pi play? ---------------------------------------
    def _ask(self, node, tell=False):
        self._answers.setdefault(node, "asking")

        def work():
            result = answer(node)
            self._answers[node] = result
            self._list = [dict(s, refused=result == "refused", locked=result in ("password", "wrong"))
                          if self._nodes.get(s["id"]) == node else s for s in self._list]
            self.changed.emit()
            if tell or (self._nodes.get(self._current) == node):
                self._tell(node, result)
        threading.Thread(target=work, daemon=True).start()

    def _tell(self, node, result):
        name = next((s["name"] for s in self._list if self._nodes.get(s["id"]) == node), "")
        if result == "refused":
            self.warn.emit(_("%1 does not let this Pi play. Look in its settings, or its app, for who may use AirPlay, and allow everyone in the network.").replace("%1", name))
        elif result in ("password", "wrong"):
            self.needsPassword.emit(name, node, result == "wrong")

    @Slot(str, str)
    def setPassword(self, node, password):
        """Checks the password with the speaker, then keeps it; the AirPlay helper
        starts again with it (session/lychee-airplay watches the file)."""
        name = next((s["name"] for s in self._list if self._nodes.get(s["id"]) == node), "")

        def work():
            result = answer(node, password)
            if result == "wrong":
                self.needsPassword.emit(name, node, True)
                return
            if result != "ok":
                self._tell(node, result)
                return
            data = load_passwords()
            data[hostname(node)] = password
            try:
                PASSWORDS.parent.mkdir(parents=True, exist_ok=True)
                fd = os.open(PASSWORDS, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
                with os.fdopen(fd, "w") as f:
                    json.dump(data, f, indent=1)
                os.chmod(PASSWORDS, 0o600)
            except OSError:
                return
            self._answers[node] = "ok"
            self._list = [dict(s, locked=False) if self._nodes.get(s["id"]) == node else s for s in self._list]
            self.changed.emit()
            self.passwordSaved.emit(name)
        threading.Thread(target=work, daemon=True).start()

    @Slot()
    def recheck(self):
        """Asks the chosen AirPlay speaker again (its setting may have changed)."""
        node = self._nodes.get(self._current, "")
        if node.startswith("raop_sink.") and self._answers.get(node) != "asking":
            self._ask(node)

    # -- changing it -------------------------------------------------------------------
    @Slot(int)
    def choose(self, sink_id):
        node = self._nodes.get(sink_id, "")
        if not self._choice:
            self._before = {self._configured}
        elif self._choice != node:
            self._before.add(self._choice)
        self._before.discard(node)
        self._choice, self._until = node, time.monotonic() + self.ARRIVES
        self._current, self._node = sink_id, node
        self._set_default()
        self.changed.emit()
        if node.startswith("raop_sink."):
            self._ask(node, tell=True)     # ask again: its setting may have changed
        QTimer.singleShot(400, self.refresh)

    def _set_default(self):
        """One at a time, so the last click also arrives last."""
        if self._default.state() == QProcess.NotRunning:
            self._asked = self._current
            self._default.start("wpctl", ["set-default", str(self._asked)])

    def _default_set(self):
        if self._choice and self._current != self._asked:
            self._set_default()

    @Slot(float)
    def setVolume(self, v):
        if self._current < 0 or not self._known:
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
    node = Property(str, lambda self: self._node, notify=changed)
    volume = Property(float, lambda self: self._volume if self._known else 0.0, notify=changed)
    volumeKnown = Property(bool, lambda self: self._known, notify=changed)
    muted = Property(bool, lambda self: self._muted, notify=changed)
    airplay = Property(bool, lambda self: self._airplay, notify=changed)
    showAirplay = Property(bool, lambda self: True, constant=True)
