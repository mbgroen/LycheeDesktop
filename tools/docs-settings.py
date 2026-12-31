"""Starts Settings with pretend speakers, Bluetooth devices, networks, printers, people and apps, for the
pictures in the documentation, so nobody's own things are in them. Used on the Pi by tools/docs-shots.sh:

    python3 docs-settings.py <lychee folder> <page>      page "overview": the overview Settings starts with;
                                                         "wifi": the page Wi-Fi and network, joining a network nearby
"""
import json
import os
import sys

code, page = sys.argv[1:3]
to_end = "end" in sys.argv[3:]     # scrolled to the end of the page
show_help = page == "help"      # the Appearance page with its help open
show_editor = page == "theme-editor"      # the Appearance page with the colours of a theme open
show_wifi = page == "wifi"      # the page Wi-Fi and network, with the password of a network nearby
show_remove = page == "users-remove"      # the page People, asking whether to remove Sam (tools/look.sh)
page = "users" if show_remove else "appearance" if show_help or show_editor else "network" if show_wifi else page
sys.path[:0] = [code + "/apps/settings", code + "/apps/common"]
sys.argv = [code + "/apps/settings/settings.py", "--" + page] + (["--plugged"] if page == "defaults" else [])     # the end of Default apps
GB = 1024 ** 3


def disk(name, tran, model, parts):
    return {"name": name, "path": "/dev/" + name, "type": "disk", "tran": tran, "model": model, "disk-seq": 1,
            "size": sum(p["size"] for p in parts), "children": parts}


def part(name, label, fstype, size, used, mount):
    return {"name": name, "path": "/dev/" + name, "label": label, "fstype": fstype, "size": size, "uuid": name,
            "fsused": used, "fsavail": size - used, "mountpoint": mount, "mountpoints": [mount], "type": "part"}


