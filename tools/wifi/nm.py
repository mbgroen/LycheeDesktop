"""A pretend NetworkManager with a Wi-Fi card, on the bus of the test (tools/wifi-test.sh). It speaks as much
D-Bus as apps/settings/wifi.py needs, in a thread with a connection of its own, and can be told what goes wrong
(`right`, `trouble`, `early`). What it was asked is in `log`."""
import os
import threading

from gi.repository import Gio, GLib

NM, ROOT, FREE = "org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "/org/freedesktop"
DEVICE = ROOT + "/Devices/1"
PSK, SAE, ENTERPRISE = 0x100, 0x400, 0x200
XML = f"""<node>
<interface name="org.freedesktop.DBus.ObjectManager"><method name="GetManagedObjects"><arg type="a{{oa{{sa{{sv}}}}}}" direction="out"/></method></interface>
<interface name="org.freedesktop.DBus.Properties">
 <method name="Get"><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="v" direction="out"/></method>
 <method name="Set"><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="v" direction="in"/></method></interface>
<interface name="{NM}">
 <method name="ActivateConnection"><arg type="o" direction="in"/><arg type="o" direction="in"/><arg type="o" direction="in"/><arg type="o" direction="out"/></method>
 <method name="AddAndActivateConnection"><arg type="a{{sa{{sv}}}}" direction="in"/><arg type="o" direction="in"/><arg type="o" direction="in"/><arg type="o" direction="out"/><arg type="o" direction="out"/></method>
 <method name="DeactivateConnection"><arg type="o" direction="in"/></method></interface>
<interface name="{NM}.Settings"><method name="ListConnections"><arg type="ao" direction="out"/></method></interface>
<interface name="{NM}.Settings.Connection"><method name="GetSettings"><arg type="a{{sa{{sv}}}}" direction="out"/></method>
 <method name="Update"><arg type="a{{sa{{sv}}}}" direction="in"/></method><method name="Delete"/></interface>
<interface name="{NM}.Device.Wireless"><method name="RequestScan"><arg type="a{{sv}}" direction="in"/></method></interface>
</node>"""


