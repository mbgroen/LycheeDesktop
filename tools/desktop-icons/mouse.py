"""A pretend mouse for the off-screen tests. Speaks the little Wayland it needs itself
(zwlr_virtual_pointer_v1), so nothing has to be installed. $SIZE is the screen (1600x900)."""
import os
import socket
import struct
import time

WIDTH, HEIGHT = (int(n) for n in os.environ.get("SIZE", "1600x900").split("x"))
LEFT_BUTTON, RIGHT_BUTTON = 272, 273


class Mouse:
    def __init__(self):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
        self.buffer = b""
        self.at = (0, 0)
        self.send(1, 1, struct.pack("I", 2))          # wl_display.get_registry
        self.send(1, 0, struct.pack("I", 3))          # wl_display.sync
        found = None
        while True:
            obj, op, body = self.event()
            if obj == 3:
                break
            if obj == 2 and op == 0:
                name, length = struct.unpack_from("II", body)
                if body[8:8 + length - 1] == b"zwlr_virtual_pointer_manager_v1":
                    found = name
        interface = b"zwlr_virtual_pointer_manager_v1\0"
        interface_padded = interface + b"\0" * (-len(interface) % 4)
        self.send(2, 0, struct.pack("II", found, len(interface)) + interface_padded + struct.pack("II", 1, 4))
        self.send(4, 0, struct.pack("II", 0, 5))      # create_virtual_pointer
        time.sleep(1)

    def send(self, obj, op, body=b""):
        self.sock.sendall(struct.pack("IHH", obj, op, 8 + len(body)) + body)

    def event(self):
        while len(self.buffer) < 8 or len(self.buffer) < struct.unpack_from("IHH", self.buffer)[2]:
            self.buffer += self.sock.recv(4096)
        obj, op, size = struct.unpack_from("IHH", self.buffer)
        body, self.buffer = self.buffer[8:size], self.buffer[size:]
        return obj, op, body

    def now(self):
        return int(time.monotonic() * 1000) & 0xffffffff

    def move(self, x, y):
        self.at = (x, y)
        self.send(5, 1, struct.pack("IIIII", self.now(), int(x), int(y), WIDTH, HEIGHT))
        self.send(5, 4)                               # frame
        time.sleep(0.05)

    def button(self, button, pressed):
        self.send(5, 2, struct.pack("III", self.now(), button, int(pressed)))
        self.send(5, 4)
        time.sleep(0.15)

    def click(self, x, y, button=LEFT_BUTTON):
        self.move(x, y)
        self.button(button, True)
        self.button(button, False)

    def drag(self, start, end):
        self.move(*start)
        time.sleep(0.3)
        self.button(LEFT_BUTTON, True)
        time.sleep(0.3)                               # for the picture that goes along
        x0, y0 = start
        for i in range(1, 21):
            self.move(x0 + (end[0] - x0) * i / 20, y0 + (end[1] - y0) * i / 20)
        time.sleep(0.3)
        self.button(LEFT_BUTTON, False)
        time.sleep(1.5)
