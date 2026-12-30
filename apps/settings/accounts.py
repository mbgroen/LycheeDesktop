"""Online accounts for Settings → Online accounts: sign in once, and Mail and Calendar use it.

GNOME Online Accounts keeps the accounts, for each person: what they are in ~/.config/goa-1.0, the passwords
and tokens in the keyring. Mail (Geary) reads them there itself, Calendar through Evolution Data Server.
We only speak to it over D-Bus: a password goes from the page through accountcheck.py, which tries it,
to that service, and is never kept, written or logged here. Google signs in through the browser, in
a window of GNOME Online Accounts itself (googlesignin.py), so we never see that password.
"""
import sys
import threading
from dataclasses import replace
from pathlib import Path
from urllib.parse import unquote, urlsplit

from gi.repository import Gio, GLib
from PySide6.QtCore import QObject, QProcess, Property, QTimer, Signal, Slot

import accountcheck as check
from accountcheck import Problem, Refused, Server
from lychee_app import _, run_helper

NAME = "org.gnome.OnlineAccounts"
ROOT = "/org/gnome/OnlineAccounts"
ACCOUNT, MAIL, CALENDAR, PASSWORD = (f"{NAME}.{n}" for n in ("Account", "Mail", "Calendar", "PasswordBased"))
PROPERTIES = "org.freedesktop.DBus.Properties"
KEYRING = 180000            # ms: somebody may have to type the password of the keyring
PACKAGE = "gnome-online-accounts"


