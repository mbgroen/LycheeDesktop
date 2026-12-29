"""A program that says it plays what is in a file, over MPRIS: player.py <name> <file>."""

import json
import sys
import time

from gi.repository import Gio, GLib

name, path = sys.argv[1:]
PATH, PLAYER = "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player"
XML = f"""<node><interface name="{PLAYER}"><property name="PlaybackStatus" type="s" access="read"/>
<property name="Metadata" type="a{{sv}}" access="read"/><property name="Position" type="x" access="read"/></interface></node>"""
began, told = time.monotonic(), None


def metadata():
    now = told or {}
    m = {"xesam:title": GLib.Variant("s", now.get("title", "")), "xesam:artist": GLib.Variant("as", [now.get("artist", "")]),
         "xesam:album": GLib.Variant("s", now.get("album", ""))}
    if now.get("duration"):
        m["mpris:length"] = GLib.Variant("x", int(now["duration"] * 1e6))
    return GLib.Variant("a{sv}", m)


def value(_bus, _sender, _path, _interface, prop):
    if prop == "Position":
        return GLib.Variant("x", int(((told or {}).get("position", 0) + time.monotonic() - began) * 1e6))
    return metadata() if prop == "Metadata" else GLib.Variant("s", "Playing")


def look():
    global told, began
    try:
        now = json.load(open(path))
    except (OSError, ValueError):
        return True
    if now != told:
        told, began = now, time.monotonic()
        bus.emit_signal(None, PATH, "org.freedesktop.DBus.Properties", "PropertiesChanged",
                        GLib.Variant("(sa{sv}as)", (PLAYER, {"Metadata": metadata()}, [])))
    return True


bus = Gio.bus_get_sync(Gio.BusType.SESSION)
bus.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], None, value, None)
look()
Gio.bus_own_name_on_connection(bus, "org.mpris.MediaPlayer2." + name, Gio.BusNameOwnerFlags.NONE, None, None)
GLib.timeout_add(100, look)
GLib.MainLoop().run()
