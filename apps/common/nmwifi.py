"""What a Wi-Fi network asks for, and the settings NetworkManager needs to join it, over D-Bus: the password
is never on a command line, where every program can read it. For Settings (apps/settings/wifi.py) and for the
first start (session/lychee-wifi-join, as root, so this needs nothing but GLib)."""
from gi.repository import GLib

NAME = "org.freedesktop.NetworkManager"
ROOT = "/org/freedesktop/NetworkManager"
SETTINGS, CONNECTION, ACTIVE = NAME + ".Settings", NAME + ".Settings.Connection", NAME + ".Connection.Active"
DEVICE, WIRELESS, POINT = NAME + ".Device", NAME + ".Device.Wireless", NAME + ".AccessPoint"
PROPERTIES = "org.freedesktop.DBus.Properties"
UNMANAGED, ON, FAILED = 10, 100, 120    # states of a device
ACTIVATED, DEACTIVATED = 2, 4           # states of an active connection
PSK, ENTERPRISE, SAE, OWE = 0x100, 0x200 | 0x2000, 0x400, 0x800 | 0x1000      # ways to log in, of an access point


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


def security(point, password):
    """The part of the settings with the password; empty for an open network or without a password."""
    asks = kind(point)
    if password and asks == "psk":
        return {"key-mgmt": GLib.Variant("s", key_management(point)), "psk": GLib.Variant("s", password)}
    if password and asks == "wep":
        return {"key-mgmt": GLib.Variant("s", "none"), "wep-key0": GLib.Variant("s", password),
                "wep-key-type": GLib.Variant("u", 1)}
    return {}
