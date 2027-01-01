"""Text to and from a VNC viewer, with the real wayvnc on this computer only and a pretend viewer; run by tools/copy-paste-test.sh.

Two kinds of viewer: one that knows the newer way (Extended Clipboard, with every letter; TigerVNC and the newer ones
of RealVNC) and one that only knows the old way (RFC 6143: Latin letters only)."""
import os
import socket
import struct
import subprocess
import sys
import time
import zlib
from shutil import which

TEXT, CAPS, REQUEST, PEEK, NOTIFY, PROVIDE = 1, 1 << 24, 1 << 25, 1 << 26, 1 << 27, 1 << 28
failed = 0


def check(what, got, wanted):
    global failed
    ok = got == wanted
    failed += not ok
    print(("ok   " if ok else "FAIL ") + "vnc: " + what + ("" if ok else f": {got!r}, not {wanted!r}"), flush=True)


class Viewer:
    def __init__(self, port, extended):
        self.extended, self.text, self.caps = extended, None, 0
        self.sock = socket.create_connection(("127.0.0.1", port), 5)
        self.sock.settimeout(5)
        self.sock.sendall(self.read(12))
        kinds = self.read(self.read(1)[0])
        assert 1 in kinds, kinds
        self.sock.sendall(b"\x01")
        assert self.read(4) == bytes(4)
        self.sock.sendall(b"\x01")
        head = self.read(24)
        self.read(struct.unpack(">I", head[20:])[0])
        ways = [0, *([0xC0A1E5CE - (1 << 32)] if extended else [])]
        self.sock.sendall(struct.pack(f">BxH{len(ways)}i", 2, len(ways), *ways))
        self.listen(1)

    def read(self, n):
        data = b""
        while len(data) < n:
            more = self.sock.recv(n - len(data))
            if not more:
                raise EOFError
            data += more
        return data

    def cut(self, flags, body=b""):
        self.sock.sendall(struct.pack(">BxxxiI", 6, -(4 + len(body)), flags) + body)

    def listen(self, seconds, wanted=None):
        end = time.time() + seconds
        while time.time() < end and (wanted is None or self.text != wanted):
            self.sock.settimeout(0.2)
            try:
                kind = self.sock.recv(1)
            except TimeoutError:
                continue
            self.sock.settimeout(5)
            if kind != b"\x03":
                raise RuntimeError(f"message {kind}")          # no pictures were asked for
            length = struct.unpack(">xxxi", self.read(7))[0]
            body = self.read(abs(length))
            if length >= 0:
                self.text = body.decode("latin-1")
                continue
            flags = struct.unpack(">I", body[:4])[0]
            if flags & CAPS:
                self.caps = flags
                self.cut(CAPS | REQUEST | NOTIFY | PROVIDE | PEEK | TEXT, struct.pack(">I", 1 << 20))
            elif flags & NOTIFY and flags & TEXT:
                self.cut(REQUEST | TEXT)
            elif flags & REQUEST:
                data = self.mine.encode() + b"\0"
                self.cut(PROVIDE | TEXT, zlib.compress(struct.pack(">I", len(data)) + data))
            elif flags & PROVIDE:
                data = zlib.decompressobj().decompress(body[4:])
                self.text = data[4:4 + struct.unpack(">I", data[:4])[0]].rstrip(b"\0").decode().replace("\r\n", "\n")
        return self.text

    def give(self, text):
        if self.extended:
            self.mine = text
            self.cut(NOTIFY | TEXT)
        else:
            data = text.encode("latin-1", "replace")
            self.sock.sendall(struct.pack(">BxxxI", 6, len(data)) + data)
        self.listen(1)


def copied():
    return subprocess.run(["timeout", "3", "wl-paste", "--no-newline"], capture_output=True).stdout.decode(errors="replace")


def main():
    if not which("wayvnc"):
        print("     vnc: wayvnc is not installed here")
        return
    empty, port = os.path.expanduser("~/wayvnc.conf"), 5977 if os.path.exists("/.dockerenv") else 5978
    open(empty, "w").close()
    log = open(os.path.expanduser("~/wayvnc.log"), "w")
    server = subprocess.Popen(["wayvnc", "-C", empty, "-S", os.environ["XDG_RUNTIME_DIR"] + "/ctl", "127.0.0.1", str(port)], stdout=log, stderr=log)
    time.sleep(1.5)
    try:
        for name, extended, sample in (("a newer viewer", True, "Crème brûlée – ☕ żółć"), ("an older viewer", False, "Plain text")):
            viewer = Viewer(port, extended)
            if extended:
                check("the server knows the newer way", bool(viewer.caps & TEXT), True)
            viewer.give("To the Pi: " + sample)
            check(f"from {name} to the Pi", copied(), "To the Pi: " + sample)
            subprocess.run(["wl-copy", "--type", "text/plain"], input=("From the Pi: " + sample).encode(), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            check(f"from the Pi to {name}", viewer.listen(3, "From the Pi: " + sample), "From the Pi: " + sample)
            viewer.give("Before leaving " + sample)
            viewer.sock.close()
            time.sleep(1)
            check(f"what {name} copied stays after disconnecting", copied(), "Before leaving " + sample)
    finally:
        server.terminate()
        log.close()
        print("     " + subprocess.run(["wayvnc", "--version"], capture_output=True, text=True).stdout.replace("\n", " "))


try:
    main()
except Exception as e:
    print("FAIL vnc: stopped halfway:", repr(e))
    failed += 1
sys.stdout.flush()
os._exit(bool(failed))
