"""The Wi-Fi networks nearby for Settings → Wi-Fi and network: see them and join one, through NetworkManager
as the person who is logged in, as the quick panel does.

A password goes to NetworkManager over D-Bus, never on a command line. It is not kept here, and a
new network that could not be joined is taken away again, so no wrong password stays behind.
The networks the computer knows (order, forget) are in the class Network of settings.py.
"""
from gi.repository import Gio, GLib
from PySide6.QtCore import QObject, Property, QTimer, Signal, Slot

from lychee_app import _

NAME = "org.freedesktop.NetworkManager"
ROOT = "/org/freedesktop/NetworkManager"
SETTINGS, CONNECTION, ACTIVE = NAME + ".Settings", NAME + ".Settings.Connection", NAME + ".Connection.Active"
DEVICE, WIRELESS, POINT = NAME + ".Device", NAME + ".Device.Wireless", NAME + ".AccessPoint"
PROPERTIES = "org.freedesktop.DBus.Properties"
WIFI = 2                                # the kind of a device
UNMANAGED, ON, FAILED = 10, 100, 120    # states of a device
ACTIVATED, DEACTIVATED = 2, 4           # states of an active connection
PSK, ENTERPRISE, SAE, OWE = 0x100, 0x200 | 0x2000, 0x400, 0x800 | 0x1000      # ways to log in, of an access point
AGAIN = 15 * 1000                       # look for networks this often while the page is open
PATIENCE = 60 * 1000                    # joining takes no longer than this


def kind(point):
    """What a network asks for: "open", "wep", "psk" (a password) or "enterprise" (also a user name)."""
    ways = point.get("WpaFlags", 0) | point.get("RsnFlags", 0)
    if ways & (PSK | SAE):
        return "psk"
    if ways & ENTERPRISE:
        return "enterprise"
    return "wep" if point.get("Flags", 0) & 1 and not ways else "open"


def key_management(point):
    ways = point.get("WpaFlags", 0) | point.get("RsnFlags", 0)
    return "sae" if ways & SAE and not ways & PSK else "wpa-psk"


def readable(ssid):
    """The name to show; anybody can choose one, so without what is not a letter, digit or sign."""
    text = bytes(ssid).decode("utf-8", "replace")
    return "".join(c for c in text if c.isprintable()).strip() or "?"


