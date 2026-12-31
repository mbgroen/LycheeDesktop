"""The keys of the providers, in the user's keyring and nowhere else.

Speaks to the keyring (org.freedesktop.secrets, GNOME Keyring) over the session bus. When
there is none, or it stays locked, that is an error: a key is never put in a file instead.

The keyring asks for its password in a window on the screen of the Pi. Who uses the terminal, maybe
from far away, does not see that: Keys(window=False) says "locked" at once, and unlock() opens it.
"""
from gi.repository import Gio, GLib

BUS, ROOT = "org.freedesktop.secrets", "/org/freedesktop/secrets"
SERVICE = "org.freedesktop.Secret."
# Only GNOME Keyring has this (its real name); its own programs open a keyring with it too
GUILT = "org.gnome.keyring.InternalUnsupportedGuiltRiddenInterface"
WAIT = 10_000                  # milliseconds; for the password of the keyring: ASK
ASK = 120


class KeyringError(Exception):
    """str(error) is a code: no-keyring, locked."""


def _attributes(provider):
    return {"application": "lychee-assistant", "provider": provider}


class Keys:
    def __init__(self, window=True):
        self.window = window
        try:
            self.bus = Gio.bus_get_sync(Gio.BusType.SESSION)
            self.session = self._call(ROOT, "Service", "OpenSession",
                                      GLib.Variant("(sv)", ("plain", GLib.Variant("s", ""))))[1]
        except GLib.Error:
            raise KeyringError("no-keyring") from None

    def _call(self, path, interface, method, values=None):
        return self.bus.call_sync(BUS, path, SERVICE + interface, method, values, None,
                                  Gio.DBusCallFlags.NONE, WAIT, None).unpack()

    def _prompt(self, path):
        """The keyring asks something (its password): wait for the user."""
        if path == "/":
            return
        if not self.window:
            self._call(path, "Prompt", "Dismiss")
            raise KeyringError("locked")
        # A context of its own, so this works in any thread and next to any main loop
        context = GLib.MainContext()
        context.push_thread_default()
        loop, said = GLib.MainLoop.new(context, False), []

        def done(*values):
            said.append(values[5].unpack()[0])
            loop.quit()

        def late():
            loop.quit()
            return False

        watch = self.bus.signal_subscribe(BUS, SERVICE + "Prompt", "Completed", path, None,
                                          Gio.DBusSignalFlags.NONE, done)
        timer = GLib.timeout_source_new_seconds(ASK)
        timer.set_callback(late)
        timer.attach(context)
        try:
            self._call(path, "Prompt", "Prompt", GLib.Variant("(s)", ("",)))
            loop.run()
        finally:
            timer.destroy()
            self.bus.signal_unsubscribe(watch)
            context.pop_thread_default()
        if said != [False]:    # True: dismissed
            raise KeyringError("locked")

    def _unlock(self, paths):
        opened, prompt = self._call(ROOT, "Service", "Unlock", GLib.Variant("(ao)", (paths,)))
        if not opened or prompt != "/":
            self._prompt(prompt)

    def unlock(self, password):
        """Open the keyring of the user with its password (their login password). False: not the right one."""
        place = self._safe(self._place)
        try:
            self.bus.call_sync(BUS, ROOT, GUILT, "UnlockWithMasterPassword",
                               GLib.Variant("(o(oayays))", (place, (self.session, b"", password.encode(), "text/plain"))),
                               None, Gio.DBusCallFlags.NONE, WAIT, None)
        except GLib.Error as error:
            if "Denied" in (Gio.DBusError.get_remote_error(error) or ""):
                return False
            raise KeyringError("locked") from None
        return True

    def _place(self):
        place = self._call(ROOT, "Service", "ReadAlias", GLib.Variant("(s)", ("default",)))[0]
        if place == "/":
            raise KeyringError("no-keyring")
        return place

    def _find(self, provider):
        opened, locked = self._call(ROOT, "Service", "SearchItems",
                                    GLib.Variant("(a{ss})", (_attributes(provider),)))
        if not opened and locked:
            self._unlock(locked)
            opened = locked
        return opened

    def _safe(self, work, *values):
        try:
            return work(*values)
        except GLib.Error:
            raise KeyringError("no-keyring") from None

    def get(self, provider):
        """The key, or None when there is none."""
        return self._safe(self._get, provider)

    def _get(self, provider):
        found = self._find(provider)
        if not found:
            return None
        secret = self._call(found[0], "Item", "GetSecret",
                            GLib.Variant("(o)", (self.session,)))[0]
        return bytes(secret[2]).decode()

    def set(self, provider, key):
        self._safe(self._set, provider, key)

    def _set(self, provider, key):
        place = self._place()
        self._unlock([place])
        about = {SERVICE + "Item.Label": GLib.Variant("s", f"Lychee assistant: {provider}"),
                 SERVICE + "Item.Attributes": GLib.Variant("a{ss}", _attributes(provider))}
        secret = (self.session, b"", key.encode(), "text/plain")
        prompt = self._call(place, "Collection", "CreateItem",
                            GLib.Variant("(a{sv}(oayays)b)", (about, secret, True)))[1]
        self._prompt(prompt)

    def remove(self, provider):
        self._safe(self._remove, provider)

    def _remove(self, provider):
        for item in self._find(provider):
            self._prompt(self._call(item, "Item", "Delete")[0])
