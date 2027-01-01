"""A pretend keyboard that stays plugged in, next to the pretend mouse of tools/desktop-icons/mouse.py.

wtype plugs a new keyboard in for every key and takes it out again; then a program may have lost
its seat before it has copied anything. This one speaks zwp_virtual_keyboard_v1 itself."""
import array
import os
import socket
import struct
import tempfile
import time

from mouse import Mouse, LEFT_BUTTON, RIGHT_BUTTON   # noqa: F401  (for the tests)

KEYMAP = b"""xkb_keymap { xkb_keycodes { include "evdev+aliases(qwerty)" }; xkb_types { include "complete" };
xkb_compat { include "complete" }; xkb_symbols { include "pc+us+inet(evdev)" }; };\0"""
CODES = {"esc": 1, "tab": 15, "enter": 28, "ctrl": 29, "shift": 42, "alt": 56, "f2": 60, "f10": 68, "home": 102, "up": 103, "left": 105,
         "right": 106, "end": 107, "down": 108, "insert": 110, "delete": 111, "backspace": 14, "menu": 127, "space": 57, "-": 12, "super": 125}
for row, first in (("1234567890", 2), ("qwertyuiop", 16), ("asdfghjkl", 30), ("zxcvbnm", 44)):
    CODES.update({c: first + i for i, c in enumerate(row)})
HELD = {"shift": 1, "ctrl": 4, "alt": 8, "super": 64}


class Hands(Mouse):
    """Mouse and keyboard in one: key("ctrl+c"), write("text"), click(x, y)"""
    def __init__(self):
        super().__init__()
        here = self.sock
        self.sock, self.buffer = socket.socket(socket.AF_UNIX), b""
        self.sock.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
        self.send(1, 1, struct.pack("I", 2))
        self.send(1, 0, struct.pack("I", 3))
        found = {}
        while True:
            obj, op, body = self.event()
            if obj == 3:
                break
            if obj == 2 and op == 0:
                name, length = struct.unpack_from("II", body)
                found[body[8:8 + length - 1]] = name
        for new, interface in ((4, b"wl_seat"), (5, b"zwp_virtual_keyboard_manager_v1")):
            text = interface + b"\0"
            self.send(2, 0, struct.pack("II", found[interface], len(text)) + text + b"\0" * (-len(text) % 4) + struct.pack("II", 1, new))
        self.send(5, 0, struct.pack("II", 4, 6))      # create_virtual_keyboard
        with tempfile.TemporaryFile() as f:
            f.write(KEYMAP)
            f.flush()
            self.sock.sendmsg([struct.pack("IHHII", 6, 0, 16, 1, len(KEYMAP))],
                              [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [f.fileno()]))])
        self.keyboard, self.sock = self.sock, here
        time.sleep(0.5)

    def press(self, op, *numbers):
        self.keyboard.sendall(struct.pack("IHH", 6, op, 8 + 4 * len(numbers)) + struct.pack(f"{len(numbers)}I", *numbers))

    def key(self, keys, wait=0.25):
        *held, last = keys.split("+")
        mask = sum(HELD[h] for h in held)
        for h in held:
            self.press(1, self.now(), CODES[h], 1)
        self.press(2, mask, 0, 0, 0)
        self.press(1, self.now(), CODES[last], 1)
        time.sleep(0.02)
        self.press(1, self.now(), CODES[last], 0)
        for h in reversed(held):
            self.press(1, self.now(), CODES[h], 0)
        self.press(2, 0, 0, 0, 0)
        time.sleep(wait)

    def write(self, text):
        for c in text:
            self.key("space" if c == " " else "shift+" + c.lower() if c.isupper() else c, 0.03)
        time.sleep(0.2)