class Wifi(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    joined = Signal()               # the networks the computer knows have changed
    refused = Signal(str, str)      # key of a network, what went wrong: the page shows it there

    def __init__(self):
        super().__init__()
        self._state = {"available": False, "on": True, "nearby": []}
        self._points = {}           # key: (path, properties) of the strongest access point
        self._known = {}            # key: path of the connection
        self._device = ""
        self._watching = False
        self._try = None            # what is being joined, see _start
        self._soon = QTimer(self, singleShot=True, interval=250)
        self._soon.timeout.connect(self.refresh)
        self._again = QTimer(self, interval=AGAIN)
        self._again.timeout.connect(self._look)
        self._end = QTimer(self, singleShot=True, interval=PATIENCE)
        self._end.timeout.connect(lambda: self._ended(0))
        self._seek = QTimer(self, interval=1500)
        self._seek.timeout.connect(self._sought)
        self._hidden = None         # (name, password, times left) while looking for a hidden network
        self._signals = []
        try:
            self._bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
        except GLib.Error:
            self._bus = None

    # -- NetworkManager ----------------------------------------------------------------
    def _call(self, path, interface, method, params=None):
        if self._bus is None:
            raise GLib.Error(_("NetworkManager does not answer."))
        return self._bus.call_sync(NAME, path, interface, method, params, None, Gio.DBusCallFlags.NONE, 5000, None)

    def _listen(self, interface, signal, about, heard):
        self._signals.append(self._bus.signal_subscribe(NAME, interface, signal, None, about, Gio.DBusSignalFlags.NONE, heard))

    @Slot(bool)
    def watch(self, on):
        """The page is open: look for networks. Closed: stop, unless one is being joined."""
        if self._bus is None or on == self._watching:
            return
        self._watching = on
        if on:
            if not self._signals:
                soon = lambda *_a: self._soon.start()      # noqa: E731
                self._listen(PROPERTIES, "PropertiesChanged", WIRELESS, soon)      # a new list, another network
                self._listen(PROPERTIES, "PropertiesChanged", NAME, soon)          # Wi-Fi on or off
                self._listen(DEVICE, "StateChanged", None, self._device_changed)
                self._listen(ACTIVE, "StateChanged", None, self._active_changed)
            self.refresh()
            self._look()
            self._again.start()
        else:
            self._again.stop()
            self._deaf()

    def _deaf(self):
        if not self._watching and not self._try and not self._hidden:
            for number in self._signals:
                self._bus.signal_unsubscribe(number)
            self._signals = []

    def _look(self, ssid=None):
        """Asks for a new look around. The answer is a signal; too soon after another one is refused."""
        if not self._device or not self._state["on"]:
            return
        wanted = {"ssids": GLib.Variant("aay", [ssid])} if ssid else {}
        self._bus.call(NAME, self._device, WIRELESS, "RequestScan", GLib.Variant("(a{sv})", (wanted,)), None,
                       Gio.DBusCallFlags.NONE, -1, None, None)

    @Slot()
    def refresh(self):
        self._points, self._known, device = {}, {}, ""
        state = {"available": False, "on": True, "nearby": []}
        try:
            objects = self._call("/org/freedesktop", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects").unpack()[0]
            state["on"] = objects.get(ROOT, {}).get(NAME, {}).get("WirelessEnabled", False)
            device, card = next(((path, {**o[DEVICE], **o[WIRELESS]}) for path, o in sorted(objects.items())
                                 if WIRELESS in o and o.get(DEVICE, {}).get("State", 0) > UNMANAGED), ("", {}))
            state["available"] = device != ""
            if device and state["on"]:
                active = card.get("ActiveAccessPoint", "/")
                for path in card.get("AccessPoints", []):
                    point = objects.get(path, {}).get(POINT)
                    if not point or not any(point["Ssid"]):
                        continue            # a hidden one
                    key = bytes(point["Ssid"]).hex()
                    old = self._points.get(key)
                    if old is None or path == active or (old[0] != active and point["Strength"] > old[1]["Strength"]):
                        self._points[key] = (path, point)
                self._known = self._read_known()
                for key, (path, point) in self._points.items():
                    strength = point["Strength"]
                    state["nearby"].append({
                        "key": key, "name": readable(point["Ssid"]), "kind": kind(point), "known": key in self._known,
                        "connected": path == active and card.get("State") == ON,
                        "bars": 3 if strength > 66 else 2 if strength > 33 else 1})
                # By bars, not by the exact strength: otherwise the list never stands still
                state["nearby"].sort(key=lambda n: (not n["connected"], -n["bars"], n["name"].lower(), n["key"]))
        except GLib.Error:
            pass                # no NetworkManager
        self._device = device
        if state != self._state:
            self._state = state
            self.changed.emit()

    def _read_known(self):
        """{key: path} of the networks the computer knows; the one used last when there are more."""
        found = {}
        for path in self._call(ROOT + "/Settings", SETTINGS, "ListConnections").unpack()[0]:
            try:
                settings = self._call(path, CONNECTION, "GetSettings").unpack()[0]      # never has the password
            except GLib.Error:
                continue        # just gone, or of somebody else
            wireless = settings.get("802-11-wireless")
            if not wireless or wireless.get("mode", "infrastructure") != "infrastructure":
                continue
            key, used = bytes(wireless.get("ssid", [])).hex(), settings["connection"].get("timestamp", 0)
            if key not in found or used > found[key][0]:
                found[key] = (used, path)
        return {key: path for key, (_used, path) in found.items()}

    # -- joining -------------------------------------------------------------------------
    @Slot(str, str)
    def join(self, key, password):
        """Joins a network of the list. Without a password: a known one, or one that is open."""
        if self._try or self._hidden:
            return
        if key not in self._points:
            return self.refused.emit(key, self._why(53))
        self._start(key, password, False)

    @Slot(str, str)
    def joinHidden(self, name, password):
        """A network that does not show its name: call it by its name, then it answers."""
        name = name.strip()
        if self._try or self._hidden:
            return
        if not name or len(name.encode()) > 32:
            return self.failed.emit(_("Type the name of the network (at most 32 characters)."))
        if password and not 8 <= len(password) <= 63:
            return self.failed.emit(_("A Wi-Fi password has 8 to 63 characters."))
        self._hidden = (name, password, 10)
        self._look(name.encode())
        self._seek.start()
        self.changed.emit()

    def _sought(self):
        name, password, left = self._hidden
        self.refresh()
        key = name.encode().hex()
        problem = ""
        if key in self._points:
            asks = kind(self._points[key][1])
            if asks == "open" and password:
                problem = _("This network has no password: leave it empty.")
            elif asks in ("psk", "wep") and not password and key not in self._known:
                problem = _("This network needs a password.")
        elif left > 0:
            self._hidden = (name, password, left - 1)
            if left % 3 == 0:
                self._look(name.encode())
            return
        else:
            problem = _("No network with this name was found. Check the name, and whether the network is near enough.")
        self._seek.stop()
        self._hidden = None
        if problem:
            self.changed.emit()
            self.failed.emit(problem)
            self._deaf()
        else:
            self._start(key, password, True)

    def _start(self, key, password, hidden):
        path, point = self._points[key]
        asks, known = kind(point), self._known.get(key, "")
        self._try = {"key": key, "name": readable(point["Ssid"]), "hidden": hidden, "asks": asks,
                     "active": "", "new": "", "reason": 0, "over": False}
        if asks == "enterprise" and not known:
            return self._ended(-1)
        if asks == "psk" and password and not 8 <= len(password.encode()) <= 64:
            return self._ended(-2)
        self._end.start()
        self.changed.emit()
        security = {}
        if password and asks == "psk":
            security = {"key-mgmt": GLib.Variant("s", key_management(point)), "psk": GLib.Variant("s", password)}
        elif password and asks == "wep":
            security = {"key-mgmt": GLib.Variant("s", "none"), "wep-key0": GLib.Variant("s", password),
                        "wep-key-type": GLib.Variant("u", 1)}
        try:
            if known:
                if security:
                    self._new_password(known, security)
                method, params = "ActivateConnection", GLib.Variant("(ooo)", (known, self._device, "/"))
            else:
                # NetworkManager fills in the rest, from the access point
                wireless = {"ssid": GLib.Variant("ay", bytes(point["Ssid"]))}
                if hidden:
                    wireless["hidden"] = GLib.Variant("b", True)
                settings = {"802-11-wireless": wireless}
                if security:
                    settings["802-11-wireless-security"] = security
                method, params = "AddAndActivateConnection", GLib.Variant("(a{sa{sv}}oo)", (settings, self._device, path))
        except GLib.Error as e:
            return self._ended(0, e)
        self._bus.call(NAME, ROOT, NAME, method, params, None, Gio.DBusCallFlags.NONE, -1, None, self._started)

    def _new_password(self, path, security):
        """Gives a known network its new password; the rest of its settings stays as it is."""
        old = self._call(path, CONNECTION, "GetSettings").get_child_value(0)
        settings = {}
        for i in range(old.n_children()):
            group = old.get_child_value(i)
            values = group.get_child_value(1)
            pairs = [values.get_child_value(n) for n in range(values.n_children())]
            settings[group.get_child_value(0).get_string()] = {
                p.get_child_value(0).get_string(): p.get_child_value(1).get_variant() for p in pairs}
        settings["802-11-wireless-security"] = security
        self._call(path, CONNECTION, "Update", GLib.Variant("(a{sa{sv}})", (settings,)))

    def _started(self, bus, result):
        try:
            answer = bus.call_finish(result).unpack()
        except GLib.Error as e:
            return self._ended(0, e) if self._try else None
        if not self._try or self._try["active"]:           # it took too long
            return self._undo(answer[-1], answer[0] if len(answer) == 2 else "")
        self._try["active"] = answer[-1]
        if len(answer) == 2:
            self._try["new"] = answer[0]
        try:                        # it can be over before the answer comes
            state = self._call(answer[-1], PROPERTIES, "Get", GLib.Variant("(ss)", (ACTIVE, "State"))).unpack()[0]
        except GLib.Error:
            state = DEACTIVATED
        self._active_state(state, 0)

    def _device_changed(self, _bus, _sender, path, _interface, _name, params):
        state, _old, reason = params.unpack()
        self._soon.start()
        if self._try and path == self._device and state == FAILED:
            self._try["reason"] = reason

    def _active_changed(self, _bus, _sender, path, _interface, _name, params):
        if self._try and self._try["active"] == path:
            self._active_state(*params.unpack())

    def _active_state(self, state, reason):
        if state == ACTIVATED:
            self._ended(None)
        elif state == DEACTIVATED and not self._try["over"]:
            self._try["over"] = True
            if reason == 9 and not self._try["reason"]:
                self._try["reason"] = 7
            # The device tells more exactly why, sometimes a moment later
            this = self._try
            QTimer.singleShot(300, self, lambda: self._ended(this["reason"]) if self._try is this else None)

    def _why(self, reason):
        if reason == -1:
            return _("This network also asks for a user name, as at a school or a company. Settings cannot join those.")
        if reason == -2:
            return _("A Wi-Fi password has 8 to 63 characters.")
        if reason == 7:             # it asks for the password again
            return _("The password is not right.")
        if reason in (8, 9, 10, 11):
            return _("The network does not let this computer in. Check the password, or try again later.")
        if reason in (5, 6, 15, 16, 17):
            return _("The network gives this computer no address. Try again, or restart the router.")
        if reason == 53:
            return _("This network is out of reach now. Move closer and try again.")
        return _("Joining this network did not work. Try again.")

    def _ended(self, reason, error=None):
        """Joining is over: reason None is good, else a reason of NetworkManager (or one of our own, below 0)."""
        this, self._try = self._try, None
        self._end.stop()
        if this is None:
            return
        if reason is None:
            self.done.emit(_("Connected to %s.") % this["name"])
        else:
            self._undo("" if this["over"] else this["active"], this["new"])
            denied = error is not None and "PermissionDenied" in (Gio.DBusError.get_remote_error(error) or "")
            problem = _("Only an administrator can change this.") if denied else self._why(reason)
            if this["hidden"] or not self._watching:
                self.failed.emit(problem)
            else:
                self.refused.emit(this["key"], problem)
        self.changed.emit()
        if this["active"]:
            self.joined.emit()
        self._soon.start()
        self._deaf()

    def _undo(self, active, new):
        """Stops joining, and takes a new network away again with its wrong password."""
        for path, interface, method, params in ((active, NAME, "DeactivateConnection", GLib.Variant("(o)", (active or "/",))),
                                                (new, CONNECTION, "Delete", None)):
            if path:
                try:
                    self._call(ROOT if interface == NAME else path, interface, method, params)
                except GLib.Error:
                    pass            # already gone

    @Slot()
    def turnOn(self):
        try:
            self._call(ROOT, PROPERTIES, "Set", GLib.Variant("(ssv)", (NAME, "WirelessEnabled", GLib.Variant("b", True))))
        except GLib.Error:
            self.failed.emit(_("Only an administrator can change this."))
        self._soon.start()

    available = Property(bool, lambda self: self._state["available"], notify=changed)
    on = Property(bool, lambda self: self._state["on"], notify=changed)
    nearby = Property("QVariantList", lambda self: self._state["nearby"], notify=changed)
    joining = Property(str, lambda self: self._try["key"] if self._try else "", notify=changed)
    busy = Property(bool, lambda self: self._try is not None or self._hidden is not None, notify=changed)
