"""The pretend AirPlay 1 receiver of tools/airplay-titles-test.sh: shairport-sync, whose sound and
titles are looked at as they come. Everything heard and told goes to /out/speaker.jsonl.

The test sound is a sine left and a cosine right: together a circle, turning evenly. A missing,
doubled or silent piece shows as a jump on that circle. One sample more or less is told apart: that is
shairport-sync itself, following the clock of the sender (without the relay it does so too)."""

import base64
import json
import re
import signal
import socket
import struct
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import numpy as np

STEP = 2 * np.pi * 441 / 44100
lock = threading.Lock()
out = open("/out/speaker.jsonl", "a", buffering=1)


def say(kind, **more):
    with lock:
        out.write(json.dumps({"t": time.time(), "is": kind, **more}) + "\n")


def titles():
    fifo = open("/tmp/shairport-sync-metadata", "rb")
    rest = b""
    while data := fifo.read1(65536):
        rest += data
        while (end := rest.find(b"</item>")) >= 0:
            item, rest = rest[:end], rest[end + 7:]
            kind, code = (bytes.fromhex(re.search(rb"<" + k + rb">([0-9a-f]+)", item)[1].decode()).decode("latin-1")
                          for k in (b"type", b"code"))
            m = re.search(rb'<data encoding="base64">\s*([^<]*)', item)
            if code in ("minm", "asar", "asal", "prgr", "pvol", "pbeg", "pend", "PICT", "snua"):
                say(code, text=base64.b64decode(m[1]).decode("utf-8", "replace") if m else "")


def sound(pipe):
    """Tells every second how much was heard, and every jump on the circle."""
    before, frames, jumps, told, silent, one = None, 0, 0, time.monotonic(), 0, 0
    left = b""
    while data := pipe.read1(65536):
        left += data
        n = len(left) // 4 * 4
        s = np.frombuffer(left[:n], "<i2").reshape(-1, 2).astype(float)
        left = left[n:]
        if not len(s):
            continue
        z = s[:, 1] + 1j * s[:, 0]
        if before is not None:
            z = np.concatenate([[before], z])
        before = z[-1]
        loud = np.abs(z) > 1000
        both = loud[1:] & loud[:-1]
        turn = np.angle(z[1:][both] / z[:-1][both])
        off = np.abs(turn - STEP)
        big = off > STEP * 1.2
        jumps += int(big.sum())
        for t in turn[big][:3]:
            say("jump", samples=round(float(t / STEP - 1), 2))      # so many samples left out (of 100)
        one += int(((off > 0.02) & (off <= STEP * 1.2)).sum())
        jumps += int((loud[1:] != loud[:-1]).sum())      # to or from silence
        frames += int(loud.sum())
        silent += int((~loud).sum())
        if time.monotonic() - told > 1:
            say("heard", frames=frames, silent=silent, jumps=jumps, one=one)
            told, frames, jumps, silent, one = time.monotonic(), 0, 0, 0, 0


