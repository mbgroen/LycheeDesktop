"""The Sound and Bluetooth pages of Settings.

Sound goes through PipeWire's PulseAudio side (pactl), so what you choose here
is what the quick panel and the apps see too. Bluetooth talks to BlueZ over
D-Bus. Pairing questions (a code, a "yes") are asked by the shell's agent
(session/lychee-bluetooth-agent), in the quick panel.
"""
import array
import json
import os
import struct
import subprocess
import threading
import time
from pathlib import Path

from gi.repository import Gio, GLib
from PySide6.QtCore import QObject, QProcess, Property, QTimer, Signal, Slot

from lychee_app import _

CONFIG = Path.home() / ".config" / "lychee"
SOUNDS = Path("/usr/share/sounds/freedesktop/stereo")
METER = "lychee-level-meter"
# Not apps: our level meter, and pw-play, which plays the alert sound
HIDDEN = {METER, "pw-play"}


def pactl(*args):
    # C.UTF-8: plain number formats, and device names with accents stay whole
    try:
        return subprocess.run(["pactl", *args], capture_output=True, text=True, timeout=3,
                              env=dict(os.environ, LC_ALL="C.UTF-8")).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def pactl_list(what):
    try:
        return json.loads(pactl("--format=json", "list", what) or "[]")
    except ValueError:
        return []


def percent(channel):
    try:
        return int(channel["value_percent"].rstrip("%"))
    except (KeyError, ValueError):
        return 0


def device(d):
    """What the page shows of one sink or source."""
    volumes = {name: percent(c) for name, c in (d.get("volume") or {}).items()}
    level = max(volumes.values(), default=0)
    left, right = volumes.get("front-left"), volumes.get("front-right")
    balance = (right - left) / level if level and left is not None and right is not None else 0
    return {"name": d["name"], "label": d.get("description") or d["name"], "index": d.get("index"),
            "volume": min(level, 100) / 100, "muted": bool(d.get("mute")), "balance": balance,
            "stereo": d.get("channel_map") == "front-left,front-right"}