LSBLK = {"blockdevices": [
    disk("mmcblk0", "mmc", None, [part("mmcblk0p1", "bootfs", "vfat", GB // 2, GB // 12, "/boot/firmware"),
                                  part("mmcblk0p2", "rootfs", "ext4", 63 * GB, 14 * GB, "/")]),
    disk("sda", "usb", "USB stick", [part("sda1", "HOLIDAY", "exfat", 32 * GB, 13 * GB, "/media/pi/HOLIDAY")]),
    disk("sdb", "usb", "Portable SSD", [part("sdb1", "Backup", "ext4", 500 * GB, 136 * GB, "/media/pi/Backup")])]}

settings_dir = os.environ["HOME"] + "/.config/lychee"
os.makedirs(settings_dir, exist_ok=True)
with open(settings_dir + "/notification-apps.json", "w") as f:
    json.dump(["Calendar", "Drives", "Geary", "Market"], f)
with open(settings_dir + "/notifications.json", "w") as f:
    json.dump({"lockScreen": True, "off": ["Market"]}, f)

# A theme of your own: the example of docs/themes.md
import themes    # noqa: E402
themes.add({**themes.check({**themes.THEMES["Orange"], "name": "Mango"}), "accent": "#B45309", "dark": "#7C3A06", "soft": "#FDEFD5",
            "sky1": "#FFF4DC", "sky2": "#FFE0B0", "sky3": "#F9C48A", "sun": "#FFFBEF",
            "hill1": "#F0B062", "hill2": "#C97B2B", "hill3": "#6E4A1C"})

import boot      # noqa: E402
import devices   # noqa: E402
import disks     # noqa: E402
real_run = boot.run
extras = ("pcie-gen3", "infrared", "wifi-off", "bluetooth-off", "sound-dac", "sound-dacplus", "sound-iqaudio")
CONFIG = {"family": "pi5", "overclock": "none", "profiles": {"fast": 2600, "faster": 2800}, "ownSpeed": False, "i2c": False,
          "overlays": {n: {"on": n == "pcie-gen3", "byHand": False} for n in extras}, "turns": {}}
boot.Boot._connected = classmethod(lambda cls: ["HDMI-A-1"])
disks.run = boot.run = lambda *args, **more: (json.dumps(LSBLK) if args[0] == "lsblk" else "/dev/mmcblk0p2" if args[0] == "findmnt"
                                  else json.dumps(CONFIG) if args[-1] == "show"
                                  else real_run(*args, **more))


def speaker(name, volume):
    return {"name": name, "label": name, "index": 1, "volume": volume, "muted": False, "balance": 0, "stereo": True}


class PretendSound(devices.Sound):
    def refresh(self):
        out, mic = speaker("Living room speaker", 0.55), speaker("USB microphone", 0.7)
        self._state = {"outputs": [out, speaker("HDMI", 0.8)], "inputs": [mic], "output": out, "input": mic,
                       "apps": [{"index": 1, "label": "Chromium", "detail": "", "volume": 0.8, "muted": False},
                                {"index": 2, "label": "Music", "detail": "", "volume": 0.6, "muted": False}],
                       "alert": "message", "airplay": False}
        self._level = 0.2
        self.changed.emit()
        self.levelChanged.emit()


def gadget(name, icon, connected, battery):
    return {"path": "/" + name, "name": name, "icon": icon, "connected": connected, "trusted": True,
            "battery": battery, "busy": ""}


class PretendBluetooth(devices.BluetoothDevices):
    def refresh(self):
        self._state = {"available": True, "on": True, "name": "raspberrypi",
                       "paired": [gadget("Headphones", "audio-headphones", True, 80),
                                  gadget("Keyboard", "input-keyboard", True, 65),
                                  gadget("Mouse", "input-mouse", False, -1)],
                       "nearby": [gadget("Game controller", "input-gaming", False, -1)]}
        self.changed.emit()


devices.Sound, devices.BluetoothDevices = PretendSound, PretendBluetooth


import overview  # noqa: E402


class PretendOverview(overview.Overview):
    def refresh(self):
        self._set(about="Raspberry Pi 5 Model B · 8 GB · Lychee Desktop", updates=3, lychee=True)


overview.Overview = PretendOverview


# A touch display with a 4K monitor
def monitor(name, model, mm, x, scale, modes):
    return {"name": name, "make": "", "model": model, "serial": "1", "physical_size": {"width": mm[0], "height": mm[1]},
            "enabled": True, "position": {"x": x, "y": 0}, "transform": "normal", "scale": scale,
            "modes": [{"width": w, "height": h, "refresh": 60.0, "preferred": i == 0, "current": i == 0} for i, (w, h) in enumerate(modes)]}


import screens   # noqa: E402
SCREENS = screens.understand([monitor("DSI-1", "Touch display", (309, 174), 0, 1.0, [(1920, 1080)]),
                              monitor("HDMI-A-1", "Monitor 27 inch 4K", (600, 340), 1920, 1.5, [(3840, 2160), (2560, 1440), (1920, 1080)])])
screens.look = lambda: SCREENS
import lychee_app  # noqa: E402

if show_help:
    from PySide6.QtCore import QMetaObject, QObject, QTimer
    load = lychee_app.load_window

    def load_and_open(*args):
        engine = load(*args)
        button = engine.rootObjects()[0].findChild(QObject, "helpButton")
        QTimer.singleShot(1500, lambda: QMetaObject.invokeMethod(button, "open"))
        return engine

    lychee_app.load_window = load_and_open

if show_editor:
    from PySide6.QtCore import QObject, QPointF, QTimer
    load = lychee_app.load_window

    def load_and_edit(*args):
        engine = load(*args)
        editor = engine._context["editor"]

        def start():
            editor.start()
            editor.type("#0E7490")

        def scroll():
            item = engine.rootObjects()[0].findChild(QObject, "themeEditor")
            page = item
            while page.property("contentY") is None:
                page = page.parentItem()
            page.setProperty("contentY", item.mapToItem(page, QPointF(0, 0)).y() + page.property("contentY") - 8)
        QTimer.singleShot(1000, start)
        QTimer.singleShot(2000, scroll)
        return engine

    lychee_app.load_window = load_and_edit

if show_wifi:
    from PySide6.QtCore import QObject, QPointF, QTimer
    load = lychee_app.load_window

    def load_and_ask(*args):
        engine = load(*args)

        def ask():
            item = engine.rootObjects()[0].findChild(QObject, "wifiNearby")
            item.setProperty("asking", "Living room")
            todo = [item]            # the rows of a Repeater are only found as items
            while todo:
                some = todo.pop()
                todo += some.childItems()
                if some.objectName() == "wifi-password" and some.isVisible():
                    some.setProperty("text", "pretend password")
            page = item
            while page.property("contentY") is None:
                page = page.parentItem()
            page.setProperty("contentY", item.mapToItem(page, QPointF(0, 0)).y() + page.property("contentY") - 60)
        QTimer.singleShot(2500, ask)
        return engine

    lychee_app.load_window = load_and_ask

if show_remove:
    from PySide6.QtCore import QPointF, QTimer
    load = lychee_app.load_window

    def load_and_remove(*args):
        engine = load(*args)

        def ask():
            todo = [engine.rootObjects()[0].contentItem()]
            while todo:
                some = todo.pop()
                todo += some.childItems()
                if some.property("mode") is not None and some.property("open") is not None:
                    some.setProperty("open", "sam")
                    some.setProperty("mode", "remove")

        def scroll():
            todo = [engine.rootObjects()[0].contentItem()]
            while todo:
                some = todo.pop()
                todo += some.childItems()
                if some.isVisible() and str(some.property("label") or "") in ("Remove with the files", "Mit Dateien entfernen"):
                    flick = some
                    while flick.property("contentY") is None:
                        flick = flick.parentItem()
                    y = some.mapToItem(flick, QPointF(0, 0)).y() + flick.property("contentY")
                    flick.setProperty("contentY", y - flick.height() + some.height() + 40)
        QTimer.singleShot(2500, ask)
        QTimer.singleShot(3500, scroll)
        return engine

    lychee_app.load_window = load_and_remove

import settings  # noqa: E402


class PretendSystem(settings.System):
    def refresh(self):
        super().refresh()
        self._state.update(hostname="raspberrypi", networkName="raspberrypi.local", ssh=True, vnc=True)
        self.changed.emit()


class PretendNetwork(settings.Network):
    def refresh(self):
        self._devices = [{"device": "wlan0", "wifi": True, "connection": "Home", "address": "192.168.1.20",
                          "prefix": "24", "gateway": "192.168.1.1", "dns": "192.168.1.1", "mac": "2C:CF:67:00:00:01"}]
        self._wifi = [{"name": "Home", "uuid": "1", "priority": 2, "connected": True},
                      {"name": "Library", "uuid": "2", "priority": 1, "connected": False}]
        self._wired = []
        self._make_qr()
        self.changed.emit()


class PretendWifi(settings.Wifi):
    def watch(self, on):
        self.refresh()

    def refresh(self):
        def one(name, bars, kind="psk", known=False, connected=False):
            return {"key": name, "name": name, "bars": bars, "kind": kind, "known": known, "connected": connected}
        self._state = {"available": True, "on": True, "nearby": [
            one("Home", 3, known=True, connected=True), one("Kitchen", 3), one("Living room", 3), one("Library", 2, known=True),
            one("Library guests", 2, "open"), one("Garden house", 1), one("Holiday park", 1)]}
        self.changed.emit()


def ink(label, level, colour):
    return {"label": label, "level": level, "low": level <= 10, "colours": [colour], "text": "%d%%" % level}


class PretendPrinters(settings.Printers):
    def refresh(self):
        self._apply(True, [{"name": "Office", "label": "Office printer", "model": "Prints without a driver",
                            "uri": "ipp://printer.local/ipp/print", "default": True, "status": "ready",
                            "problem": "", "jobs": [],
                            "supplies": [ink("Black ink", 70, "#000000"), ink("Cyan ink", 45, "#00FFFF"),
                                         ink("Magenta ink", 8, "#FF00FF"), ink("Yellow ink", 60, "#FFFF00")]}])


class PretendUsers(settings.Users):
    def refresh(self):
        def person(name, label, admin, me, groups):
            return {"name": name, "label": label, "admin": admin, "me": me, "groups": groups}
        about = self._about()
        self._people = [person("anna", "Anna", True, True, ["audio", "gpio", "sudo", "video"]),
                        person("sam", "Sam", False, False, ["audio", "video"])]
        self._groups = [{"name": n, "about": about.get(n, ""), "own": False,
                         "members": [p["name"] for p in self._people if n in p["groups"]]}
                        for n in ("sudo", "audio", "video", "gpio")]
        self._secret = ""
        self.changed.emit()

    def tryOpen(self):
        pass


class PretendSharing(settings.Sharing):
    def refresh(self):
        def share(name, place, write):
            return {"name": name, "place": place, "write": write, "missing": False}
        self._state = {"installed": True, "on": True, "password": True, "user": "pi", "address": "raspberrypi.local",
                       "shares": [share("Documents", "Documents", True), share("Holiday photos", "Pictures › Holiday photos", False)]}
        self.changed.emit()


class PretendFirewall(settings.Firewall):
    def refresh(self):
        self._state = {"known": True, "on": True, "failed": False, "other": "", "open": ["ssh", "vnc", "share"]}
        self.changed.emit()


class PretendVpn(settings.Vpn):
    def refresh(self):
        def one(name, kind, state, everything):
            return {"uuid": name, "path": "", "name": name, "kind": kind, "state": state, "all": everything, "dns": True,
                    "choice": kind == "OpenVPN", "networks": []}
        self._list = [one("Holiday", "WireGuard", "on", True), one("Work", "OpenVPN", "off", False)]
        self.changed.emit()


class PretendAccounts(settings.Accounts):
    def refresh(self):
        def one(name, service, kind, mail, calendar):
            return {"key": name + kind, "name": name, "service": service, "kind": kind, "attention": False, "hasMail": mail, "hasCalendar": calendar,
                    "mail": mail, "calendar": calendar, "password": kind != "google", "parts": []}
        self._there = True
        self._list = [one("robin@example.com", "iCloud", "icloud", True, True), one("robin@cloud.example.com", "Nextcloud", "nextcloud", False, True)]
        self.changed.emit()


class PretendPerformance(settings.Performance):
    def refresh(self):
        self._state = {"pi5": True, "usbUnlimited": True, "fan": False, "fanGpio": 14, "fanTemp": 80, "temp": 48,
                       "forgets": True, "forgetsNext": True, "forgetsFailed": False, "forgetsReady": True, "bootLocked": False}
        # The other pages show an ordinary Pi
        if page != "performance":
            self._state.update(forgets=False, forgetsNext=False)
        self.changed.emit()


settings.Performance, settings.System = PretendPerformance, PretendSystem
settings.Network, settings.Wifi, settings.Printers, settings.Users = PretendNetwork, PretendWifi, PretendPrinters, PretendUsers
settings.Sharing, settings.Firewall, settings.Vpn, settings.Accounts = PretendSharing, PretendFirewall, PretendVpn, PretendAccounts
if to_end:
    from PySide6.QtCore import QTimer
    from PySide6.QtQuick import QQuickItem

    def load_window(*args, load=settings.load_window):
        engine = load(*args)

        def down():
            for item in engine.rootObjects()[0].findChildren(QQuickItem):
                if item.metaObject().className().startswith("PowerPage"):
                    item.setProperty("contentY", item.property("contentHeight") - item.height())
        QTimer.singleShot(2500, engine, down)
        return engine
    settings.load_window = load_window
sys.exit(settings.main())
