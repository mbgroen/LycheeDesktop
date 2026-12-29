"""Tells the desktop what Music plays and lets it be controlled (MPRIS, on D-Bus), so the
media keys of a keyboard work (shell/MediaKeys.qml). Qt dispatches GLib's events, so
this needs no loop of its own."""

import time

from gi.repository import Gio, GLib

PATH = "/org/mpris/MediaPlayer2"
NAME = "org.mpris.MediaPlayer2.lychee_music"
ROOT = "org.mpris.MediaPlayer2"
PLAYER = "org.mpris.MediaPlayer2.Player"

XML = f"""<node>
  <interface name="{ROOT}">
    <method name="Raise"/>
    <method name="Quit"/>
    <property name="CanQuit" type="b" access="read"/>
    <property name="CanRaise" type="b" access="read"/>
    <property name="HasTrackList" type="b" access="read"/>
    <property name="Identity" type="s" access="read"/>
    <property name="DesktopEntry" type="s" access="read"/>
    <property name="SupportedUriSchemes" type="as" access="read"/>
    <property name="SupportedMimeTypes" type="as" access="read"/>
  </interface>
  <interface name="{PLAYER}">
    <method name="Next"/>
    <method name="Previous"/>
    <method name="Pause"/>
    <method name="PlayPause"/>
    <method name="Stop"/>
    <method name="Play"/>
    <property name="PlaybackStatus" type="s" access="read"/>
    <property name="Metadata" type="a{{sv}}" access="read"/>
    <property name="Position" type="x" access="read"/>
    <signal name="Seeked"><arg name="Position" type="x"/></signal>
    <property name="CanGoNext" type="b" access="read"/>
    <property name="CanGoPrevious" type="b" access="read"/>
    <property name="CanPlay" type="b" access="read"/>
    <property name="CanPause" type="b" access="read"/>
    <property name="CanSeek" type="b" access="read"/>
    <property name="CanControl" type="b" access="read"/>
  </interface>
</node>"""


class Mpris:
    def __init__(self, player):
        self._player = player
        self._bus = None
        self._told = {}
        Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE, self._connected, None, None)
        self._at = (0.0, 0.0)         # how far it was, and when
        player.changed.connect(self._changed)
        player.position.connect(self._moved)

    def _connected(self, bus, _name):
        self._bus = bus
        for interface in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
            bus.register_object(PATH, interface, self._call, self._get, None)

    def _call(self, _bus, _sender, _path, _interface, method, _args, invocation):
        p, playing = self._player, self._player.state in ("playing", "loading")
        if method == "PlayPause" or (method == "Play" and not playing) or (method == "Pause" and playing):
            p.toggle()
        elif method == "Stop":
            p.stop()
        elif method == "Next":
            p.next()
        elif method == "Previous":
            p.previous()
        invocation.return_value(None)      # Raise and Quit: not offered

    def _properties(self):
        p, now = self._player, self._player.now
        metadata = {"mpris:trackid": GLib.Variant("o", f"{PATH}/Track/{max(0, p.index)}"),
                    "xesam:title": GLib.Variant("s", str(now.get("title", ""))),
                    "xesam:artist": GLib.Variant("as", [str(now["artist"])] if now.get("artist") else [])}
        if now.get("album"):
            metadata["xesam:album"] = GLib.Variant("s", str(now["album"]))
        if p.duration > 0 and now.get("kind") != "radio":
            metadata["mpris:length"] = GLib.Variant("x", int(p.duration * 1e6))
        return {
            "PlaybackStatus": GLib.Variant("s", {"playing": "Playing", "loading": "Playing",
                                                 "paused": "Paused"}.get(p.state, "Stopped")),
            "Metadata": GLib.Variant("a{sv}", metadata if now else {}),
            "CanGoNext": GLib.Variant("b", bool(p.hasNext)),
            "CanGoPrevious": GLib.Variant("b", p.index >= 0),
            "CanPlay": GLib.Variant("b", p.index >= 0),
            "CanPause": GLib.Variant("b", p.index >= 0),
            "CanSeek": GLib.Variant("b", False),
            "CanControl": GLib.Variant("b", True),
        }

    def _get(self, _bus, _sender, _path, interface, name):
        if name == "Position":       # not in _properties: it changes all the time, and is only asked for
            return GLib.Variant("x", int(self._player.elapsed * 1e6))
        if interface == PLAYER:
            return self._properties().get(name)
        return {"CanQuit": GLib.Variant("b", False), "CanRaise": GLib.Variant("b", False),
                "HasTrackList": GLib.Variant("b", False), "Identity": GLib.Variant("s", "Music"),
                "DesktopEntry": GLib.Variant("s", "lychee-music"),
                "SupportedUriSchemes": GLib.Variant("as", []),
                "SupportedMimeTypes": GLib.Variant("as", [])}.get(name)

    def _moved(self):
        """Tells a jump in the song; who shows how far it is counts on by itself."""
        now, (was, then) = (self._player.elapsed, time.monotonic()), self._at
        self._at = now
        if self._bus and self._player.state == "playing" and self._player.duration > 0 \
                and abs(now[0] - was - (now[1] - then)) > 2:
            self._bus.emit_signal(None, PATH, PLAYER, "Seeked", GLib.Variant("(x)", (int(now[0] * 1e6),)))

    def _changed(self):
        if self._bus is None:
            return
        now = self._properties()
        new = {k: v for k, v in now.items() if self._told.get(k) != v.print_(True)}
        if not new:
            return
        self._told.update({k: v.print_(True) for k, v in new.items()})
        self._bus.emit_signal(None, PATH, "org.freedesktop.DBus.Properties", "PropertiesChanged",
                              GLib.Variant("(sa{sv}as)", (PLAYER, new, [])))
