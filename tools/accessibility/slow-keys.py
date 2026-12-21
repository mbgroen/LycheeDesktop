"""Slow keys: makes a pretend keyboard, runs lychee-keys on that one only, and
reads what comes out. Runs as root, from tools/accessibility-test.sh slow."""
import fcntl
import importlib.machinery
import importlib.util
import os
import select
import signal
import struct
import subprocess
import sys
import time
from pathlib import Path

loader = importlib.machinery.SourceFileLoader("keys", sys.argv[1])
keys = importlib.util.module_from_spec(importlib.util.spec_from_loader("keys", loader))
loader.exec_module(keys)
NAME = "Lychee test keyboard"

fake = os.open("/dev/uinput", os.O_RDWR | os.O_NONBLOCK)
fcntl.ioctl(fake, keys.UI_SET["ev"], keys.EV_KEY)
for code in range(1, 128):
    fcntl.ioctl(fake, keys.UI_SET[keys.EV_KEY], code)
fcntl.ioctl(fake, keys.UI_DEV_SETUP, struct.pack("HHHH", 3, 1, 1, 1) + NAME.encode().ljust(80, b"\0") + struct.pack("I", 0))
fcntl.ioctl(fake, keys.UI_DEV_CREATE)


def device(name, seconds=6):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        for p in Path("/sys/class/input").glob("event*/device/name"):
            if p.read_text().strip() == name:
                return os.open("/dev/input/" + p.parent.parent.name, os.O_RDONLY | os.O_NONBLOCK)
        time.sleep(0.1)
    return None


def key(code, value):
    os.write(fake, b"".join(keys.EVENT.pack(0, 0, *e) for e in ((keys.EV_KEY, code, value), (0, 0, 0))))


def read(fd):
    out = []
    while select.select([fd], [], [], 0.05)[0]:
        out += [(c, v) for *_t, k, c, v in keys.EVENT.iter_unpack(os.read(fd, keys.EVENT.size * 64)) if k == keys.EV_KEY]
    return out


def check(what, good):
    print(("ok   " if good else "FAIL ") + what)


A, B = 84, 85     # codes no layout uses, so nothing is typed in the desktop that is open
time.sleep(1)
raw = device(NAME)
env = dict(os.environ, LYCHEE_KEYS_ONLY=NAME, LYCHEE_KEYS_DELAY="400")
service = subprocess.Popen([sys.executable, "-B", sys.argv[1], "run"], env=env)
try:
    out = device(keys.OURS + ": " + NAME)
    check("a virtual keyboard appears", out is not None)
    time.sleep(1.5)
    key(A, 1); time.sleep(0.15); key(A, 0); time.sleep(0.5)
    check("a short press does nothing", read(out) == [])
    key(A, 1); time.sleep(0.6); held = read(out); key(A, 0); time.sleep(0.1)
    check("a long press counts, once", held == [(A, 1)] and read(out) == [(A, 0)])
    key(A, 1); time.sleep(0.6); key(B, 1); time.sleep(0.6); key(B, 0); key(A, 0); time.sleep(0.1)
    check("two keys held together", read(out) == [(A, 1), (B, 1), (B, 0), (A, 0)])
    check("the desktop no longer sees the real keyboard", read(raw) == [])
    service.send_signal(signal.SIGKILL); service.wait(); time.sleep(0.3)
    key(A, 1); key(A, 0); time.sleep(0.1)
    check("when it crashes, the keyboard works as before", read(raw) == [(A, 1), (A, 0)])
finally:
    service.kill()
    os.close(fake)