class Pretend:
    def __init__(self, bus, context):
        self.context = context
        self.bus, self.log, self.points, self.known, self.active, self.n = bus, [], {}, {}, {}, 0
        self.on, self.card, self.current, self.state = True, True, "/", 30
        self.right = {}             # name: its password
        self.hidden = {}            # name: how it is, once it is called by its name
        self.trouble = {}           # name: (reason of the device, reason of the connection)
        self.early = False          # it is over before the answer comes
        node = Gio.DBusNodeInfo.new_for_xml(XML)
        self.faces = {i.name: i for i in node.interfaces}
        for path, names in ((FREE, ["org.freedesktop.DBus.ObjectManager"]), (ROOT, [NM, "org.freedesktop.DBus.Properties"]),
                            (ROOT + "/Settings", [NM + ".Settings"]), (DEVICE, [NM + ".Device.Wireless"])):
            for name in names:
                self.show(path, name)

    def later(self, ms, what):
        source = GLib.timeout_source_new(ms)
        source.set_callback(lambda *_a: bool(what()) and False)
        source.attach(self.context)

    def show(self, path, face):
        """Only in the thread of this one: an answer from the thread of the test would wait for itself."""
        if self.context.is_owner():
            self.bus.register_object(path, self.faces[face], self.call, None, None)
        else:
            shown = threading.Event()
            self.later(0, lambda: (self.show(path, face), shown.set()))
            shown.wait(5)

    def tell(self, path, face, signal, value):
        self.bus.emit_signal(None, path, face, signal, value)

    def news(self, face=NM + ".Device.Wireless", path=DEVICE):
        self.tell(path, "org.freedesktop.DBus.Properties", "PropertiesChanged", GLib.Variant("(sa{sv}as)", (face, {}, [])))

    def point(self, name, strength=80, rsn=PSK, flags=1):
        self.n += 1
        path = f"{ROOT}/AccessPoint/{self.n}"
        self.points[path] = {"Ssid": name if isinstance(name, bytes) else name.encode(), "Strength": strength, "RsnFlags": rsn, "Flags": flags}
        return path

    def know(self, name, password="", **more):
        self.n += 1
        path = f"{ROOT}/Settings/{self.n}"
        self.known[path] = {"connection": {"id": GLib.Variant("s", name), "type": GLib.Variant("s", "802-11-wireless"), "timestamp": GLib.Variant("t", self.n)},
                            "802-11-wireless": {"ssid": GLib.Variant("ay", name.encode())}, **more}
        if password:
            self.known[path]["802-11-wireless-security"] = {"key-mgmt": GLib.Variant("s", "wpa-psk"), "psk": GLib.Variant("s", password)}
        self.show(path, NM + ".Settings.Connection")
        return path

    def name(self, path):
        return bytes(self.known[path]["802-11-wireless"]["ssid"].unpack()).decode()

    def names(self):
        return [self.name(p) for p in self.known]

    def objects(self):
        v = GLib.Variant
        out = {ROOT: {NM: {"WirelessEnabled": v("b", self.on)}}}
        if self.card:
            out[DEVICE] = {NM + ".Device": {"State": v("u", self.state if self.on else 20)},
                           NM + ".Device.Wireless": {"ActiveAccessPoint": v("o", self.current), "AccessPoints": v("ao", list(self.points))}}
        for path, p in self.points.items():
            out[path] = {NM + ".AccessPoint": {"Ssid": v("ay", p["Ssid"]), "Strength": v("y", p["Strength"]), "Flags": v("u", p["Flags"]),
                                               "WpaFlags": v("u", 0), "RsnFlags": v("u", p["RsnFlags"])}}
        return out

    def join(self, known):
        self.n += 1
        active, name = f"{ROOT}/ActiveConnection/{self.n}", self.name(known)
        self.active[active] = 1
        self.show(active, "org.freedesktop.DBus.Properties")
        given = self.known[known].get("802-11-wireless-security", {}).get("psk")
        wrong = self.right.get(name) and (given is None or given.unpack() != self.right[name])
        reasons = (7, 9) if wrong else self.trouble.get(name)
        if reasons == "never":
            return active

        def end():
            if active not in self.active:
                return
            if reasons:
                self.active[active] = 4
                self.tell(active, NM + ".Connection.Active", "StateChanged", GLib.Variant("(uu)", (4, reasons[1])))
                self.tell(DEVICE, NM + ".Device", "StateChanged", GLib.Variant("(uuu)", (120, 60, reasons[0])))
            else:
                self.active[active] = 2
                self.current = max((p for p, a in self.points.items() if a["Ssid"] == name.encode()), key=lambda p: self.points[p]["Strength"])
                self.state = 100
                self.tell(active, NM + ".Connection.Active", "StateChanged", GLib.Variant("(uu)", (2, 1)))
                self.news()
        end() if self.early else self.later(500, end)
        return active

    def call(self, _bus, _who, path, _face, method, params, answer):
        args = params.unpack()
        self.log.append((method, args))
        v, back = GLib.Variant, None
        if method == "GetManagedObjects":
            back = v("(a{oa{sa{sv}}})", (self.objects(),))
        elif method == "ListConnections":
            back = v("(ao)", (list(self.known),))
        elif method == "GetSettings":
            hide = {g: {k: x for k, x in s.items() if k != "psk"} for g, s in self.known[path].items()}
            back = v("(a{sa{sv}})", (hide,))
        elif method == "Update":
            new = {}
            groups = params.get_child_value(0)
            for g in (groups.get_child_value(i) for i in range(groups.n_children())):
                pairs = g.get_child_value(1)
                pairs = [pairs.get_child_value(i) for i in range(pairs.n_children())]
                new[g.get_child_value(0).unpack()] = {p.get_child_value(0).unpack(): p.get_child_value(1).get_variant() for p in pairs}
            self.known[path] = new
        elif method == "Delete":
            del self.known[path]
        elif method == "Get":
            back = v("(v)", (v("ao", []) if path == ROOT else v("u", self.active.get(path, 4)),))
        elif method == "Set":
            self.on = args[2]
            self.news(NM, ROOT)
        elif method == "ActivateConnection":
            back = v("(o)", (self.join(args[0]),))
        elif method == "AddAndActivateConnection":
            wireless = args[0]["802-11-wireless"]
            new = self.know(bytes(wireless["ssid"]).decode(), args[0].get("802-11-wireless-security", {}).get("psk", ""))
            back = v("(oo)", (new, self.join(new)))
        elif method == "DeactivateConnection":
            self.active.pop(args[0], None)
        elif method == "RequestScan":
            for name in args[0].get("ssids", []):
                how = self.hidden.pop(bytes(name).decode(), None)
                if how is not None:
                    self.point(bytes(name), **how)
            self.later(200, self.news)
        answer.return_value(back)


def start():
    """Starts it on the bus of the test, which must not be the one of the system."""
    address, ready, made = os.environ["DBUS_SYSTEM_BUS_ADDRESS"], threading.Event(), []
    assert address == os.environ["DBUS_SESSION_BUS_ADDRESS"], "only on the bus of the test"

    def run():
        context = GLib.MainContext.new()
        context.acquire()
        context.push_thread_default()
        bus = Gio.DBusConnection.new_for_address_sync(
            address, Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION, None, None)
        made.append(Pretend(bus, context))
        bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "RequestName",
                      GLib.Variant("(su)", (NM, 0)), None, Gio.DBusCallFlags.NONE, -1, None)
        ready.set()
        GLib.MainLoop.new(context, False).run()
    threading.Thread(target=run, daemon=True).start()
    assert ready.wait(5)
    return made[0]
