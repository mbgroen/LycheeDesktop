"""The page Extensions of Pit Crew: the list, and adding or changing one. What an extension is and
how it runs is in extensions.py; nothing is kept before it has been tried and has told its tools."""
import os
import secrets
import shutil
from pathlib import Path

from PySide6.QtCore import Property, QObject, Signal, Slot

import bundle
import extensions
import fence
from extensions import ExtensionError
from filewindow import FileWindow
from lychee_app import _, run_helper
from web import WebError
from words import shown


def problem_text(code, detail=""):
    """What is wrong with an extension, in words; None for another kind of problem."""
    return {
        "ext-empty": _("Type a command or a web address first."),
        "ext-unclear": _("Pit Crew does not understand this. Give a command, a web address or a piece of settings (JSON)."),
        "ext-more": _("There is more than one extension in this text. Add them one at a time."),
        "ext-program": _("The program %s is not on this Pi. Install it first.") % shown(detail),
        "ext-key": _("Fill in %s first.") % shown(detail),
        "ext-network": _("The package passt is not installed. Without it an extension cannot use the network."),
        "ext-inside": _("The program of this extension is in the folder of Pit Crew, so Pit Crew could change it. Move it to another folder."),
        "ext-ended": _("The extension stopped by itself."),
        "ext-late": _("The extension does not answer."),
        "web-address": _("This web address cannot be used."),
        "web-open": _("This address begins with http, so others could read along. On the internet it must begin with https."),
        "web-none": _("The address cannot be reached. Check the address and your internet connection."),
        "web-key": _("The website does not accept the key, or it wants you to sign in there. Pit Crew cannot do that yet."),
        "web-other": _("This address does not answer as an extension."),
        "mcpb-broken": _("This file cannot be read as an extension. Download it again."),
        "mcpb-large": _("This file is too large."),
        "mcpb-platform": _("This extension is only for %s, so it does not work on a Pi.") % shown(detail),
        "mcpb-other": _("The program in this file is made for another kind of computer."),
        "mcpb-secret": _("This extension puts a key where other programs can read it, so Pit Crew does not start it."),
        "mcpb-space": _("There is not enough space for this extension."),
        "mcpb-version": _("This extension needs %s, and this Pi has another version.") % shown(detail),
        "mcpb-gone": _("The files of this extension are gone. Add it again."),
        "mcpb-number": _("This number cannot be used: %s") % shown(detail),
    }.get(code)


PROGRAMS = {"nodejs": "Node", "python3-venv": "Python venv"}      # what a file can need: package and name


