"""Sticky keys: lets lychee-labwc write the keyboard option and types on that
keyboard with libxkbcommon, the library labwc uses. Used by tools/accessibility-test.sh."""
import ctypes as C
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

home = Path(tempfile.mkdtemp())
(home / ".config/lychee").mkdir(parents=True)
code = Path(sys.argv[1]).resolve()
SHIFT, CTRL, A, B, CAPS = 50, 37, 38, 56, 66     # xkb key codes


def environment(sticky, options=""):
    (home / ".config/lychee/accessibility.json").write_text(json.dumps({"stickyKeys": sticky}))
    env = dict(os.environ, HOME=str(home), LYCHEE_DIR=str(code.parent.parent), XKB_DEFAULT_OPTIONS=options)
    subprocess.run([sys.executable, "-B", str(code)], env=env, check=True)
    lines = (home / ".config/lychee/labwc/environment").read_text().splitlines()
    return dict(l.split("=", 1) for l in lines if l.startswith("XKB"))


class Names(C.Structure):
    _fields_ = [(n, C.c_char_p) for n in ("rules", "model", "layout", "variant", "options")]


x = C.CDLL("libxkbcommon.so.0")
for f in ("xkb_context_new", "xkb_keymap_new_from_names", "xkb_state_new"):
    getattr(x, f).restype = C.c_void_p
x.xkb_keymap_new_from_names.argtypes = [C.c_void_p, C.POINTER(Names), C.c_int]
x.xkb_state_new.argtypes = [C.c_void_p]
x.xkb_state_update_key.argtypes = [C.c_void_p, C.c_uint32, C.c_int]
x.xkb_state_key_get_utf8.argtypes = [C.c_void_p, C.c_uint32, C.c_char_p, C.c_size_t]


def keyboard(env, layout):
    for k in ("XKB_CONFIG_EXTRA_PATH", "XKB_DEFAULT_OPTIONS"):
        os.environ.pop(k, None)
    os.environ.update(env)
    names = Names(None, b"pc105", layout, None, env["XKB_DEFAULT_OPTIONS"].encode())
    keymap = x.xkb_keymap_new_from_names(x.xkb_context_new(0), C.byref(names), 0)
    assert keymap, "the keyboard could not be made"
    state = x.xkb_state_new(keymap)

    def tap(*keys):
        out = ""
        for k in keys:
            buf = C.create_string_buffer(8)
            x.xkb_state_key_get_utf8(state, k, buf, 8)
            out += buf.value.decode() if k in (A, B) else ""
            x.xkb_state_update_key(state, k, 1)
            x.xkb_state_update_key(state, k, 0)
        return out
    return tap


def check(what, got, want):
    print(("ok   " if got == want else "FAIL ") + what + ("" if got == want else f": {got!r}, not {want!r}"))


for layout in (b"us", b"de", b"us,gr"):
    on = keyboard(environment(True, "compose:ralt"), layout)
    name = "sticky keys, " + layout.decode()
    check(name + ": Shift, a, b", on(SHIFT, A, B), "Ab")
    check(name + ": Shift twice, a, b, Shift, a", on(SHIFT, SHIFT, A, B, SHIFT, A), "ABa")
    check(name + ": Ctrl, a", on(CTRL, A, B), "\x01b")
check("the option of the system stays", environment(True, "compose:ralt")["XKB_DEFAULT_OPTIONS"], "compose:ralt,lychee:sticky")
off = environment(False, "compose:ralt,lychee:sticky")
check("off again", off["XKB_DEFAULT_OPTIONS"], "compose:ralt")
check("off: Shift, a", keyboard(off, b"us")(SHIFT, A), "a")