class Accounts(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    added = Signal()                    # the page empties its fields
    askServers = Signal()               # … or shows those for the servers
    _finished = Signal(object)          # from the thread to the window

    def __init__(self):
        super().__init__()
        self._list = []
        self._there = True
        self._busy = ""                 # "add", "install", "google" or the key of an account
        self._bus = None
        self._soon = QTimer(self, singleShot=True, interval=150)
        self._soon.timeout.connect(self.refresh)
        self._finished.connect(lambda run: run())

    # -- the service ----------------------------------------------------------------
    def _call(self, path, interface, method, params=None, answer=None, wait=10000):
        return self._bus.call_sync(NAME, path, interface, method, params, answer and GLib.VariantType(answer),
                                   Gio.DBusCallFlags.NONE, wait, None).unpack()

    def _connect(self):
        """Only when the page opens: asking starts the service."""
        if self._bus is None:
            try:
                self._bus = Gio.bus_get_sync(Gio.BusType.SESSION)
            except GLib.Error:
                return False
            # Also when an account is added or changed elsewhere
            self._bus.signal_subscribe(NAME, None, None, None, None, Gio.DBusSignalFlags.NONE, lambda *_a: self._soon.start())
        return True

    @Slot()
    def refresh(self):
        parts = []
        try:
            self._there = self._connect()
            if self._there:
                found = self._call(ROOT, "org.freedesktop.DBus.ObjectManager", "GetManagedObjects")[0]
                parts = [self._part(path, i) for path, i in found.items() if ACCOUNT in i]
        except GLib.Error as e:
            self._there = "ServiceUnknown" not in (Gio.DBusError.get_remote_error(e) or "")
        self._list = self._joined(parts)
        self.changed.emit()

    def _part(self, path, interfaces):
        """One account of the service."""
        a, mail, calendar = interfaces[ACCOUNT], interfaces.get(MAIL, {}), interfaces.get(CALENDAR, {})
        kind = a["ProviderType"]
        imap, uri = mail.get("ImapHost", ""), calendar.get("Uri", "")
        host = (urlsplit(uri).hostname or "") if uri else ""
        icloud = imap.startswith("imap.mail.me.com") or host == "caldav.icloud.com"
        # What it can do stays known when it is turned off: the service then takes the part away
        return {"path": path, "id": a["Id"], "provider": kind, "identity": a["Identity"], "name": a["PresentationIdentity"],
                "kind": "icloud" if icloud else {"owncloud": "nextcloud", "imap_smtp": "mail", "webdav": "calendar"}.get(kind, kind),
                "service": "iCloud" if icloud else "Nextcloud" if kind == "owncloud" else a["ProviderName"] if kind not in ("imap_smtp", "webdav") else "",
                "attention": a["AttentionNeeded"], "hasMail": kind in ("imap_smtp", "google", "windows_live"),
                "hasCalendar": kind in ("webdav", "owncloud", "google", "ms_graph", "exchange"),
                "mail": not a["MailDisabled"], "calendar": not a["CalendarDisabled"],
                "imap": mail, "uri": uri, "password": PASSWORD in interfaces}

    @staticmethod
    def _joined(parts):
        """iCloud is two accounts for the service, mail and calendar; for the person it is one."""
        found = {}
        for p in sorted(parts, key=lambda p: p["path"]):
            key = "icloud " + p["name"].lower() if p["kind"] == "icloud" else p["id"]
            e = found.setdefault(key, {"key": key, "name": p["name"], "service": p["service"], "kind": p["kind"], "attention": False,
                                       "hasMail": False, "hasCalendar": False, "mail": False, "calendar": False, "password": False, "parts": []})
            for word in ("attention", "hasMail", "hasCalendar", "password"):
                e[word] = e[word] or p[word]
            for has, on in (("hasMail", "mail"), ("hasCalendar", "calendar")):
                e[on] = e[on] or (p[has] and p[on])
            e["parts"].append(p)
        return sorted(found.values(), key=lambda e: (e["name"].lower(), e["key"]))

    def _find(self, key):
        return next((e for e in self._list if e["key"] == key), None)

    # -- work beside the window ----------------------------------------------------------
    def _work(self, busy, job):
        """Runs job() in a thread, so the window does not wait for a server. job returns what to say."""
        if self._busy:
            return
        self._busy = busy
        self.changed.emit()

        def run():
            again = []
            try:
                good, text = True, job()
            except check.NotFound as e:
                good, text = False, str(e)
                again.append(self.askServers)
            except Problem as e:
                good, text = False, str(e)
            except GLib.Error as e:
                good, text = False, _("That did not work: %s") % self._words(e)
            except Exception as e:      # noqa: BLE001 a strange server must not leave the page waiting; only the kind, never what was typed
                good, text = False, _("That did not work: %s") % type(e).__name__

            def finished():
                self._busy = ""
                self.refresh()
                (self.done if good else self.failed).emit(text)
                if good and busy == "add":
                    self.added.emit()
                for signal in again:
                    signal.emit()
            self._finished.emit(finished)
        threading.Thread(target=run, daemon=True).start()

    @staticmethod
    def _words(error):
        text = error.message
        return text.split(": ", 1)[1] if text.startswith("GDBus.Error:") and ": " in text else text

    def _keep(self, provider, identity, name, secrets, details, account=None):
        """Gives an account to the service, and checks that its password is really in the keyring: the
        service itself does not say so when that fails. With account: only a new password for it."""
        details = {"Id": account["id"]} if account else details
        path = self._call(ROOT + "/Manager", NAME + ".Manager", "AddAccount", GLib.Variant("(sssa{sv}a{ss})", (
            provider, identity, name, {k: GLib.Variant("s", v) for k, v in secrets.items()}, details)), "(o)", KEYRING)[0]
        try:
            for word, value in secrets.items():
                if self._call(path, PASSWORD, "GetPassword", GLib.Variant("(s)", (word,)), "(s)", KEYRING)[0] != value:
                    raise Problem("")
        except (GLib.Error, Problem):
            if not account:
                self._drop(path)
            raise Problem(_("The password could not be stored in the keyring. If a window asks for the password of the keyring, type it there.")) from None
        return path

    def _drop(self, path):
        try:
            self._call(path, ACCOUNT, "Remove", wait=KEYRING)
        except GLib.Error as e:
            if "UnknownMethod" not in (Gio.DBusError.get_remote_error(e) or "") and "UnknownObject" not in (Gio.DBusError.get_remote_error(e) or ""):
                raise

    def _taken(self, name, *providers):
        if any(p["name"].lower() == name.lower() and p["provider"] in providers for e in self._list for p in e["parts"]):
            raise Problem(_("%s is already there.") % name)

    def _keep_mail(self, imap, smtp, address, person, password, way):
        details = {"Enabled": "true", "EmailAddress": address, "Name": person,
                   "ImapHost": f"{imap.host}:{imap.port}", "ImapUserName": imap.user, "ImapUseSsl": str(imap.security == "ssl").lower(),
                   "ImapUseTls": str(imap.security != "ssl").lower(), "ImapAcceptSslErrors": "false",
                   "SmtpHost": f"{smtp.host}:{smtp.port}", "SmtpUseAuth": "true", "SmtpUserName": smtp.user,
                   "SmtpAuthLogin": str(way == "login").lower(), "SmtpAuthPlain": str(way == "plain").lower(),
                   "SmtpUseSsl": str(smtp.security == "ssl").lower(), "SmtpUseTls": str(smtp.security != "ssl").lower(), "SmtpAcceptSslErrors": "false"}
        return self._keep("imap_smtp", address, address, {"imap-password": password, "smtp-password": password}, details)

    def _keep_calendar(self, provider, url, user, name, password):
        # A Nextcloud without an address for its files is taken for an account of an older version
        details = {"Uri": url if provider == "owncloud" else "", "FilesEnabled": "false", "ContactsEnabled": "false", "CardDavUri": "",
                   "CalendarEnabled": "true", "CalDavUri": url, "AcceptSslErrors": "false"}
        return self._keep(provider, user, name, {"password": password}, details)

    # -- adding ----------------------------------------------------------------------------
    @Slot(str, "QVariantMap")
    def add(self, kind, values):
        """kind: icloud, nextcloud, mail or calendar. values: what was typed."""
        v = {k: str(x) if k == "password" else " ".join(str(x).split()) for k, x in values.items()}
        needed = {"icloud": ("address", "password"), "mail": ("address", "password"),
                  "nextcloud": ("server", "user", "password"), "calendar": ("server", "user", "password")}.get(kind)
        if needed is None or self._busy:
            return
        if not all(v.get(n) for n in needed):
            return self.failed.emit(_("Fill in all the fields."))
        if not all(x.isprintable() for x in v.values()):
            return self.failed.emit(_("There is a character in it that cannot be used."))
        self._work("add", lambda: getattr(self, "_add_" + kind)(v))

    def _add_mail(self, v):
        address, password = v["address"], v["password"]
        check.split_address(address)
        self._taken(address, "imap_smtp", "google")
        if v.get("imap") or v.get("smtp"):
            if not (v.get("imap") and v.get("smtp")):
                raise Problem(_("Fill in all the fields."))
            servers = []
            for word, usual in (("imap", 993), ("smtp", 465)):
                host, port = check.host_name(v[word])
                security = "ssl" if v.get(word + "Security") != "starttls" else "starttls"
                servers.append(Server(host, port or (usual if security == "ssl" else {"imap": 143, "smtp": 587}[word]), security, v.get("user", "")))
            imap, smtp = servers
        else:
            imap, smtp = check.find_mail(address)
        way = check.try_mail(imap, smtp, address, password)
        self._keep_mail(imap, smtp, address, v.get("person", ""), password, way)
        return _("%s is added. Open Mail to read your mail.") % address

    def _add_calendar(self, v):
        url = check.find_calendar(v["server"], v["user"], v["password"])
        name = v["user"] if "@" in v["user"] else f"{v['user']}@{urlsplit(url).hostname}"
        self._taken(name, "webdav")
        self._keep_calendar("webdav", url, v["user"], name, v["password"])
        return _("%s is added. Its calendars appear in Calendar.") % name

    def _add_nextcloud(self, v):
        root = check.nextcloud_address(v["server"])
        name = v["user"] if "@" in v["user"] else f"{v['user']}@{urlsplit(root).hostname}"
        self._taken(name, "owncloud")
        url = check.find_calendar(root + "remote.php/dav/", v["user"], v["password"])
        self._keep_calendar("owncloud", url, v["user"], name, v["password"])
        return _("%s is added. Its calendars appear in Calendar.") % name

    def _add_icloud(self, v):
        """Mail and calendar, each when it works: not every Apple Account has mail."""
        address, password = v["address"], v["password"]
        check.split_address(address)
        if any(e["kind"] == "icloud" and e["name"].lower() == address.lower() for e in self._list):
            raise Problem(_("%s is already there.") % address)
        imap, smtp = (replace(s) for s in check.ICLOUD_MAIL)
        way = url = None
        try:
            url = check.find_calendar(check.ICLOUD_CALENDAR, address, password)
        except Refused:
            pass
        try:
            way = check.try_mail(imap, smtp, address, password)
        except Refused:
            if not url:
                raise Refused(_("iCloud does not accept this. Use an app-specific password, not the password of your Apple Account.")) from None
        first = self._keep_mail(imap, smtp, address, v.get("person", ""), password, way) if way else None
        if url:
            try:
                self._keep_calendar("webdav", url, address, address, password)
            except (Problem, GLib.Error):
                if first:
                    self._drop(first)
                raise
        if not url:
            return _("%s is added for mail only: iCloud does not give its calendar with this address.") % address
        if not way:
            return _("%s is added for the calendar only: there is no iCloud mail at this address.") % address
        return _("%s is added. Mail and Calendar use it now.") % address

    # -- Google, in its own window --------------------------------------------------------------
    @Slot()
    def google(self):
        self._google("")

    def _google(self, account):
        if self._busy:
            return
        self._busy = "google"
        self.changed.emit()
        proc = QProcess(self)

        def finished(code, _status):
            said = bytes(proc.readAllStandardOutput()).decode(errors="replace").strip()
            proc.deleteLater()
            self._busy = ""
            if code == 0 and said.startswith("/") and not account:
                self._only_mail_and_calendar(said)
            self.refresh()
            if code == 0:
                self.done.emit(_("You are signed in to Google again.") if account else _("Your Google account is added. Mail and Calendar use it now."))
            elif code == 1:
                self.failed.emit(_("Signing in to Google did not work: %s") % (said or _("no answer")))
            elif code != 3:             # 3: the window was closed
                self.failed.emit(_("The window to sign in to Google could not be opened."))
        proc.finished.connect(finished)
        proc.errorOccurred.connect(lambda e: finished(2, None) if e == QProcess.ProcessError.FailedToStart else None)
        proc.start(sys.executable, [str(Path(__file__).with_name("googlesignin.py")), *([account] if account else [])])

    def _only_mail_and_calendar(self, path):
        """What this page promises: Google's files and contacts stay out."""
        for word in ("FilesDisabled", "ContactsDisabled"):
            try:
                self._set(path, word, True)
            except GLib.Error:
                pass

    def _set(self, path, word, value):
        self._call(path, PROPERTIES, "Set", GLib.Variant("(ssv)", (ACCOUNT, word, GLib.Variant("b", value))))

    # -- an account that is there --------------------------------------------------------------------
    @Slot(str, str, bool)
    def use(self, key, app, on):
        """Whether Mail ("mail") or Calendar ("calendar") uses it."""
        entry = self._find(key)
        if self._busy or not entry:
            return
        try:
            for p in entry["parts"]:
                if p["hasMail" if app == "mail" else "hasCalendar"]:
                    self._set(p["path"], "MailDisabled" if app == "mail" else "CalendarDisabled", not on)
        except GLib.Error as e:
            self.failed.emit(_("That did not work: %s") % self._words(e))
        self.refresh()

    @Slot(str, str)
    def signIn(self, key, password):
        """Again, when the password was changed at the provider."""
        entry = self._find(key)
        if self._busy or not entry:
            return
        if entry["kind"] == "google":
            return self._google(entry["parts"][0]["id"])
        if not password or not password.isprintable():
            return self.failed.emit(_("Fill in all the fields."))

        def job():
            for p in entry["parts"]:
                self._try_again(p, password)
            for p in entry["parts"]:
                words = ("imap-password", "smtp-password") if p["provider"] == "imap_smtp" else ("password",)
                self._keep(p["provider"], p["identity"], p["name"], dict.fromkeys(words, password), {}, p)
                self._call(p["path"], ACCOUNT, "EnsureCredentials", wait=60000)     # it then knows that all is well
            return _("The new password of %s works.") % entry["name"]
        self._work(key, job)

    def _try_again(self, p, password):
        if p["provider"] == "imap_smtp":
            m = p["imap"]
            if not m:
                raise Problem(_("Turn this account on for Mail and Calendar first, and try again."))
            servers = []
            for word, usual, other in (("Imap", 993, 143), ("Smtp", 465, 587)):
                host, port = check.host_name(m[word + "Host"])
                ssl = m[word + "UseSsl"]
                servers.append(Server(host, port or (usual if ssl else other), "ssl" if ssl else "starttls", m[word + "UserName"]))
            check.try_mail(*servers, p["name"], password)
        elif p["provider"] in ("webdav", "owncloud"):
            if not p["uri"]:
                raise Problem(_("Turn this account on for Mail and Calendar first, and try again."))
            u = urlsplit(p["uri"])          # it has the name in it: https://name@server/
            check.find_calendar(f"https://{u.netloc.rpartition('@')[2]}{u.path}", unquote(u.username or p["identity"]), password)
        else:
            raise Problem(_("Remove this account, and add it again."))

    @Slot(str)
    def remove(self, key):
        entry = self._find(key)
        if not entry:
            return

        def job():
            for p in entry["parts"]:
                self._drop(p["path"])
            return _("%s is removed from this Pi.") % entry["name"]
        self._work(key, job)

    @Slot()
    def install(self):
        """An older or smaller installation may not have the service."""
        if self._busy:
            return
        self._busy = "install"
        self.changed.emit()

        def finished(ok, error):
            self._busy = ""
            self.refresh()
            if not ok:
                self.failed.emit(_("That did not work: %s") % error)
        run_helper(self, ["lychee-packages", "install", PACKAGE], finished)

    def _shown(self):
        return [{k: v for k, v in e.items() if k != "parts"} for e in self._list]

    accounts = Property("QVariantList", _shown, notify=changed)
    there = Property(bool, lambda self: self._there, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
