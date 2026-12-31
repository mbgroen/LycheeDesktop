"""The page Extensions of Pit Crew: the list, and adding or changing one. What an extension is and
how it runs is in extensions.py; nothing is kept before it has been tried and has told its tools."""
import os
from pathlib import Path

from PySide6.QtCore import Property, QObject, Signal, Slot

import extensions
import fence
from extensions import ExtensionError
from filewindow import FileWindow
from lychee_app import _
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
    }.get(code)


class Addons(QObject):
    changed = Signal()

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
        self._window = FileWindow(self, self._folder_chosen, crew.failed.emit)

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

    @staticmethod
    def _what(one):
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

    @Slot(str)
    def edit(self, which):
        one = next((a for a in self.all if a["id"] == which), None)
        if one and not self.crew.busy:
            self._draft = {**one, "keys": list(one["keys"]), "folders": [dict(f) for f in one["folders"]]}
            self._typed, self._words = {}, self.lame.get(which, ("", ""))[1]
            self.changed.emit()

    @Slot()
    def leave(self):
        self._draft, self._typed, self._words = None, {}, ""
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
        self._window.folder(_("Folder for the extension"), _("Choose"), str(Path.home()))

    def _folder_chosen(self, path):
        if not self._draft:
            return
        try:
            path = fence.check_folder(path, write=False)
        except fence.FenceError as error:
            self.crew.failed.emit(self._why(str(error), ""))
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

        def secret(name):
            key = name.rsplit(":", 1)[1]
            return values[key] if key in values else ring().get(name)

        def work():
            one["tools"] = extensions.check(one, state, work_folder, secret)
            for key, value in values.items():
                ring().set(extensions.key_name(one, key), value)
            for key in had:
                if key not in one["keys"]:
                    ring().remove(extensions.key_name(one, key))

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
        crew.occupy("checking", work, checked)

    def _shown_draft(self):
        d = self._draft
        if not d:
            return None
        old = next((a["keys"] for a in self.all if a["id"] == d["id"]), [])
        home = str(Path.home())
        return {"id": d["id"], "name": d["name"], "web": "url" in d, "what": self._what(d), "network": d["network"], "work": d["work"],
                "keys": [{"name": k, "value": self._typed.get(k, ""), "kept": k in old} for k in d["keys"]],
                "folders": [{"path": shown(f["path"].replace(home, "~", 1) if f["path"].startswith(home + "/") else f["path"]), "write": f["write"]} for f in d["folders"]],
                "tools": [{"name": shown(t["name"])[:80], "about": shown(t["about"])} for t in d["tools"]], "words": shown(self._words)}

    list = Property("QVariantList", _list, notify=changed)
    draft = Property("QVariant", _shown_draft, notify=changed)
