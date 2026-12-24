#!/usr/bin/env python3
"""What the login screen tells a screen reader: the list of people, who is
chosen and the password field. Asks the accessibility bus itself (Raspberry Pi
OS Lite has no Atspi library for Python). Run by tools/login-test.sh."""
import sys

from gi.repository import Gio, GLib

SELECTED = 23        # ATSPI_STATE_SELECTED


def call(bus, name, path, interface, method, args=None):
    return bus.call_sync(name, path, interface, method, args, None, Gio.DBusCallFlags.NONE, 3000, None).unpack()


session = Gio.bus_get_sync(Gio.BusType.SESSION)
address = call(session, "org.a11y.Bus", "/org/a11y/bus", "org.a11y.Bus", "GetAddress")[0]
bus = Gio.DBusConnection.new_for_address_sync(
    address, Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION, None, None)

found = []


def walk(name, path, depth=0):
    if depth > 30:
        return
    accessible = "org.a11y.atspi.Accessible"
    try:
        role = call(bus, name, path, accessible, "GetRoleName")[0]
        label = call(bus, name, path, "org.freedesktop.DBus.Properties", "Get",
                     GLib.Variant("(ss)", (accessible, "Name")))[0]
        states = call(bus, name, path, accessible, "GetState")[0]
        children = call(bus, name, path, accessible, "GetChildren")[0]
    except GLib.Error:
        return
    if role in ("list", "list item", "password text", "text"):
        chosen = bool(states[SELECTED // 32] >> (SELECTED % 32) & 1)
        found.append((role, label, chosen))
    for child_name, child_path in children:
        walk(child_name, child_path, depth + 1)


walk("org.a11y.atspi.Registry", "/org/a11y/atspi/accessible/root")
for role, label, chosen in found:
    print(f"    {role} | {label}" + (" | selected" if chosen else ""))
items = [f for f in found if f[0] == "list item"]
if len(items) != 3 or sum(f[2] for f in items) != 1:
    print("FAIL a screen reader does not get three people with one of them chosen")
    sys.exit(1)
