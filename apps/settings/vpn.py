"""VPN connections for Settings → Network, through NetworkManager as the person who is logged in.

vpnfile.py reads the provider's file. NetworkManager keeps the connection, with its keys and
passwords, readable for root only (/etc/NetworkManager/system-connections); they go there over
D-Bus, never on a command line. Only the certificates of OpenVPN need the root helper
lychee-vpn, since NetworkManager wants those as files.
"""
import ipaddress
import json
import socket
import time
from pathlib import Path

from gi.repository import Gio, GLib
from PySide6.QtCore import QObject, QProcess, Property, QTimer, Signal, Slot

import vpnfile
from filewindow import FileWindow
from lychee_app import HELPERS, _, helper_problem, run_helper

NAME = "org.freedesktop.NetworkManager"
ROOT = "/org/freedesktop/NetworkManager"
SETTINGS, CONNECTION, ACTIVE = NAME + ".Settings", NAME + ".Settings.Connection", NAME + ".Connection.Active"
PROPERTIES = "org.freedesktop.DBus.Properties"
PLUGIN = Path("/usr/lib/NetworkManager/VPN/nm-openvpn-service.name")
ACTIVATING, ACTIVATED, DEACTIVATED = 1, 2, 4
ANSWER = 15                 # seconds a WireGuard server gets; it tries again every 5