def strict():
    """A receiver that wants auth-setup first, as the Yamaha does and shairport-sync does not know in
    AirPlay 1. It does not play: it checks that every request belongs to the session and is numbered
    on, and counts the packets of the sound. What is wrong is told as "wrong". It has a volume, which it tells
    when asked: /out/knob (in dB) turns it by hand; "stubborn" always says that it is at full strength. "yamaha"
    does as an R-N602: over AirPlay it does not tell its volume, only over its own control on the network, from
    0 to 161 (AirPlay's full volume is 121), and /out/knob is in those units."""
    volume = 0.0
    if part.startswith(("yamaha", "switch")):
        units = [40]

        class Control(BaseHTTPRequestHandler):
            def do_GET(self):
                if (knob := Path("/out/knob")).exists():
                    units[0] = int(knob.read_text())
                    knob.unlink()
                    say("knob", units=units[0])
                body = json.dumps({"response_code": 0, "power": "on", "volume": units[0], "mute": False, "max_volume": 161, "input": "airplay"})
                self.send_response(200 if self.path == "/YamahaExtendedControl/v1/main/getStatus" else 404)
                self.end_headers()
                self.wfile.write(body.encode())

            def log_message(self, *_a):
                pass
        threading.Thread(target=ThreadingHTTPServer(("", 80), Control).serve_forever, daemon=True).start()
    server = socket.create_server(("", 5000))
    udp = [socket.socket(socket.AF_INET, socket.SOCK_DGRAM) for _ in range(3)]
    for s in udp:
        s.bind(("", 0))
    ports = [s.getsockname()[1] for s in udp]
    slow = []

    def packets():
        last, count, told = None, 0, time.monotonic()
        while True:
            data = udp[0].recv(4096)
            seq = struct.unpack(">H", data[2:4])[0]
            if last is not None and seq != (last + 1) & 0xFFFF:
                say("jump", samples=(seq - last - 1) * 352)
            last, count = seq, count + 1
            if time.monotonic() - told > 1:
                say("heard", frames=count * 352, silent=0, jumps=0, one=0)
                told, count = time.monotonic(), 0

    threading.Thread(target=packets, daemon=True).start()
    while True:
        c, _addr = server.accept()
        f, url, number, ready = c.makefile("rb"), None, 0, False
        say("pbeg", text="")
        while first := f.readline().decode().strip():
            method, to, _v = first.split(" ")
            h = {}
            while line := f.readline().decode().strip():
                k, v = line.split(":", 1)
                h[k.lower()] = v.strip()
            body = f.read(int(h.get("content-length", 0)))
            if int(h["cseq"]) != number + 1:
                say("wrong", text=f"CSeq {h['cseq']} after {number}: {first}")
            number = int(h["cseq"])
            ready = ready or to == "/auth-setup"
            if method == "ANNOUNCE":
                url = to
                if not ready or b"127.0.0.1" in body or "127.0.0.1" in url:
                    say("wrong", text=f"{first} {body}")
            elif method != "OPTIONS" and not to.startswith("/") and to != url:
                say("wrong", text=f"not the address of the session: {first}")
            if method == "SET_PARAMETER" and "dmap" in h["content-type"]:
                if h.get("session") != "7" or not h.get("rtp-info", "").startswith("rtptime="):
                    say("wrong", text=f"{first} {h}")
                rest = body[8:]
                while rest:
                    n = int.from_bytes(rest[4:8], "big")
                    say(rest[:4].decode(), text=rest[8:8 + n].decode())
                    rest = rest[8 + n:]
            elif method == "SET_PARAMETER" and body.startswith(b"progress: "):
                say("prgr", text=body[10:].decode().strip())
            elif method == "SET_PARAMETER" and body.startswith(b"volume: "):
                volume = float(body[8:])
                say("volume", db=volume)
                if part.startswith(("yamaha", "switch")):
                    units[0] = round(121 * (1 + volume / 30))
            told = b""
            if method == "GET_PARAMETER" and not part.startswith(("yamaha", "switch")) and body == b"volume\r\n":
                if (knob := Path("/out/knob")).exists():
                    volume = float(knob.read_text())
                    knob.unlink()
                told = b"volume: %.6f\r\n" % (0 if part == "stubborn" else volume)
            if method == "SETUP":
                say("setup")
                if part.endswith("race") and not slow:
                    slow.append(1)
                    time.sleep(2)
            if method == "TEARDOWN" and "race" in part:
                time.sleep(0.4)          # as over a network
            more = {"SETUP": "Session: 7\r\nTransport: RTP/AVP/UDP;unicast;mode=record;server_port=%d;control_port=%d;"
                             "timing_port=%d\r\n" % tuple(ports)}.get(method, "")
            c.sendall(f"RTSP/1.0 200 OK\r\nCSeq: {number}\r\nServer: AirTunes/211.1\r\n{more}Content-Length: {len(told)}\r\n\r\n".encode() + told)


part, password = sys.argv[1], sys.argv[2:]
name = "Strict" if part.endswith(("auth", "race", "volume", "stubborn", "yamaha", "switch", "switch-late")) else "Speaker"
if part == "late":
    time.sleep(12)
while part == "switch-late" and socket.gethostname() == "speaker2" and not Path("/out/announce").exists():
    time.sleep(0.2)
with open("/tmp/speaker.conf", "w") as f:
    f.write('general = { name = "%s"; output_backend = "stdout"; ignore_volume_control = "yes"; %s };\n'
            'metadata = { enabled = "%s"; include_cover_art = "no"; };\n'
            'diagnostics = { log_output_to = "/out/shairport.log"; statistics = "yes"; log_verbosity = 1; };\n'
            % (name, 'password = "%s";' % password[0] if password else "", "no" if part.startswith("direct") else "yes"))
subprocess.run("rm -rf /run/dbus /run/avahi-daemon /tmp/shairport-sync-metadata; mkdir -p /run/dbus; dbus-daemon --system; avahi-daemon -D >/dev/null 2>&1; "
               "mkfifo /tmp/shairport-sync-metadata", shell=True)
if name == "Strict":
    subprocess.Popen(["avahi-publish", "-s", "001122334455@" + socket.gethostname().capitalize(), "_raop._tcp", "5000", "cn=0,1", "da=true", "et=0,4",
                      *(["am=WXA-50"] if part.startswith(("yamaha", "switch")) else [] if part.startswith("direct") else ["md=0,2"]), "tp=UDP", "vn=65537", "vs=211.1"])
    say("ready")
    strict()
threading.Thread(target=titles, daemon=True).start()
program = subprocess.Popen(["shairport-sync", "-c", "/tmp/speaker.conf"], stdout=subprocess.PIPE)
signal.signal(signal.SIGTERM, lambda *_a: (program.kill(), sys.exit(0)))
say("ready")
sound(program.stdout)
