"""Settings of raspi-config that stand on several pages: saving power on Wi-Fi, an address
of its own and the proxy server (Wi-Fi and network), keeping the logs and the light
(Startup and speed). Reading needs no root; changes go through the root helper
lychee-system, which uses raspi-config and checks every value.
"""

import re
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot

from disks import run
from lychee_app import _, run_helper

PROXY = Path("/etc/profile.d/proxy.sh")          # where raspi-config keeps it
USUAL_EXCEPTIONS = "localhost,127.0.0.1,.local"
ADDRESS = re.compile(r"(https?://)?([A-Za-z0-9.-]+)(:\d{1,5})?/?")


def raspi_get(name):
    return run("raspi-config", "nonint", "get_" + name).strip()


def read_proxy(text):
    """(address, exceptions) from proxy.sh."""
    found = dict(re.findall(r'^export (http|https|no)_proxy="([^"]*)"', text, re.M))
    return found.get("http") or found.get("https") or "", found.get("no", "")


def clean_proxy(address):
    """proxy.school.nl:8080 → http://proxy.school.nl:8080; "" when it is no address."""
    m = ADDRESS.fullmatch(address.strip())
    if not m or (m.group(3) and not 0 < int(m.group(3)[1:]) < 65536):
        return ""
    return (m.group(1) or "http://") + m.group(2) + (m.group(3) or "")


def keeps_logs(config, folder=Path("/var/log/journal")):
    """config: every settings file of the journal after each other; the last one counts."""
    found = re.findall(r"^\s*Storage\s*=\s*(\w+)", config, re.M)
    how = found[-1].lower() if found else "auto"
    return how == "persistent" or (how == "auto" and folder.is_dir())


class Tweaks(QObject):
    changed = Signal()
    failed = Signal(str)
    done = Signal(str)

    def __init__(self):
        super().__init__()
        self._state = {}
        self._busy = ""

    @Slot()
    def refresh(self):
        """A page asks for this when it opens."""
        try:
            proxy, exceptions = read_proxy(PROXY.read_text())
        except OSError:
            proxy, exceptions = "", ""
        led = raspi_get("leds")
        self._state = {
            "wifiSaving": raspi_get("wifi_power_save") != "0",
            "linkLocal": raspi_get("link_local_fallback") == "1",
            "proxy": proxy,
            "exceptions": exceptions,
            "logs": keeps_logs(run("systemd-analyze", "cat-config", "systemd/journald.conf")),
            "led": {"0": "activity", "1": "on"}.get(led, ""),      # "": it cannot be changed here
        }
        self.changed.emit()

    def _helper(self, key, args, message=""):
        if self._busy:
            return
        self._busy = key
        self.changed.emit()

        def done(ok, err):
            self._busy = ""
            self.refresh()
            if not ok:
                self.failed.emit(_("That did not work: %s") % err)
            elif message:
                self.done.emit(message)
        run_helper(self, ["lychee-system", *args], done)

    @Slot(bool)
    def setWifiSaving(self, on):
        self._helper("wifi", ["wifi-saving", "on" if on else "off"])

    @Slot(bool)
    def setLinkLocal(self, on):
        self._helper("link", ["link-local", "on" if on else "off"], _("This works after a restart."))

    @Slot(bool)
    def setLogs(self, on):
        self._helper("logs", ["logs", "keep" if on else "forget"])

    @Slot(str)
    def setLed(self, how):
        if how in ("activity", "on") and how != self._state.get("led"):
            self._helper("led", ["led", how])

    @Slot(str, str)
    def setProxy(self, address, exceptions):
        """An empty address: no proxy server."""
        text = _("Log out and in again, so every app uses it.")
        if not address.strip():
            self._helper("proxy", ["proxy", "off"], text)
            return
        clean = clean_proxy(address)
        if not clean:
            self.failed.emit(_("Check the address of the proxy server, like proxy.example.com:8080. A name and password in it are not possible."))
            return
        names = ",".join(n for n in re.split(r"[,;\s]+", exceptions) if n)
        self._helper("proxy", ["proxy", clean, names], text)

    state = Property("QVariantMap", lambda self: self._state, notify=changed)
    usualExceptions = Property(str, lambda self: USUAL_EXCEPTIONS, constant=True)
    busy = Property(str, lambda self: self._busy, notify=changed)
