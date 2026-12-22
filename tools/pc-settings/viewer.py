"""A very small VNC viewer, for tools/pc-settings-test.sh. It logs in with a name and the password in
VNC_PASSWORD, and as VNC apps do has a second connection that is still
logging in at the same time.
   viewer.py picture NAME    exit 0 when it gets a picture with something on it
   viewer.py stay NAME       stays until it is sent away
   viewer.py through NAME S  exit 0 when it still gets pictures after S seconds, whatever changes
   viewer.py refused NAME    exit 0 when it may not come in"""
import os
import socket
import struct
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rsa_aes import Encrypted                       # noqa: E402

what, name = sys.argv[1], sys.argv[2].encode()
password = os.environ["VNC_PASSWORD"].encode()
address = ("127.0.0.1", int(os.environ.get("VNC_PORT", "5900")))


def get(count):
    data = b""
    while len(data) < count:
        more = s.recv(count - len(data))
        if not more:
            sys.exit("sent away")
        data += more
    return data


try:
    half = socket.create_connection(address, 10)
    half.recv(12)
    half.sendall(b"RFB 003.008\n")
    s = socket.create_connection(address, 10)
    get(12)
    s.sendall(b"RFB 003.008\n")
    offered = get(get(1)[0])
    if 19 in offered:                               # see settings() in session/lychee-vnc
        sys.exit("offers the login with a certificate, on which Debian's wayvnc crashes later")
    if 129 not in offered:
        sys.exit("no encrypted login with a name")
    s.sendall(bytes([129]))
    s = Encrypted(s)
    s.login(name, password)
    refused = struct.unpack(">I", get(4))[0] != 0
    if refused or what == "refused":
        print("refused" if refused else "came in")
        sys.exit(refused != (what == "refused"))
    if not os.environ.get("VNC_HALF"):
        half.close()            # an app does not keep it (Debian's wayvnc stops when there is one while the screen changes)
    s.sendall(b"\1")
    width, height = struct.unpack(">HH", get(4))
    get(16)
    get(struct.unpack(">I", get(4))[0])
    if what == "stay":
        s.settimeout(60)
        while True:
            get(1)
    if what == "through":
        # As an app does: one whole picture, then only what changed. (Debian's wayvnc also crashes when it
        # is busy with a picture at the very moment the screen goes away; asking all the time makes it so)
        s.sendall(struct.pack(">BxHii", 2, 2, 0, -223) + struct.pack(">BBHHHH", 3, 0, 0, 0, width, height))
        end = time.monotonic() + float(sys.argv[3])
        s.settimeout(0.5)

        def anything():
            try:
                if not s.recv(1 << 20):
                    sys.exit("sent away")
                return True
            except TimeoutError:
                return False
        while time.monotonic() < end:
            if not anything():                              # quiet: what there was has come
                s.sendall(struct.pack(">BBHHHH", 3, 1, 0, 0, width, height))
        while anything():
            pass
        s.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, 64, 64))
        for _ in range(10):
            if anything():
                print("stayed")
                sys.exit(0)
        sys.exit("no picture any more")
    s.sendall(struct.pack(">BxxxBBBBHHHBBBxxx", 0, 32, 24, 0, 1, 255, 255, 255, 16, 8, 0))   # plain colours
    s.sendall(struct.pack(">BxHii", 2, 2, 0, -223))        # not packed, and tell when the size changes
    # The first picture can be an empty one of another size: a VNC app then asks for the next
    s.settimeout(5)
    colours, more = set(), 0
    for _ in range(10):
        s.sendall(struct.pack(">BBHHHH", 3, more, 0, 0, width, height))
        while (kind := get(1)[0]) != 0:                     # not a picture: a bell or a clipboard
            if kind == 3:
                get(3)
                get(struct.unpack(">I", get(4))[0])
        colours, more = set(), 1
        for _ in range(struct.unpack(">xH", get(3))[0]):
            x, y, w, h, encoding = struct.unpack(">HHHHi", get(12))
            if encoding == -223:
                width, height, more = w, h, 0
                continue
            data = get(w * h * 4)
            colours |= {data[i:i + 3] for i in range(0, len(data), 4 * 997)}
        if len(colours) > 5:
            break
    print(f"{width}x{height}, {len(colours)} colours")
    sys.exit(0 if len(colours) > 5 else 1)
except (TimeoutError, ConnectionError) as problem:
    sys.exit(f"sent away: {problem}" if isinstance(problem, ConnectionError) else "nothing came")