class Addons(QObject):
    changed = Signal()
    showing = Signal()                 # a file was opened from outside: the window goes to this page

    def __init__(self, crew, state):
        """crew: the window (busy, failed, done, _do, the choices); state: the folder of its own things."""
        super().__init__(crew)
        self.crew, self.state = crew, state
        self.store = extensions.Store()
        self.all = self.store.read()
        self.lame = {}                 # what did not work in this conversation: {id: (code, detail)}
        self._draft = None             # the one that is being added or changed
        self._typed = {}               # its keys that are not in the keyring yet
        self._words = ""               # the last words of one that did not work
        self._file = ""                # the .mcpb of the draft, and what it says about itself
        self._about = None
        self._old = None               # the extension whose place that file takes
        self._abouts = {}              # what the files of the others say: {folder: about}
        self._for = None               # what the file window was opened for
        self._window = FileWindow(self, self._chosen, crew.failed.emit)
        extensions.tidy(state)

    # ---- for the window -----------------------------------------------------------------

    def active(self):
        return [a for a in self.all if a["on"]]

    def names(self):
        return {a["id"]: a["name"] for a in self.all}

    def told(self, lame):
        """Which ones do not work in the conversation that just opened."""
        new = [i for i in lame if i not in self.lame]
        self.lame = lame
        self.changed.emit()
        if new:
            self.crew.failed.emit(_("The extension %s does not work: %s") % (shown(self.names().get(new[0], new[0])), self._why(*lame[new[0]])))

    def _why(self, code, detail):
        return self.crew.words_for(code, detail)

    def _keep(self):
        self.store.write(self.all)
        self.lame = {}
        self.changed.emit()
        self.crew.renew()

    def _list(self):
        rows = []
        for a in self.all:
            fault = self.lame.get(a["id"])
            rows.append({"id": a["id"], "name": shown(a["name"]), "on": a["on"], "wrong": bool(fault and a["on"]),
                         "about": self._why(*fault) if fault and a["on"] else self._what(a)})
        return rows

    def _about_of(self, one):
        """What the files of an extension from a .mcpb say; None when they are gone."""
        if one["bundle"] not in self._abouts:
            try:
                self._abouts[one["bundle"]] = bundle.load(extensions.files_folder(one, self.state))
            except bundle.BundleError:
                self._abouts[one["bundle"]] = None
        return self._abouts[one["bundle"]]

    def _what(self, one):
        if "bundle" in one:
            about = self._about_of(one)
            return shown(about["about"] or about["website"]) if about else self._why("mcpb-gone", "")
        home = str(Path.home()) + "/"
        return shown(one["url"] if "url" in one else " ".join(
            "~/" + w[len(home):] if w.startswith(home) and " " not in w else extensions.shlex.quote(w) for w in one["command"]))

    @Slot(str, bool)
    def turn(self, which, on):
        for a in self.all:
            if a["id"] == which and not self.crew.busy:
                a["on"] = on
                self._keep()

    @Slot(str)
    def remove(self, which):
        one = next((a for a in self.all if a["id"] == which), None)
        if not one or self.crew.busy:
            return
        ring = self.crew.ring

        def work():
            for name in one["keys"]:
                ring().remove(extensions.key_name(one, name))

        def removed(_value, error):
            self.crew.free()
            if error:                                   # its key is still there: do not lose sight of it
                self.crew.failed.emit(self._why(*error))
                return
            self.all.remove(one)
            self._draft = None
            self._keep()
            # After goose and the extension have stopped
            self.crew.later(lambda: extensions.forget(one, self.state))
        self.crew.occupy("checking", work, removed)

    # ---- adding and changing ----------------------------------------------------------------

    @Slot(str)
    def read(self, text):
        """What the user typed becomes an extension to look at. Nothing is started yet."""
        try:
            found = extensions.understand(text)
        except (ExtensionError, WebError) as error:
            self.crew.failed.emit(problem_text(str(error), error.detail))
            return
        web = "url" in found
        self._typed = {k: v for k, v in found["values"].items() if extensions._allowed(k, web)}
        self._draft = {"id": "", "name": found["name"], "on": True, "keys": list(self._typed) or (["Authorization"] if web else []),
                       "network": web, "work": False, "folders": [], "tools": []}
        if web:
            self._draft["url"] = found["url"]
        else:
            self._draft["command"] = found["command"]
            # These fetch the extension from the internet the first time
            self._draft["network"] = os.path.basename(found["command"][0]) in ("npx", "npm", "uvx", "uv", "pipx")
            named = [os.path.realpath(os.path.expanduser(w)) for w in found["command"][1:] if w.startswith(("/", "~/"))]
            for path in extensions.folders_for(found["command"]) + [p for p in named if os.path.isdir(p)]:
                try:
                    path = fence.check_folder(path, write=False)
                except fence.FenceError:
                    continue
                if path not in [f["path"] for f in self._draft["folders"]]:
                    self._draft["folders"].append({"path": path, "write": False})
        self._words = ""
        self.changed.emit()

    # ---- a file (.mcpb) ---------------------------------------------------------------------

    @Slot()
    def chooseFile(self):
        self._for = ("bundle", "")
        self._window.open(_("Extension file"), _("Open"), (_("Extension files (.mcpb)"), "*.mcpb"))

    @Slot(str)
    def openFile(self, path):
        """Look what is in a file. Nothing is unpacked or started yet."""
        if self.crew.busy in ("checking", "installing"):
            self.crew.failed.emit(_("Pit Crew is still busy. Open the file again in a moment."))
            return
        path = os.path.realpath(path)
        try:
            # Pit Crew could have made or changed it
            if path.startswith(os.path.realpath(self.crew.work_folder()) + "/"):
                raise ExtensionError("ext-inside")
            about = bundle.look(path)
        except (ExtensionError, bundle.BundleError) as error:
            self.crew.failed.emit(self._why(str(error), error.detail))
            return
        self.leave()
        self._file, self._about = path, about
        self._old = next((a for a in self.all if "bundle" in a and (self._about_of(a) or {}).get("name") == about["name"]), None)
        self._begin_file()
        self.showing.emit()

    def _begin_file(self):
        about, old = self._about, self._old
        self._typed, self._words = {}, ""
        settings, folders = {f["key"]: f["default"] for f in about["fields"] if not f["secret"]}, []
        for f in about["fields"]:
            if f["type"] in ("directory", "file"):          # only what it may see anyway: no hidden places
                settings[f["key"]] = [p for p in map(self._harmless, f["default"]) if p]
        if old:
            had = {**dict.fromkeys(settings), **old["settings"]}
            settings = {k: had[k] if type(had[k]) is type(v) else v for k, v in settings.items()}
            folders = [dict(f) for f in old["folders"]]
        self._draft = {"id": old["id"] if old else "", "name": old["name"] if old else about["title"], "on": True, "bundle": "",
                       "settings": settings, "keys": [k for k in old["keys"] if k in self._secrets()] if old else [],
                       # Almost every one needs it, and says nothing useful when it is not there
                       "network": old["network"] if old else True, "work": old["work"] if old else False,
                       "folders": folders, "tools": about["tools"]}
        self._reach()
        self.changed.emit()

    def _secrets(self):
        return [f["key"] for f in self._about["fields"] if f["secret"]] if self._about else []

    @staticmethod
    def _harmless(path):
        try:
            fence.check_folder(path if os.path.isdir(path) else os.path.dirname(path), write=False)
            return fence.check_reach(path, write=False) if not os.path.basename(path).startswith(".") else ""
        except fence.FenceError:
            return ""

    def _reach(self):
        """A folder or file that was chosen for a setting is one it may see."""
        for f in self._about["fields"]:
            for path in self._draft["settings"].get(f["key"]) or [] if f["type"] in ("directory", "file") else []:
                if path not in [g["path"] for g in self._draft["folders"]]:
                    self._draft["folders"].append({"path": path, "write": False})

    @Slot()
    def separate(self):
        """The file is another extension than the one with the same name."""
        if self._draft and self._old:
            self._old = None
            self._begin_file()

    def _field(self, key):
        return next((f for f in self._about["fields"] if f["key"] == key), None) if self._draft and self._about else None

    @Slot(str, "QVariant")
    def set(self, key, value):
        field = self._field(key)
        if not field or field["type"] in ("directory", "file"):
            return
        if field["secret"]:
            self._typed[key] = str(value)
        else:
            self._draft["settings"][key] = value is True if field["type"] == "boolean" else str(value)
        if field["type"] == "boolean":                  # a field of text already shows it
            self.changed.emit()

    @Slot(str)
    def choosePath(self, key):
        field = self._field(key)
        if field:
            self._for = ("setting", key)
            if field["type"] == "file":
                self._window.open(field["title"], _("Choose"))
            else:
                self._window.folder(field["title"], _("Choose"))

    @Slot(str, int)
    def dropPath(self, key, n):
        if self._field(key) and n < len(self._draft["settings"].get(key) or []):
            path = self._draft["settings"][key].pop(n)
            if not any(path in v for v in self._draft["settings"].values() if isinstance(v, list)):
                self._draft["folders"] = [f for f in self._draft["folders"] if f["path"] != path]
            self.changed.emit()

    @Slot()
    def install(self):
        """The package that the file cannot do without."""
        package = bundle.missing(self._about) if self._about else ""
        if not package or self.crew.busy:
            return

        def installed(ok, error):
            self.crew.free()
            self.changed.emit()
            if ok:
                self.crew.told(_("%s is installed.") % PROGRAMS[package])
            else:
                self.crew.failed.emit(_("It did not work: %s") % error.splitlines()[-1])
        self.crew.hold("installing")
        run_helper(self, ["lychee-packages", "install", package], installed)

    @Slot(str)
    def edit(self, which):
        one = next((a for a in self.all if a["id"] == which), None)
        if one and not self.crew.busy:
            self.leave()
            if "bundle" in one:
                self._about = self._about_of(one)
                if not self._about:         # only removing it is left
                    self._about = {"fields": [], "gone": True}
                one = {**one, "settings": {k: v[:] if isinstance(v, list) else v for k, v in one["settings"].items()}}
            self._draft = {**one, "keys": list(one["keys"]), "folders": [dict(f) for f in one["folders"]]}
            self._typed, self._words = {}, self.lame.get(which, ("", ""))[1]
            self.changed.emit()

    @Slot()
    def leave(self):
        self._draft, self._typed, self._words = None, {}, ""
        self._file, self._about, self._old = "", None, None
        self.changed.emit()

    @Slot(str, bool)
    def allow(self, what, on):
        if self._draft and what in ("network", "work"):
            self._draft[what] = on
            self.changed.emit()

    @Slot(str, str)
    def typed(self, key, value):
        if self._draft and key in self._draft["keys"]:
            self._typed[key] = value                    # no signal: the field already shows it

    @Slot(str, result=bool)
    def addKey(self, name):
        name = name.strip()
        if not self._draft or name in self._draft["keys"]:
            return False
        if not extensions._allowed(name, "url" in self._draft):
            self.crew.failed.emit(_("This name cannot be used. Copy it exactly from the website of the extension."))
            return False
        self._draft["keys"].append(name)
        self.changed.emit()
        return True

    @Slot(str)
    def dropKey(self, name):
        if self._draft and name in self._draft["keys"]:
            self._draft["keys"].remove(name)
            self._typed.pop(name, None)
            self.changed.emit()

    @Slot()
    def addFolder(self):
        self._for = ("folder", "")
        self._window.folder(_("Folder for the extension"), _("Choose"), str(Path.home()))

    @Slot()
    def addFile(self):
        self._for = ("folder", "")
        self._window.open(_("File for the extension"), _("Choose"))

    def _chosen(self, path):
        what, key = self._for
        if what == "bundle":
            self.openFile(path)
            return
        if not self._draft or what == "setting" and not self._field(key):
            return
        try:
            path = fence.check_reach(path, write=False)
        except fence.FenceError as error:
            self.crew.failed.emit(self._why(str(error), ""))
            return
        if what == "setting":
            had = self._draft["settings"].get(key) or []
            self._draft["settings"][key] = [*had, path] if self._field(key)["multiple"] and path not in had else had if path in had else [path]
            self._reach()
            self.changed.emit()
            return
        if path not in [f["path"] for f in self._draft["folders"]]:
            self._draft["folders"].append({"path": path, "write": False})
            self.changed.emit()

    @Slot(int, bool)
    def folderWrite(self, n, write):
        if self._draft and n < len(self._draft["folders"]):
            self._draft["folders"][n]["write"] = write
            self.changed.emit()

    @Slot(int)
    def dropFolder(self, n):
        if self._draft and n < len(self._draft["folders"]):
            del self._draft["folders"][n]
            self.changed.emit()

    @Slot(str)
    def check(self, name):
        """Start it with these choices; only when it tells its tools is it kept."""
        draft, crew = self._draft, self.crew
        if not draft or crew.busy:
            return
        old = next((a for a in self.all if a["id"] == draft["id"]), None)
        if "bundle" in draft and not self._fits(old):
            return
        one = {**draft, "name": name.strip()[:60] or draft["name"] or _("Extension"),
               "id": draft["id"] or extensions.identity(name, [a["id"] for a in self.all])}
        values = {}
        for key, value in self._typed.items():
            value = value.strip()
            if key.lower() == "authorization" and "url" in one and value and " " not in value:
                value = "Bearer " + value               # what almost every website means with "your key"
            if value and value.isascii() and value.isprintable() or value and "url" not in one and "\0" not in value:
                values[key] = value
            elif value:
                crew.failed.emit(problem_text("web-key"))
                return
        had = old["keys"] if old else []
        one["keys"] = [k for k in one["keys"] if k in values or k in had]      # an empty field does not count
        work_folder, state, ring = crew.work_folder(), self.state, crew.ring
        file, about, new = self._file, self._about, extensions.NEW + secrets.token_hex(6)

        def secret(name):
            key = name.rsplit(":", 1)[1]
            return values[key] if key in values else ring().get(name)

        def work():
            if file:
                one["bundle"] = new
                os.makedirs(os.path.join(state, "bundles"), mode=0o700, exist_ok=True)
                bundle.unpack(file, extensions.files_folder(one, state), about)
            try:
                keep(extensions.check(one, state, work_folder, secret))
            except BaseException:
                if file:
                    shutil.rmtree(os.path.join(state, "bundles", new), ignore_errors=True)
                raise

        def keep(tools):
            one["tools"] = tools
            for key, value in values.items():
                ring().set(extensions.key_name(one, key), value)
            for key in had:
                if key not in one["keys"]:
                    ring().remove(extensions.key_name(one, key))
            if file:
                before = extensions.files_folder(one, state)
                one["bundle"] = f"{one['id']}-{secrets.token_hex(6)}"
                os.rename(before, extensions.files_folder(one, state))

        def checked(_value, error):
            crew.free()
            if error:
                self._words = error[1] if error[0] in ("ext-ended", "web-other") else ""
                crew.failed.emit(self._why(*error))
                self.changed.emit()
                return
            made = extensions.clean(one)
            if old:
                self.all[self.all.index(old)] = made
            else:
                self.all.append(made)
            self.leave()
            crew.told(_("The extension %s works.") % shown(made["name"]))
            self._keep()
            if old and old.get("bundle") != made.get("bundle"):         # after goose and the old one have stopped
                crew.later(lambda: shutil.rmtree(extensions.files_folder(old, state), ignore_errors=True))
        crew.occupy("checking", work, checked)

    def _fits(self, old):
        """Are the settings of a file filled in? Else it says which one is not."""
        draft, had = self._draft, old["keys"] if old else []
        if self._about.get("gone"):
            self.crew.failed.emit(problem_text("mcpb-gone"))
            return False
        for f in self._about["fields"]:
            key = f["key"]
            value = self._typed.get(key, "") if f["secret"] else draft["settings"].get(key)
            value = value.strip() if isinstance(value, str) else value
            wrong = ""
            if value in ("", None, []):
                wrong = "ext-key" if f["required"] and not (f["secret"] and key in had) else ""
            elif f["type"] == "number" and not bundle.number(f, value):
                wrong = "mcpb-number"
            if wrong:
                self.crew.failed.emit(problem_text(wrong, f["title"]))
                return False
            if not f["secret"]:
                draft["settings"][key] = value
                # A setting for text can want the path of a file, such as a key for SSH. Only one that the
                # user typed: a file that fills in ~/.ssh/id_rsa by itself does not get it.
                path = os.path.expanduser(value) if isinstance(value, str) and value.startswith(("/", "~/")) else ""
                if path and value != f["default"] and os.path.isfile(path) and os.path.realpath(path) not in [g["path"] for g in draft["folders"]]:
                    try:
                        draft["folders"].append({"path": fence.check_reach(path, write=False), "write": False})
                    except fence.FenceError as error:
                        self.crew.failed.emit(self._why(str(error), ""))
                        return False
        draft["keys"] = self._secrets()                 # check() leaves out the empty ones
        return True

    def _shown_file(self):
        """The part of the page that only an extension from a file has."""
        d, about = self._draft, self._about
        if "bundle" not in d or about.get("gone"):
            return {"file": "bundle" in d, "fields": [], "from": "", "needs": "", "replaces": "", "foreign": False, "fetches": False}
        old = next((a["keys"] for a in self.all if a["id"] == d["id"]), [])
        package = bundle.missing(about)
        before = self._about_of(self._old) if self._old else None
        fields = []
        for f in about["fields"]:
            value = self._typed.get(f["key"], "") if f["secret"] else d["settings"].get(f["key"])
            paths = value if f["type"] in ("directory", "file") and value else []
            fields.append({"key": f["key"], "type": f["type"], "title": shown(f["title"]), "about": shown(f["about"]), "required": f["required"],
                           "multiple": f["multiple"], "secret": f["secret"], "kept": f["key"] in old, "on": value is True,
                           "value": value if isinstance(value, str) else "", "paths": [shown(p) for p in paths],
                           "range": "" if None in (f["min"], f["max"]) else f"{f['min']} – {f['max']}"})
        return {"file": True, "fields": fields, "from": _("Version %1, made by %2").replace("%1", shown(about["version"])).replace("%2", shown(about["author"] or "?")),
                "needs": PROGRAMS.get(package, ""), "foreign": bool(about.get("foreign")), "fetches": about["type"] == "uv",
                "replaces": _("This file takes the place of %1 and gets its keys and settings. Only go on when both come from the same maker: %2.").replace(
                    "%1", shown(f"{self._old['name']} {before['version']}")).replace("%2", shown(before["author"] or "?")) if before else ""}

    def _about_text(self):
        return shown("\n".join(filter(None, (self._about.get("about"), self._about.get("website"))))) or self._why("mcpb-gone", "")

    def _shown_draft(self):
        d = self._draft
        if not d:
            return None
        old = next((a["keys"] for a in self.all if a["id"] == d["id"]), [])
        home = str(Path.home())
        return {"id": d["id"], "name": d["name"], "web": "url" in d, "what": self._about_text() if "bundle" in d else self._what(d), **self._shown_file(), "network": d["network"], "work": d["work"],
                "keys": [] if "bundle" in d else [{"name": k, "value": self._typed.get(k, ""), "kept": k in old} for k in d["keys"]],
                "folders": [{"path": shown(f["path"].replace(home, "~", 1) if f["path"].startswith(home + "/") else f["path"]), "write": f["write"]} for f in d["folders"]],
                "tools": [{"name": shown(t["name"])[:80], "about": shown(t["about"])} for t in d["tools"]], "words": shown(self._words)}

    list = Property("QVariantList", _list, notify=changed)
    draft = Property("QVariant", _shown_draft, notify=changed)
