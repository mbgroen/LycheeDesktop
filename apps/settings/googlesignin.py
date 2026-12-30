"""Signs in to Google for Settings → Online accounts, in a window of GNOME Online Accounts itself.

    python3 googlesignin.py                 a new account; prints its path on D-Bus
    python3 googlesignin.py <account's id>  again, for an account that is there

That window opens the browser, where the person types the password: neither Lychee nor this program sees it.
Google only lets programs in that are registered with it, and GNOME Online Accounts is. Its library has no
bindings for Python, so it is called through ctypes; a program of its own, since Settings is made with Qt.
It ends with 0 (signed in), 1 (did not work, prints why), 2 (cannot be opened) or 3 (the window was closed).
"""
import ctypes
import locale
import sys
from ctypes import POINTER, c_char_p, c_int, c_uint32, c_void_p

DISMISSED = 2       # GOA_ERROR_DIALOG_DISMISSED


class GError(ctypes.Structure):
    _fields_ = [("domain", c_uint32), ("code", c_int), ("message", c_char_p)]


def library(name, functions):
    lib = ctypes.CDLL(name)
    for function, (result, *arguments) in functions.items():
        f = getattr(lib, function)
        f.restype, f.argtypes = result, arguments
    return lib


def main(account):
    READY = ctypes.CFUNCTYPE(None, c_void_p, c_void_p, c_void_p)
    P, ERROR = c_void_p, POINTER(POINTER(GError))
    try:
        glib = library("libglib-2.0.so.0", {"g_main_loop_new": (P, P, c_int), "g_main_loop_run": (None, P), "g_main_loop_quit": (None, P),
                                            "g_set_prgname": (None, c_char_p)})
        gio = library("libgio-2.0.so.0", {"g_dbus_object_get_object_path": (c_char_p, P)})
        gtk = library("libgtk-4.so.1", {"gtk_init_check": (c_int,)})
        adw = library("libadwaita-1.so.0", {"adw_init": (None,)})
        goa = library("libgoa-1.0.so.0", {"goa_client_new_sync": (P, P, ERROR), "goa_client_lookup_by_id": (P, P, c_char_p)})
        backend = library("libgoa-backend-1.0.so.2", {
            "goa_provider_get_for_provider_type": (P, c_char_p),
            "goa_provider_add_account": (None, P, P, P, P, READY, P), "goa_provider_add_account_finish": (P, P, P, ERROR),
            "goa_provider_refresh_account": (None, P, P, P, P, P, READY, P), "goa_provider_refresh_account_finish": (c_int, P, P, ERROR)})
    except (OSError, AttributeError) as e:
        print(e, file=sys.stderr)
        return 2
    locale.setlocale(locale.LC_ALL, "")
    glib.g_set_prgname(b"lychee-settings")
    if not gtk.gtk_init_check():
        return 2
    adw.adw_init()
    error = POINTER(GError)()
    client = goa.goa_client_new_sync(None, ctypes.byref(error))
    provider = backend.goa_provider_get_for_provider_type(b"google")
    there = goa.goa_client_lookup_by_id(client, account.encode()) if client and account else None
    if not client or not provider or (account and not there):
        return 2
    loop = glib.g_main_loop_new(None, 0)
    ended = {"code": 1}

    def ready(_provider, result, _data):
        problem = POINTER(GError)()
        if account:
            good = backend.goa_provider_refresh_account_finish(provider, result, ctypes.byref(problem))
        else:
            good = backend.goa_provider_add_account_finish(provider, result, ctypes.byref(problem))
        if good:
            ended["code"] = 0
            if not account:
                print(gio.g_dbus_object_get_object_path(good).decode(), flush=True)
        elif problem and problem.contents.code == DISMISSED:
            ended["code"] = 3
        elif problem:
            print((problem.contents.message or b"").decode(errors="replace")[:300], flush=True)
        glib.g_main_loop_quit(loop)

    callback = READY(ready)
    if account:
        backend.goa_provider_refresh_account(provider, client, there, None, None, callback, None)
    else:
        backend.goa_provider_add_account(provider, client, None, None, callback, None)
    glib.g_main_loop_run(loop)
    return ended["code"]


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else ""))
