"""A very small VNC viewer without a password, for tools/pc-settings-test.sh.
   viewer.py picture    exit 0 when it gets a picture with something on it
   viewer.py stay       stays until it is sent away"""
import socket
import struct
import sys

s = socket.create_connection(("127.0.0.1", 5900), 10)


def get(count):
    data = b""
    while len(data) < count:
        more = s.recv(count - len(data))
        if not more:
            sys.exit("sent away")
        data += more
    return data


try:
    get(12)
    s.sendall(b"RFB 003.008\n")
    kinds = get(get(1)[0])
    if 1 not in kinds:
        sys.exit("it wants a password")
    s.sendall(b"\1")
    if struct.unpack(">I", get(4))[0]:
        sys.exit("refused")
    s.sendall(b"\1")
    width, height = struct.unpack(">HH", get(4))
    get(16)
    get(struct.unpack(">I", get(4))[0])
    if sys.argv[1] == "stay":
        s.settimeout(60)
        while True:
            get(1)
    s.sendall(struct.pack(">BxxxBBBBHHHBBBxxx", 0, 32, 24, 0, 1, 255, 255, 255, 16, 8, 0))   # plain colours
    s.sendall(struct.pack(">BxHi", 2, 1, 0))                                                  # not packed
    s.sendall(struct.pack(">BBHHHH", 3, 0, 0, 0, width, height))
    kind, count = struct.unpack(">BxH", get(4))
    colours = set()
    for _ in range(count):
        x, y, w, h, encoding = struct.unpack(">HHHHi", get(12))
        data = get(w * h * 4) if encoding == 0 else b""
        colours |= {data[i:i + 3] for i in range(0, len(data), 4 * 997)}
    print(f"{width}x{height}, {len(colours)} colours")
    sys.exit(0 if len(colours) > 5 else 1)
except (TimeoutError, ConnectionError) as problem:
    sys.exit(f"sent away: {problem}" if isinstance(problem, ConnectionError) else "nothing came")