class Vpn(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        self._list = []
        self._plan = None           # the file that was read, until it is added
        self._busy = ""             # "add", "install" or the uuid of the connection
        self._trying = None         # (uuid, path of the active connection) while connecting
        self._reasons = {}          # why an active connection ended
        self._until = 0
        self._window = FileWindow(self, self.read, lambda text: self.failed.emit(_("That did not work: %s") % text))
        self._soon = QTimer(self, singleShot=True, interval=150)
        self._soon.timeout.connect(self.refresh)
        self._wait = QTimer(self, interval=400)
        self._wait.timeout.connect(self._answered)
        try:
            self._bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
            # Also when it is changed elsewhere, or the connection is lost
            self._bus.signal_subscribe(NAME, ACTIVE, "StateChanged", None, None, Gio.DBusSignalFlags.NONE, self._state_changed)
            self._bus.signal_subscribe(NAME, SETTINGS, None, None, None, Gio.DBusSignalFlags.NONE, lambda *_a: self._soon.start())
        except GLib.Error:
            self._bus = None

    # -- NetworkManager ------------------------------------------------------------
    def _call(self, path, interface, method, params=None):
        if self._bus is None:
            raise GLib.Error(_("NetworkManager does not answer."))
        out = self._bus.call_sync(NAME, path, interface, method, params, None, Gio.DBusCallFlags.NONE, 5000, None)
        return out.unpack()

    def _get(self, path, interface, name):
        return self._call(path, PROPERTIES, "Get", GLib.Variant("(ss)", (interface, name)))[0]

    def _problem(self, error):
        if "PermissionDenied" in (Gio.DBusError.get_remote_error(error) or ""):
            return _("Only an administrator can change this.")
        text = error.message
        return _("That did not work: %s") % (text.split(": ", 1)[1] if text.startswith("GDBus.Error:") and ": " in text else text)

    def _actives(self):
        """{uuid: path} of what is connected or connecting."""
        found = {}
        for path in self._get(ROOT, NAME, "ActiveConnections"):
            try:
                if self._get(path, ACTIVE, "State") in (ACTIVATING, ACTIVATED):
                    found[self._get(path, ACTIVE, "Uuid")] = path
            except GLib.Error:
                pass            # just gone
        return found

    @Slot()
    def refresh(self):
        found = []
        try:
            actives = self._actives()
            for path in self._call(ROOT + "/Settings", SETTINGS, "ListConnections")[0]:
                try:
                    settings = self._call(path, CONNECTION, "GetSettings")[0]      # never has the passwords
                except GLib.Error:
                    continue
                kind = settings["connection"]["type"]
                if kind not in ("wireguard", "vpn"):
                    continue
                uuid = settings["connection"]["uuid"]
                openvpn = settings.get("vpn", {}).get("service-type") == vpnfile.OPENVPN
                peers = settings.get("wireguard", {}).get("peers", [])
                everything = any("0.0.0.0/0" in p.get("allowed-ips", []) for p in peers) if kind == "wireguard" \
                    else not settings.get("ipv4", {}).get("never-default", False)
                entry = {"uuid": uuid, "path": path, "name": vpnfile.clean_name(settings["connection"]["id"]) or "VPN",
                         "kind": "WireGuard" if kind == "wireguard" else "OpenVPN" if openvpn else "VPN",
                         "all": everything, "choice": openvpn, "state": "off", "dns": True,
                         "networks": [n for p in peers for n in p.get("allowed-ips", [])]}
                if uuid in actives:
                    entry.update(self._now(actives[uuid], kind))
                if self._trying and self._trying[0] == uuid:
                    entry["state"] = "connecting"
                found.append(entry)
        except GLib.Error:
            found = []          # no NetworkManager
        self._list = sorted(found, key=lambda e: e["name"].lower())
        self.changed.emit()

    def _now(self, active, kind):
        """How an active connection is doing."""
        try:
            if self._get(active, ACTIVE, "State") != ACTIVATED:
                return {"state": "connecting"}
            servers = []
            for config, version in (("Ip4Config", "IP4Config"), ("Ip6Config", "IP6Config")):
                path = self._get(active, ACTIVE, config)
                if path != "/":
                    servers += self._get(path, f"{NAME}.{version}", "NameserverData" if version == "IP4Config" else "Nameservers")
            # NetworkManager calls WireGuard connected as soon as it is set up, also without a server
            on = kind != "wireguard" or self._received(active) > 0
            return {"state": "on" if on else "silent", "dns": bool(servers)}
        except GLib.Error:
            return {"state": "off"}

    def _received(self, active):
        """How much the server of a WireGuard connection has sent."""
        try:
            device = self._get(active, ACTIVE, "Devices")[0]
            card = self._get(device, NAME + ".Device", "Interface")
            return int(Path("/sys/class/net", card, "statistics/rx_bytes").read_text())
        except (GLib.Error, IndexError, OSError, ValueError):
            return 0

    # -- connecting ------------------------------------------------------------------
    def _find(self, uuid):
        return next((e for e in self._list if e["uuid"] == uuid), None)

    @Slot(str)
    def connectTo(self, uuid):
        """One VPN at a time: the others are disconnected first."""
        entry = self._find(uuid)
        if self._busy or not entry:
            return
        self._busy, self._trying, self._reasons = uuid, (uuid, ""), {}
        self.refresh()
        try:
            for other, path in self._actives().items():
                if self._find(other):
                    self._call(ROOT, NAME, "DeactivateConnection", GLib.Variant("(o)", (path,)))
        except GLib.Error as e:
            return self._ended(self._problem(e))
        self._bus.call(NAME, ROOT, NAME, "ActivateConnection", GLib.Variant("(ooo)", (entry["path"], "/", "/")), None,
                       Gio.DBusCallFlags.NONE, -1, None, self._started)

    def _started(self, bus, result):
        try:
            path = bus.call_finish(result).unpack()[0]
        except GLib.Error as e:
            return self._ended(self._problem(e))
        if not self._trying:            # stopped in the meantime
            return self._stop(path)
        self._trying = (self._trying[0], path)
        self._until = 0
        if path in self._reasons:       # it was over before the answer came
            return self._ended(self._why(self._reasons[path]))
        try:
            if self._get(path, ACTIVE, "State") == ACTIVATED:
                self._ready()
        except GLib.Error:
            self._ended(self._why(0))

    def _state_changed(self, _bus, _sender, path, _interface, _name, params):
        state, reason = params.unpack()
        self._soon.start()
        if state == DEACTIVATED:
            self._reasons[path] = reason
        if self._trying and self._trying[1] == path:
            if state == ACTIVATED:
                self._ready()
            elif state == DEACTIVATED:
                self._ended(self._why(reason))

    def _why(self, reason):
        if reason in (9, 10):       # no secrets, login failed: it asks again, and nobody answers
            return _("The VPN does not accept the user name or password. Remove it, and add it again with the right ones.")
        if reason in (5, 6):
            return _("The server of the VPN does not answer.")
        if reason in (7, 8):
            return _("The VPN program did not start.")
        return _("The VPN could not connect. The server may be off, or the file may be too old: download it again.")

    def _ready(self):
        """NetworkManager is ready. For WireGuard that says nothing: wait for the server."""
        entry = self._find(self._trying[0])
        if entry and entry["kind"] == "WireGuard":
            if not self._until:
                self._until = time.monotonic() + ANSWER
                self._knock(entry)
                self._wait.start()
            return
        self._ended("")

    def _knock(self, entry):
        """WireGuard only calls the server when there is something to send: a few empty packets."""
        for text in entry["networks"][:8]:
            net = ipaddress.ip_network(text)
            target = net.network_address + (1 if net.num_addresses > 1 else 0)
            if net.prefixlen == 0:
                target = "192.0.2.1" if net.version == 4 else "2001:db8::1"      # belong to nobody
            try:
                with socket.socket(socket.AF_INET6 if net.version == 6 else socket.AF_INET, socket.SOCK_DGRAM) as s:
                    s.sendto(b"", (str(target), 9))
            except OSError:
                pass

    def _answered(self):
        if not self._trying:
            return self._wait.stop()
        if self._received(self._trying[1]) > 0:
            self._ended("")
        elif time.monotonic() > self._until:
            path = self._trying[1]
            self._ended(_("The server of the VPN does not answer, so the VPN is off again. Check your internet connection, or download a new file."))
            self._stop(path)

    def _ended(self, problem):
        uuid = self._trying[0] if self._trying else ""
        entry = self._find(uuid)
        self._wait.stop()
        self._busy, self._trying = "", None
        self.refresh()
        if problem:
            self.failed.emit(problem)
        elif entry:
            self.done.emit(_("Connected to %s.") % entry["name"])

    def _stop(self, path):
        try:
            self._call(ROOT, NAME, "DeactivateConnection", GLib.Variant("(o)", (path,)))
        except GLib.Error as e:
            if "NotActive" not in (Gio.DBusError.get_remote_error(e) or ""):
                self.failed.emit(self._problem(e))
        self._soon.start()

    @Slot(str)
    def disconnectFrom(self, uuid):
        if self._trying and self._trying[0] == uuid:
            self._wait.stop()
            path = self._trying[1]
            self._busy, self._trying = "", None
        else:
            try:
                path = self._actives().get(uuid)
            except GLib.Error:
                path = None
        if path:
            self._stop(path)
        self.refresh()

    @Slot(str)
    def remove(self, uuid):
        entry = self._find(uuid)
        if self._busy or not entry:
            return
        try:
            self._call(entry["path"], CONNECTION, "Delete")
        except GLib.Error as e:
            self.failed.emit(self._problem(e))
            return
        if entry["kind"] == "OpenVPN":
            self._helper("remove", {"uuid": uuid}, lambda ok, _err: None if ok else
                         self.failed.emit(_("The VPN is removed, but its certificates could not be deleted.")))
        self.refresh()

    @Slot(str, bool)
    def setAll(self, uuid, everything):
        """OpenVPN: all traffic through the VPN, or only that for the VPN's own network."""
        entry = self._find(uuid)
        if self._busy or not entry or not entry["choice"]:
            return
        self._busy = uuid
        self.changed.emit()
        no, sign = ("no", "+") if everything else ("yes", "-")
        change = []
        for ip in ("ipv4", "ipv6"):
            change += [f"{ip}.never-default", no, f"{ip}.dns-priority", "-50" if everything else "0", f"{sign}{ip}.dns-search", "~"]
            if everything:
                change += [f"{ip}.ignore-auto-routes", "no"]
        change += [f"{sign}ipv6.routes", "::/0 75 type=unreachable"]
        proc = QProcess(self)

        def finished(code, _status):
            error = bytes(proc.readAllStandardError()).decode(errors="replace").strip().replace("Error: ", "")
            proc.deleteLater()
            self._busy = ""
            again = entry["state"] != "off"
            self.refresh()
            if code != 0:
                self.failed.emit(_("That did not work: %s") % (error or _("no permission")))
            elif again:
                self.connectTo(uuid)        # used from the next connection on
        proc.finished.connect(finished)
        proc.start("nmcli", ["connection", "modify", uuid, *change])

    # -- adding ------------------------------------------------------------------------
    @Slot()
    def choose(self):
        if not self._busy:
            self._window.open(_("Choose the file of your VPN provider"), _("Open"))

    @Slot(str)
    def read(self, path):
        self._read(lambda: vpnfile.read(path))

    @Slot("QVariantMap")
    def typed(self, values):
        """WireGuard by hand: the same checks as for a file."""
        v = {k: " ".join(str(x).split()) for k, x in values.items()}
        text = (f"[Interface]\nPrivateKey = {v['key']}\nAddress = {v['address']}\n" + (f"DNS = {v['dns']}\n" if v["dns"] else "")
                + f"[Peer]\nPublicKey = {v['public']}\n" + (f"PresharedKey = {v['shared']}\n" if v["shared"] else "")
                + f"Endpoint = {v['server']}\nAllowedIPs = {v['networks'] or '0.0.0.0/0, ::/0'}\n")
        fields = {"PrivateKey": _("Your private key"), "Address": _("Your address in the VPN"), "DNS": _("DNS servers"),
                  "PublicKey": _("Public key of the server"), "PresharedKey": _("Shared key"), "Endpoint": _("Server"),
                  "AllowedIPs": _("Networks")}

        def parse():
            for line in text.splitlines():
                option, equals, value = line.partition(" = ")
                if equals and not value.strip():
                    raise vpnfile.Problem(_("Fill in: %s") % fields[option])
            try:
                return vpnfile.parse(text, "WireGuard")
            except vpnfile.WrongLine as e:
                raise vpnfile.Problem(_("This is not right: %s") % fields[e.option]) from None
        self._read(parse)

    def _read(self, reader):
        if self._busy:
            return
        try:
            self._plan = reader()
        except vpnfile.Problem as e:
            self._plan = None
            self.failed.emit(str(e))
        self.changed.emit()

    @Slot()
    def cancel(self):
        if self._busy not in ("add", "install"):
            self._plan = None
            self.changed.emit()

    @Slot(str, str, str, str)
    def add(self, name, username, password, keypass):
        plan = self._plan
        if self._busy or not plan:
            return
        username, password = username or plan.username, password or plan.password
        if "login" in plan.asks and not (username and password):
            self.failed.emit(_("Fill in the user name and the password of the VPN."))
            return
        if "keypass" in plan.asks and not keypass:
            self.failed.emit(_("Fill in the password of the key."))
            return
        if not (username + password + keypass).isprintable():
            self.failed.emit(_("There is a character in it that cannot be used."))
            return
        settings = {k: dict(v) for k, v in plan.settings.items()}
        taken = {e["name"] for e in self._list}
        wanted = vpnfile.clean_name(name) or plan.name
        name, nr = wanted, 2
        while name in taken:
            name, nr = f"{wanted} {nr}", nr + 1
        settings["connection"]["id"] = GLib.Variant("s", name)
        if plan.kind == "openvpn":
            secrets = {}
            if "login" in plan.asks:
                settings["vpn"]["data"] = GLib.Variant("a{ss}", {**settings["vpn"]["data"].unpack(), "username": username})
                secrets["password"] = password
            if "keypass" in plan.asks:
                secrets["cert-pass"] = keypass
            if secrets:
                settings["vpn"]["secrets"] = GLib.Variant("a{ss}", secrets)
        uuid = settings["connection"]["uuid"].unpack()

        def ended(problem):
            self._busy = ""
            if not problem:
                self._plan = None
            self.refresh()
            if problem:
                self.failed.emit(problem)
            else:
                self.done.emit(_("%s is added.") % name)

        def installed(ok, error):
            if not ok:
                return ended(_("OpenVPN could not be installed: %s") % error)
            self._busy = "add"
            self.changed.emit()
            self._helper("store", {"uuid": uuid, "files": plan.files}, stored)

        def stored(ok, error):
            if not ok:
                return ended(_("That did not work: %s") % error)
            try:
                self._call(ROOT + "/Settings", SETTINGS, "AddConnection2",
                           GLib.Variant("(a{sa{sv}}ua{sv})", (settings, 1, {})))       # 1: on the disk
            except GLib.Error as e:
                if plan.files:
                    self._helper("remove", {"uuid": uuid}, lambda *_a: None)
                return ended(self._problem(e))
            ended("")

        self._busy = "add"
        if plan.kind == "wireguard":
            return stored(True, "")
        if PLUGIN.exists():
            return installed(True, "")
        self._busy = "install"          # only suggested by our package: not everybody needs it
        self.changed.emit()
        run_helper(self, ["lychee-packages", "install", "network-manager-openvpn"], installed)

    def _helper(self, word, message, finished):
        proc = QProcess(self)

        def ended(code, _status):
            error = bytes(proc.readAllStandardError()).decode(errors="replace").strip()
            proc.deleteLater()
            finished(code == 0, helper_problem(error) or _("no permission"))
        proc.finished.connect(ended)
        proc.start("sudo", ["-n", str(HELPERS / "lychee-vpn"), word])
        proc.write(json.dumps(message).encode())
        proc.closeWriteChannel()

    def _shown(self):
        """What the page may know of the file: no keys."""
        p = self._plan
        if not p:
            return {"there": False}
        return {"there": True, "kind": "WireGuard" if p.kind == "wireguard" else "OpenVPN", "name": p.name, "username": p.username,
                "password": bool(p.password), "login": "login" in p.asks, "keypass": "keypass" in p.asks, "commands": p.commands,
                "ignored": p.ignored, "all": p.all, "networks": p.networks, "dns": p.dns}

    connections = Property("QVariantList", lambda self: self._list, notify=changed)
    plan = Property("QVariantMap", _shown, notify=changed)
    busy = Property(str, lambda self: self._busy, notify=changed)
