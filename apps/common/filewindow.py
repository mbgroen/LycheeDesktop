"""The file window of the system (the file chooser portal), as other apps show it."""

import os
import time
from pathlib import Path

from gi.repository import Gio, GLib
from PySide6.QtCore import QObject

PORTAL = "org.freedesktop.portal.Desktop"


class FileWindow(QObject):
    """One question at a time: open(), folder() or save(), then chosen(path) or problem(text).
    Nothing is called when the window is closed without choosing."""

    def __init__(self, parent, chosen, problem):
        super().__init__(parent)
        self._chosen, self._problem = chosen, problem
        self._signal = 0

    def open(self, title, button, kind=None, folder=None, several=False):
        """kind: (its name, a file type or a pattern as *.txt), to show only those files; folder: where to start;
        several: more than one may be chosen, and chosen() is called for each."""
        options = {"multiple": GLib.Variant("b", True)} if several else {}
        if kind:
            name, mime = kind
            options["filters"] = GLib.Variant("a(sa(us))", [(name, [(0 if "*" in mime else 1, mime)])])
        self._ask("OpenFile", title, button, options, folder)

    def folder(self, title, button, folder=None):
        """Choosing a folder instead of a file."""
        self._ask("OpenFile", title, button, {"directory": GLib.Variant("b", True)}, folder)

    def save(self, title, button, name):
        self._ask("SaveFile", title, button, {"current_name": GLib.Variant("s", name)})

    def _ask(self, method, title, button, options, folder=None):
        if self._signal:
            return
        try:
            # Kept: without someone holding it the connection closes, and the answer never comes
            bus = self._bus = Gio.bus_get_sync(Gio.BusType.SESSION)
            token = "lychee%d" % time.monotonic_ns()
            request = "/org/freedesktop/portal/desktop/request/%s/%s" % (bus.get_unique_name()[1:].replace(".", "_"), token)
            options = {**options, "handle_token": GLib.Variant("s", token), "accept_label": GLib.Variant("s", button),
                       "current_folder": GLib.Variant("ay", os.fsencode(folder or Path.home()) + b"\0")}
            self._signal = bus.signal_subscribe(PORTAL, "org.freedesktop.portal.Request", "Response", request, None,
                                                Gio.DBusSignalFlags.NONE, self._answer)
            bus.call(PORTAL, "/org/freedesktop/portal/desktop", "org.freedesktop.portal.FileChooser", method,
                     GLib.Variant("(ssa{sv})", ("", title, options)), None, Gio.DBusCallFlags.NONE, -1, None, self._asked)
        except GLib.Error as e:
            self._end()
            self._problem(e.message)

    def _end(self):
        if self._signal:
            self._bus.signal_unsubscribe(self._signal)
        self._signal = 0

    def _asked(self, bus, result):
        try:
            bus.call_finish(result)
        except GLib.Error as e:
            self._end()
            self._problem(e.message)

    def _answer(self, _bus, _sender, _path, _interface, _name, params):
        self._end()
        code, results = params.unpack()
        uris = results.get("uris") or []
        for uri in uris if code == 0 else ():
            path = Gio.File.new_for_uri(uri).get_path()
            if path:
                self._chosen(path)
