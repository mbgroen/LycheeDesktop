"""Settings → Default apps: which app opens what, and what happens when a drive is
plugged in. Neither needs root: the default apps are in ~/.config/mimeapps.list, and
session/lychee-drives, which the shell runs, reads ~/.config/lychee/drives.json."""

import json
import subprocess
import sys
from pathlib import Path

from gi.repository import Gio, GLib
from PySide6.QtCore import QObject, Property, Signal, Slot

from lychee_app import _

CONFIG = Path.home() / ".config" / "lychee"
# Pages of Settings that became apps: a search still finds them, and settings.py --drives opens them
APPS = {name: Path(__file__).resolve().parents[1] / name / f"{name}.py" for name in ("backup", "drives")}
MARKET = Path(__file__).resolve().parents[1] / "market" / "market.py"

# Each kind: the file types it stands for. The first one that has an app decides
# what the page shows; a choice is set for every type the app can open.
KINDS = {
    "web": ["x-scheme-handler/https", "x-scheme-handler/http", "text/html", "application/xhtml+xml"],
    "mail": ["x-scheme-handler/mailto"],
    "music": ["audio/mpeg", "audio/flac", "audio/mp4", "audio/ogg", "audio/x-vorbis+ogg", "audio/x-opus+ogg",
              "audio/x-wav", "audio/vnd.wave", "audio/aac", "audio/x-ms-wma", "audio/x-aiff"],
    "video": ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/mpeg", "video/x-msvideo",
              "video/vnd.avi", "video/x-ms-wmv", "video/ogg", "video/mp2t", "video/3gpp"],
    "pictures": ["image/png", "image/jpeg", "image/gif", "image/webp", "image/bmp", "image/tiff",
                 "image/heif", "image/avif"],
    "pdf": ["application/pdf"],
    "text": ["text/plain", "text/markdown", "text/x-log"],
}


class DefaultApps(QObject):
    changed = Signal()
    failed = Signal(str)

    def __init__(self):
        super().__init__()
        self._types = None
        self._type = ""

    @staticmethod
    def _apps(mime):
        """The apps that say they open this type, without hidden ones."""
        return [a for a in Gio.AppInfo.get_recommended_for_type(mime) if a.get_id() and a.should_show()]

    @staticmethod
    def _default(mime):
        app = Gio.AppInfo.get_default_for_type(mime, False)
        return app if app and app.get_id() else None

    @staticmethod
    def _options(apps):
        seen, out = set(), []
        for app in apps:
            if app.get_id() not in seen:
                seen.add(app.get_id())
                out.append({"value": app.get_id(), "label": app.get_display_name()})
        return out

    def _kind(self, key):
        types = KINDS[key]
        current = next(filter(None, map(self._default, types)), None)
        apps = [a for t in types for a in self._apps(t)]
        if current:                           # also when it is a hidden one, such as x-www-browser
            apps.insert(0, current)
        options = sorted(self._options(apps), key=lambda o: o["label"].lower())
        return {"value": current.get_id() if current else "", "options": options}

    def _set(self, app_id, types):
        """Makes an app the default for these types."""
        app = next((a for a in Gio.AppInfo.get_all() if a.get_id() == app_id), None)
        try:
            if app is None:
                raise GLib.Error(_("this app is not installed any more"))
            for mime in types:
                app.set_as_default_for_type(mime)
        except GLib.Error as e:
            self.failed.emit(_("That did not work: %s") % e.message)
        self.changed.emit()

    @Slot(str, str)
    def setKind(self, key, app_id):
        types = [t for t in KINDS.get(key, []) if app_id in [a.get_id() for a in self._apps(t)]]
        if types:
            self._set(app_id, types)

    # -- one file type -----------------------------------------------------------
    def _all_types(self):
        """Every type some app can open, with its name: "MP3 audio (audio/mpeg)"."""
        if self._types is None:
            types = {t for a in Gio.AppInfo.get_all() for t in a.get_supported_types() or []
                     if "/" in t and not t.startswith("x-scheme-handler/") and "*" not in t}
            self._types = sorted(({"value": t, "label": f"{Gio.content_type_get_description(t)} ({t})"}
                                  for t in types), key=lambda o: o["label"].lower())
        return self._types

    @Slot(str)
    def chooseType(self, mime):
        self._type = mime
        self.changed.emit()

    def _own_choice(self):
        """Did you choose an app for this type yourself?"""
        own = GLib.KeyFile()
        try:
            own.load_from_file(GLib.get_user_config_dir() + "/mimeapps.list", GLib.KeyFileFlags.NONE)
            return bool(own.get_string("Default Applications", self._type))
        except GLib.Error:
            return False

    def _type_state(self):
        if not self._type:
            return {"type": "", "value": "", "options": [], "own": False}
        current = self._default(self._type)
        apps = ([current] if current else []) + self._apps(self._type)
        others = sorted((a for a in Gio.AppInfo.get_all()
                         if a.should_show() and (a.supports_files() or a.supports_uris())),
                        key=lambda a: a.get_display_name().lower())
        return {"type": self._type, "value": current.get_id() if current else "",
                "options": self._options(apps + others), "own": self._own_choice()}

    @Slot(str)
    def setType(self, app_id):
        if self._type:
            self._set(app_id, [self._type])

    @Slot()
    def resetType(self):
        if self._type:
            Gio.AppInfo.reset_type_associations(self._type)
            self.changed.emit()

    # -- when a drive is plugged in (session/lychee-drives reads it) --------------
    def _plugged(self):
        try:
            value = json.loads((CONFIG / "drives.json").read_text()).get("plugged")
        except (OSError, ValueError, AttributeError):
            value = None
        return value if value in ("open", "nothing") else "tell"

    @Slot(str)
    def setPlugged(self, value):
        if value in ("open", "tell", "nothing"):
            CONFIG.mkdir(parents=True, exist_ok=True)
            (CONFIG / "drives.json").write_text(json.dumps({"plugged": value}, indent=2))
            self.changed.emit()

    # -- the apps that were pages here --------------------------------------------
    @Slot(str)
    def openApp(self, name):
        if name in APPS:
            subprocess.Popen([sys.executable, str(APPS[name])], start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    @Slot()
    def openUpdates(self):
        subprocess.Popen([sys.executable, str(MARKET), "--updates"], start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    plugged = Property(str, _plugged, notify=changed)
    kinds = Property("QVariantMap", lambda self: {k: self._kind(k) for k in KINDS}, notify=changed)
    types = Property("QVariantList", _all_types, constant=True)
    type = Property("QVariantMap", _type_state, notify=changed)
