#!/usr/bin/env python3
"""A pretend logind and UPower for tools/sleep-test.sh, on a system bus of its own. It
"sleeps" the way the real one does: it tells everybody, waits until who asked for that is
ready (at most five seconds), sleeps for a second and tells that it is awake again. At the
moment it would sleep it takes a picture of the screens and writes a line in the log.

    logind.py <folder>        writes <folder>/sleeps; reads <folder>/lid (open or closed)
"""
import os
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import Gio, GLib

OUT = Path(sys.argv[1])
LOG = OUT / "sleeps"
LID = OUT / "lid"
XML = """<node>
<interface name="org.freedesktop.login1.Manager">
  <method name="Inhibit"><arg direction="in" type="s"/><arg direction="in" type="s"/><arg direction="in" type="s"/>
    <arg direction="in" type="s"/><arg direction="out" type="h"/></method>
  <method name="GetSession"><arg direction="in" type="s"/><arg direction="out" type="o"/></method>
  <method name="GetSessionByPID"><arg direction="in" type="u"/><arg direction="out" type="o"/></method>
  <method name="Suspend"><arg direction="in" type="b"/></method>
  <signal name="PrepareForSleep"><arg type="b"/></signal>
  <property name="LidClosed" type="b" access="read"/>
</interface>
<interface name="org.freedesktop.login1.Session"><property name="Id" type="s" access="read"/></interface>
<interface name="org.freedesktop.UPower"><property name="LidIsClosed" type="b" access="read"/></interface>
</node>"""
MANAGER, SESSION, UPOWER = Gio.DBusNodeInfo.new_for_xml(XML).interfaces
delays = []          # our ends of the pipes of who wants to be ready first
asleep = False
bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)


def closed():
    return LID.read_text().strip() == "closed"


def signal(path, interface, name, value):
    bus.emit_signal(None, path, interface, name, value)


def ready(fd):
    """The other end is closed: no longer in the way."""
    try:
        return os.read(fd, 1) == b""
    except BlockingIOError:
        return False


def suspend():
    global asleep
    if asleep:
        return
    asleep, asked = True, time.monotonic()
    signal("/org/freedesktop/login1", "org.freedesktop.login1.Manager", "PrepareForSleep", GLib.Variant("(b)", (True,)))

    def wait():
        waited = time.monotonic() - asked
        for fd in [fd for fd in delays if ready(fd)]:
            delays.remove(fd)
            os.close(fd)
        if delays and waited < 5:
            return True
        n = len(LOG.read_text().splitlines()) + 1
        subprocess.run(["grim", str(OUT / f"sleep-{n}.png")], stderr=subprocess.DEVNULL)
        with LOG.open("a") as log:
            log.write(f"{waited:.1f} {'late' if waited >= 5 else 'ready'}\n")
        GLib.timeout_add(1000, wake)
        return False
    GLib.timeout_add(20, wait)


def wake():
    global asleep
    asleep = False
    signal("/org/freedesktop/login1", "org.freedesktop.login1.Manager", "PrepareForSleep", GLib.Variant("(b)", (False,)))
    return False


def called(_bus, _who, _path, _interface, method, args, call):
    if method == "Suspend":
        call.return_value(None)
        suspend()
    elif method == "Inhibit":
        what, _name, _why, mode = args.unpack()
        mine, theirs = os.pipe()
        os.set_blocking(mine, False)
        if mode == "delay" and "sleep" in what:
            delays.append(mine)
        fds = Gio.UnixFDList.new()
        fds.append(theirs)
        os.close(theirs)
        call.return_value_with_unix_fd_list(GLib.Variant("(h)", (0,)), fds)
    else:
        call.return_value(GLib.Variant("(o)", ("/org/freedesktop/login1/session/_1",)))


def get(_bus, _who, _path, _interface, name):
    return GLib.Variant("s", "1") if name == "Id" else GLib.Variant("b", closed())


LOG.write_text("")
LID.write_text("open")
bus.register_object("/org/freedesktop/login1", MANAGER, called, get, None)
bus.register_object("/org/freedesktop/login1/session/_1", SESSION, None, get, None)
bus.register_object("/org/freedesktop/UPower", UPOWER, None, get, None)
was = False


def look():
    global was
    if closed() != was:
        was = not was
        signal("/org/freedesktop/UPower", "org.freedesktop.DBus.Properties", "PropertiesChanged",
               GLib.Variant("(sa{sv}as)", ("org.freedesktop.UPower", {"LidIsClosed": GLib.Variant("b", was)}, [])))
    return True


GLib.timeout_add(50, look)
Gio.bus_own_name_on_connection(bus, "org.freedesktop.login1", Gio.BusNameOwnerFlags.NONE, None, None)
Gio.bus_own_name_on_connection(bus, "org.freedesktop.UPower", Gio.BusNameOwnerFlags.NONE, None, None)
GLib.MainLoop().run()
