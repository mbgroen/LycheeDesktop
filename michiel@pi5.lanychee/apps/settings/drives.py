"""Settings → Default apps (which app opens what) and Settings → Drives (USB
drives, sticks and memory cards). Neither needs root: the default apps are in
~/.config/mimeapps.list, and UDisks does the work on drives (see
apps/common/udisks.py, which also decides which drives are never touched)."""

import json
import subprocess
import threading
from pathlib import Path

from gi.repository import Gio, GLib
from PySide6.QtCore import QLocale, QObject, QTimer, Property, Signal, Slot

from lychee_app import _
from udisks import DriveError, FORMATS, UDisks

CONFIG = Path.home() / ".config" / "lychee"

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


def size_text(n):
    return QLocale().formattedDataSize(int(n), 1, QLocale.DataSizeTraditionalFormat)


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

    kinds = Property("QVariantMap", lambda self: {k: self._kind(k) for k in KINDS}, notify=changed)
    types = Property("QVariantList", _all_types, constant=True)
    type = Property("QVariantMap", _type_state, notify=changed)


class Drives(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    read = Signal()                          # the drives were read again
    _signal = Signal()                       # UDisks said something
    _read = Signal("QVariantList", "QVariantList")
    _finished = Signal(str, str, str)        # what, error code ("" when it worked), text

    def __init__(self):
        super().__init__()
        self._drives, self._formats = [], []
        self._busy = {}                      # {"id": drive, "what": "mount", "eject" or "format"}
        self._disks = None
        self._reading = self._again = False
        self._file = CONFIG / "drives.json"
        self._timer = QTimer(self, interval=400, singleShot=True)
        self._timer.timeout.connect(self.refresh)
        self._signal.connect(self._timer.start)
        self._read.connect(self._got)
        self._finished.connect(self._on_finished)

    @Slot()
    def open(self):
        """The page is shown: from now on keep the list up to date."""
        if self._disks is None:
            try:
                self._disks = UDisks()
                self._disks.watch(self._signal.emit)
            except GLib.Error as e:
                self.failed.emit(_("That did not work: %s") % e.message)
                return
        self.refresh()

    @Slot()
    def refresh(self):
        if self._disks is None:
            return
        if self._reading:                    # once more when this one is ready
            self._again = True
            return
        self._reading = True

        def work():
            try:
                drives = self._disks.drives()
            except DriveError:
                drives = []
            self._read.emit(drives, self._formats or self._disks.can_format())
        threading.Thread(target=work, daemon=True).start()

    def _got(self, drives, formats):
        self._reading = False
        self._formats = formats
        self._drives = [self._shown(d) for d in drives]
        self.changed.emit()
        self.read.emit()
        if self._again:
            self._again = False
            self.refresh()

    @staticmethod
    def _shown(drive):
        volumes = []
        for v in drive["volumes"]:
            size = size_text(v["size"])
            volumes.append({
                "path": v["path"], "mount": v["mount"], "locked": v["locked"], "fstype": v["fstype"],
                "name": v["label"] or _("No name"),
                "usage": _("%s free of %s") % (size_text(v["free"]), size) if v["free"] >= 0 else size,
                "fraction": 1 - v["free"] / max(1, v["size"]) if v["free"] >= 0 else -1,
            })
        return {"id": drive["id"], "device": drive["device"], "readOnly": drive["readOnly"],
                "title": drive["model"] or (_("Memory card") if drive["card"] else _("USB drive")),
                "size": size_text(drive["size"]), "volumes": volumes}

    # -- doing something, in a thread -------------------------------------------
    def _start(self, what, drive_id, job):
        if self._busy or self._disks is None:
            return
        self._busy = {"id": drive_id, "what": what}
        self.changed.emit()

        def work():
            try:
                self._finished.emit(what, "", job() or "")
            except DriveError as e:
                self._finished.emit(what, e.code, e.text)
            except Exception as e:           # never leave the page waiting
                self._finished.emit(what, "other", str(e))
        threading.Thread(target=work, daemon=True).start()

    def _on_finished(self, what, code, text):
        self._busy = {}
        if not code:
            if what == "open":
                self._show(text)
            elif what == "eject":
                self.done.emit(_("You can take the drive out."))
            elif what == "format":
                self.done.emit(_("The drive is formatted and ready to use."))
        else:
            self.failed.emit({
                "busy": _("A file or folder on the drive is still open. Close it and try again."),
                "changed": _("This drive has changed or is not there any more. Nothing was done."),
                "name": _("This name cannot be used on the drive. Use a shorter one, without special characters."),
                "readonly": _("This drive cannot be written to. Some memory cards have a lock switch."),
                "denied": _("You have no permission to do this."),
            }.get(code) or _("That did not work: %s") % text)
        self.changed.emit()
        self.refresh()

    @staticmethod
    def _show(folder):
        subprocess.Popen(["pcmanfm", folder], start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    @Slot(str, str)
    def openVolume(self, drive_id, volume):
        self._start("open", drive_id, lambda: self._disks.mount(volume))

    @Slot(str)
    def eject(self, drive_id):
        self._start("eject", drive_id, lambda: self._disks.eject(drive_id))

    @Slot(str, str, str)
    def format(self, drive_id, fstype, name):
        self._start("format", drive_id, lambda: self._disks.format_drive(drive_id, fstype, name))

    @Slot(str, result=int)
    def longestName(self, fstype):
        return FORMATS[fstype][2] if fstype in FORMATS else 11

    # -- when a drive is plugged in (session/lychee-drives reads it) --------------
    def _plugged(self):
        try:
            value = json.loads(self._file.read_text()).get("plugged")
        except (OSError, ValueError, AttributeError):
            value = None
        return value if value in ("open", "nothing") else "tell"

    @Slot(str)
    def setPlugged(self, value):
        if value in ("open", "tell", "nothing"):
            CONFIG.mkdir(parents=True, exist_ok=True)
            self._file.write_text(json.dumps({"plugged": value}, indent=2))
            self.changed.emit()

    drives = Property("QVariantList", lambda self: self._drives, notify=changed)
    formats = Property("QVariantList", lambda self: self._formats, notify=changed)
    busy = Property("QVariantMap", lambda self: self._busy, notify=changed)
    plugged = Property(str, _plugged, notify=changed)
