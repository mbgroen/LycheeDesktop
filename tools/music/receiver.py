"""A pretend AirPlay 1 receiver on this computer that asks for auth-setup, as a Yamaha does.
It plays nothing, and writes down what is asked and how many packets of sound come each second.
Used by tools/music-test.sh: python3 receiver.py <port> <file>"""
import socket
import sys
import threading
import time

port, out = int(sys.argv[1]), open(sys.argv[2], "a", buffering=1)
def say(*a): print(f"{time.time():.3f}", *a, file=out)
server = socket.create_server(("127.0.0.1", port))
udp = [socket.socket(socket.AF_INET, socket.SOCK_DGRAM) for _ in range(3)]
for s in udp: s.bind(("127.0.0.1", 0))
def packets():
    n, t = 0, time.monotonic(); udp[0].settimeout(0.25)
    while True:
        try: udp[0].recv(4096); n += 1
        except TimeoutError: pass
        if time.monotonic() - t >= 1: say("PACKETS", n); n, t = 0, time.monotonic()
threading.Thread(target=packets, daemon=True).start()
def client(c):
    f = c.makefile("rb")
    while first := f.readline().decode().strip():
        h = {}
        while line := f.readline().decode().strip():
            k, v = line.split(":", 1); h[k.lower()] = v.strip()
        f.read(int(h.get("content-length", 0)))
        m = first.split()[0]; say(m)
        more = {"SETUP": "Session: 7\r\nTransport: RTP/AVP/UDP;unicast;mode=record;server_port=%d;control_port=%d;timing_port=%d\r\n"
                % tuple(s.getsockname()[1] for s in udp)}.get(m, "")
        c.sendall(f"RTSP/1.0 200 OK\r\nCSeq: {h['cseq']}\r\nServer: AirTunes/211.1\r\n{more}\r\n".encode())
while True: threading.Thread(target=client, args=(server.accept()[0],), daemon=True).start()