class Sound(QObject):
    changed = Signal()
    levelChanged = Signal()

    def __init__(self):
        super().__init__()
        self._state = {"outputs": [], "inputs": [], "apps": [], "output": {}, "input": {},
                       "alert": "off", "airplay": False}
        self._level = 0.0
        self._held = 0.0          # no refresh until then, so a slider does not jump back
        self._meter = None
        self._timer = QTimer(self, interval=1500)
        self._timer.timeout.connect(self.refresh)

    @Slot(bool)
    def watch(self, on):
        if on:
            self._held = 0
            self.refresh()
            self._timer.start()
        else:
            self._timer.stop()
            self._stop_meter()

    @Slot()
    def refresh(self):
        if time.monotonic() < self._held:
            return
        # AirPlay 2 speakers never play (docs/airplay.md), as in the quick panel
        outputs = [device(s) for s in pactl_list("sinks")
                   if s["name"] != "auto_null"
                   and str((s.get("properties") or {}).get("lychee.airplay", "")) != "2"]
        inputs = [device(s) for s in pactl_list("sources")
                  if not s["name"].endswith(".monitor")]
        apps = []
        for s in pactl_list("sink-inputs"):
            props = s.get("properties") or {}
            name = props.get("application.name") or props.get("node.name") or props.get("media.name")
            if name and name not in HIDDEN:
                level = max((percent(c) for c in (s.get("volume") or {}).values()), default=0)
                apps.append({"index": s["index"], "label": name, "detail": props.get("media.name", ""),
                             "volume": min(level, 100) / 100, "muted": bool(s.get("mute"))})
        output, input_ = pactl("get-default-sink"), pactl("get-default-source")
        state = {
            "outputs": sorted(outputs, key=lambda d: d["label"].lower()),
            "inputs": sorted(inputs, key=lambda d: d["label"].lower()),
            "apps": sorted(apps, key=lambda a: (a["label"].lower(), a["index"])),
            "output": next((d for d in outputs if d["name"] == output), {}),
            "input": next((d for d in inputs if d["name"] == input_), {}),
            "alert": self._read("alert-sound") or "off",
            "airplay": self._read("airplay") == "on",
        }
        if state != self._state:
            self._state = state
            self.changed.emit()
        self._run_meter(state["input"].get("name", ""))

    @staticmethod
    def _read(name):
        try:
            return (CONFIG / name).read_text().strip()
        except OSError:
            return ""

    def _write(self, name, value):
        CONFIG.mkdir(parents=True, exist_ok=True)
        (CONFIG / name).write_text(value + "\n")

    def _set(self, key, **values):
        """Show a change at once; the next refresh reads back what PipeWire did."""
        self._held = time.monotonic() + 1
        self._state = dict(self._state, **{key: dict(self._state[key], **values)})
        self.changed.emit()

    def _volumes(self, what, d, volume, balance):
        levels = [volume]
        if d.get("stereo"):
            levels = [volume * (1 - max(0, balance)), volume * (1 + min(0, balance))]
        pactl(f"set-{what}-volume", d["name"], *(f"{round(v * 100)}%" for v in levels))

    @Slot(str)
    def chooseOutput(self, name):
        pactl("set-default-sink", name)
        self._held = 0
        self.refresh()

    @Slot(str)
    def chooseInput(self, name):
        pactl("set-default-source", name)
        self._held = 0
        self.refresh()

    @Slot(float)
    def setOutputVolume(self, v):
        d = self._state["output"]
        if d:
            self._volumes("sink", d, v, d["balance"])
            if d["muted"] and v > 0:
                pactl("set-sink-mute", d["name"], "0")
            self._set("output", volume=v, muted=d["muted"] and v == 0)

    @Slot(float)
    def setBalance(self, balance):
        d = self._state["output"]
        if d and d["volume"]:
            if abs(balance) < 0.06:     # snaps to the middle
                balance = 0
            self._volumes("sink", d, d["volume"], balance)
            self._set("output", balance=balance)

    @Slot(float)
    def setInputVolume(self, v):
        d = self._state["input"]
        if d:
            self._volumes("source", d, v, d["balance"])
            self._set("input", volume=v)

    @Slot(str)
    def toggleMute(self, key):    # "output" or "input"
        d = self._state[key]
        if d:
            pactl("set-sink-mute" if key == "output" else "set-source-mute", d["name"], "toggle")
            self._set(key, muted=not d["muted"])

    @Slot(int, float)
    def setAppVolume(self, index, v):
        pactl("set-sink-input-volume", str(index), f"{round(v * 100)}%")
        pactl("set-sink-input-mute", str(index), "0")
        self._held = time.monotonic() + 1
        self._state = dict(self._state, apps=[dict(a, volume=v, muted=False) if a["index"] == index else a
                                              for a in self._state["apps"]])
        self.changed.emit()

    @Slot(str)
    def setAlert(self, name):
        self._write("alert-sound", name)    # the shell plays it with a notification
        self._held = 0
        self.refresh()
        self.playAlert()

    @Slot()
    def playAlert(self):
        path = SOUNDS / (self._state["alert"] + ".oga")
        if path.is_file():
            QProcess.startDetached("pw-play", [str(path)])

    @Slot(bool)
    def setAirplay(self, on):
        self._write("airplay", "on" if on else "off")    # the shell starts or stops it
        self._held = 0
        self.refresh()

    # ---- the input level ------------------------------------------------------
    def _run_meter(self, source):
        if self._meter and self._meter.property("source") == source:
            return
        self._stop_meter()
        if not source:
            return
        meter = QProcess(self)
        meter.setProperty("source", source)
        meter.readyReadStandardOutput.connect(lambda: self._read_level(meter))
        meter.start("parec", ["--device=" + source, "--format=s16le", "--rate=8000", "--channels=1",
                              "--latency-msec=100", "--client-name=" + METER])
        self._meter = meter

    def _stop_meter(self):
        if self._meter:
            self._meter.kill()
            self._meter.waitForFinished(500)
            self._meter = None
        self._set_level(0)

    def _read_level(self, meter):
        data = meter.readAllStandardOutput().data()
        samples = array.array("h", data[:len(data) // 2 * 2])
        if samples:
            self._set_level(max(map(abs, samples)) / 32768)

    def _set_level(self, level):
        if level != self._level:
            self._level = level
            self.levelChanged.emit()

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    level = Property(float, lambda self: self._level, notify=levelChanged)


DEVICE = "org.bluez.Device1"
ADAPTER = "org.bluez.Adapter1"


class BluetoothDevices(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)
    _finished = Signal(str, str)    # from a thread: device path, error text or ""

    def __init__(self):
        super().__init__()
        self._state = {"available": False, "on": False, "name": "", "paired": [], "nearby": []}
        self._busy = {}             # device path -> "pair", "connect" or "disconnect"
        self._bus = None
        self._adapter = ""
        self._watching = False
        self._finished.connect(self._on_finished)
        self._timer = QTimer(self, interval=1000)
        self._timer.timeout.connect(self.refresh)

    def _call(self, path, interface, method, args=None, timeout=5000):
        if self._bus is None:
            self._bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
        return self._bus.call_sync("org.bluez", path, interface, method, args, None,
                                   Gio.DBusCallFlags.NONE, timeout, None)

    def _set(self, path, interface, name, value):
        try:
            self._call(path, "org.freedesktop.DBus.Properties", "Set",
                       GLib.Variant("(ssv)", (interface, name, value)))
        except GLib.Error as e:
            self.failed.emit(_("That did not work: %s") % self._reason(e))
        self.refresh()

    @staticmethod
    def _reason(error):
        return error.message.split(": ", 1)[-1]

    @Slot(bool)
    def watch(self, on):
        """Look for devices only while the page is open."""
        self._watching = on
        if on:
            self.refresh()
            self._timer.start()
        else:
            self._timer.stop()
            if self._adapter and self._state["on"]:
                try:
                    self._call(self._adapter, ADAPTER, "StopDiscovery")
                except GLib.Error:
                    pass    # we were not looking

    @Slot()
    def refresh(self):
        try:
            objects = self._call("/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects").unpack()[0]
        except GLib.Error:
            objects = {}
        self._adapter = next((p for p, i in sorted(objects.items()) if ADAPTER in i), "")
        adapter = objects.get(self._adapter, {}).get(ADAPTER, {})
        paired, nearby = [], []
        for path, interfaces in objects.items():
            d = interfaces.get(DEVICE)
            if not d or d.get("Adapter") != self._adapter:
                continue
            entry = {"path": path, "name": d.get("Alias", ""), "icon": d.get("Icon", ""),
                     "connected": bool(d.get("Connected")), "trusted": bool(d.get("Trusted")),
                     "battery": interfaces.get("org.bluez.Battery1", {}).get("Percentage", -1),
                     "busy": self._busy.get(path, "")}
            if d.get("Paired"):
                paired.append(entry)
            elif d.get("Name"):
                nearby.append(entry)
        key = lambda e: (e["name"].lower(), e["path"])
        state = {"available": bool(self._adapter), "on": bool(adapter.get("Powered")),
                 "name": adapter.get("Alias", ""), "paired": sorted(paired, key=key),
                 "nearby": sorted(nearby, key=key)}
        if state != self._state:
            self._state = state
            self.changed.emit()
        if self._watching and state["on"] and not adapter.get("Discovering"):
            try:
                self._call(self._adapter, ADAPTER, "StartDiscovery")
            except GLib.Error:
                pass    # already looking, or the radio is just starting

    @Slot(bool)
    def setOn(self, on):
        if not self._adapter:
            return
        if on:     # lift a soft block first, as the shell's agent does
            try:
                with open("/dev/rfkill", "wb", buffering=0) as f:
                    f.write(struct.pack("=IBBBB", 0, 2, 3, 0, 0))
            except OSError:
                pass
            time.sleep(0.3)
        self._set(self._adapter, ADAPTER, "Powered", GLib.Variant("b", on))

    @Slot(str, str)
    def rename(self, path, name):
        self._set(path, DEVICE, "Alias", GLib.Variant("s", name.strip()))   # empty: its own name

    @Slot(str, bool)
    def setTrusted(self, path, on):
        self._set(path, DEVICE, "Trusted", GLib.Variant("b", on))

    @Slot(str)
    def forget(self, path):
        try:
            self._call(self._adapter, ADAPTER, "RemoveDevice", GLib.Variant("(o)", (path,)))
        except GLib.Error as e:
            self.failed.emit(_("That did not work: %s") % self._reason(e))
        self.refresh()

    # Pairing and connecting take a while: in a thread, so the window stays alive
    def _start(self, path, what, steps):
        if path in self._busy:
            return
        self._busy[path] = what
        self.refresh()

        def work():
            error = ""
            try:
                steps()
            except GLib.Error as e:
                error = self._reason(e)
            self._finished.emit(path, error)
        threading.Thread(target=work, daemon=True).start()

    def _on_finished(self, path, error):
        what = self._busy.pop(path, "")
        if error:
            self.failed.emit(_("That did not work: %s") % error)
        elif what == "pair":
            self.done.emit(_("Paired."))
        self.refresh()

    @Slot(str)
    def pair(self, path):
        def steps():
            self._call(path, DEVICE, "Pair", timeout=90000)
            # trusted, so it comes back by itself after a restart
            self._call(path, "org.freedesktop.DBus.Properties", "Set",
                       GLib.Variant("(ssv)", (DEVICE, "Trusted", GLib.Variant("b", True))))
            try:
                self._call(path, DEVICE, "Connect", timeout=30000)
            except GLib.Error:
                pass    # paired is enough; some devices connect by themselves
        self._start(path, "pair", steps)

    @Slot(str)
    def connectDevice(self, path):
        self._start(path, "connect", lambda: self._call(path, DEVICE, "Connect", timeout=30000))

    @Slot(str)
    def disconnectDevice(self, path):
        self._start(path, "disconnect", lambda: self._call(path, DEVICE, "Disconnect", timeout=15000))

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
