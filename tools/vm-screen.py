#!/usr/bin/env python3
"""Looks at and uses the screen of a virtual machine through the VNC of QEMU (without a password).

  tools/vm-screen.py HOST:PORT step...

Steps, in order: click:x,y  double:x,y  right:x,y  move:x,y  drag:x,y,x,y  text:abc  key:Return
key:Ctrl+c  wait:3  shot:file.png. The places are pixels of the last picture; the size of the
screen can change in between, and a click right after a window opens can be lost: look first.
"""
import socket, struct, sys, zlib, time
if len(sys.argv) < 3:
    sys.exit(__doc__)
HOST, _, PORT = sys.argv[1].partition(":")
s = socket.create_connection((HOST, int(PORT or 5900)), 10); s.settimeout(40)
def get(n):
    b = b""
    while len(b) < n:
        c = s.recv(min(65536, n - len(b)))
        if not c: raise SystemExit("closed")
        b += c
    return b
get(12); s.sendall(b"RFB 003.008\n"); get(get(1)[0]); s.sendall(b"\1"); get(4); s.sendall(b"\1")
W, H = struct.unpack(">HH", get(4)); get(16); get(struct.unpack(">I", get(4))[0])
s.sendall(struct.pack(">BxxxBBBBHHHBBBxxx", 0, 32, 24, 0, 1, 255, 255, 255, 16, 8, 0))
s.sendall(struct.pack(">BxHii", 2, 2, 0, -223))
def shot(name, quiet=False):
    global W, H
    img = bytearray(W * H * 4); s.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, W, H)); left = W * H
    while left > 0:
        t = get(1)[0]
        if t == 2: continue
        if t == 3: get(3); get(struct.unpack(">I", get(4))[0]); continue
        get(1)
        for _ in range(struct.unpack(">H", get(2))[0]):
            x, y, w, h, e = struct.unpack(">HHHHi", get(12))
            if e == -223:
                W, H = w, h; img = bytearray(W * H * 4); left = W * H
                s.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, W, H)); continue
            d = get(w * h * 4)
            if x + w > W or y + h > H: continue
            for r in range(h): img[((y + r) * W + x) * 4:((y + r) * W + x + w) * 4] = d[r * w * 4:(r + 1) * w * 4]
            left -= w * h
    if quiet: return
    out = bytearray(W * H * 3); out[0::3], out[1::3], out[2::3] = img[2::4], img[1::4], img[0::4]
    c = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    raw = b"".join(b"\0" + bytes(out[y * W * 3:(y + 1) * W * 3]) for y in range(H))
    open(name, "wb").write(b"\x89PNG\r\n\x1a\n" + c(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + c(b"IDAT", zlib.compress(raw, 6)) + c(b"IEND", b""))
    print(name.split("/")[-1], W, H, flush=True)
KEYS = {"Return": 0xff0d, "Tab": 0xff09, "Escape": 0xff1b, "BackSpace": 0xff08, "Down": 0xff54, "Up": 0xff52, "Left": 0xff51, "Right": 0xff53, "space": 32, "Super": 0xffeb, "Alt": 0xffe9, "Ctrl": 0xffe3, "Shift": 0xffe1, "F4": 0xffc1}
def key(k, down): s.sendall(struct.pack(">BBxxI", 4, down, KEYS.get(k) or ord(k)))
def mouse(b, x, y): s.sendall(struct.pack(">BBHH", 5, b, x, y)); time.sleep(.08)
for step in sys.argv[2:]:
    do, _, v = step.partition(":")
    if do in ("click", "double", "move", "right"):
        x, y = (int(n) for n in v.split(",")); mouse(0, x - 3, y); mouse(0, x, y)
        for _ in range({"double": 2, "move": 0}.get(do, 1)): mouse(4 if do == "right" else 1, x, y); mouse(0, x, y)
    elif do == "drag":
        a, b, c2, d = (int(n) for n in v.split(",")); mouse(0, a, b); mouse(1, a, b)
        for i in range(1, 11): mouse(1, a + (c2 - a) * i // 10, b + (d - b) * i // 10)
        mouse(0, c2, d)
    elif do == "text":
        for ch in v:
            up = ch.isupper() or ch in '~!@#$%^&*()_+{}|:"<>?'
            if up: key("Shift", 1)
            key(ch, 1); key(ch, 0)
            if up: key("Shift", 0)
            time.sleep(.04)
    elif do == "key":
        ks = v.split("+")
        for k in ks: key(k, 1)
        for k in reversed(ks): key(k, 0)
    elif do == "wait":      # keeps looking, or QEMU sends old pictures
        end = time.time() + float(v)
        while time.time() < end: shot("/dev/null", True); time.sleep(.3)
    elif do == "shot": shot(v)
    time.sleep(.15)
