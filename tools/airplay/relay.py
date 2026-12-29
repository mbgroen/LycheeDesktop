#!/usr/bin/env python3
"""A trial (backlog item 54), not part of Lychee yet: passes AirPlay 1 on from PipeWire to one
speaker, and adds what plays (title, artist, album, progress) in the same connection.

    relay.py <own port> <speaker's address> <speaker's port> <file with what plays, JSON> [password]

PipeWire connects to 127.0.0.1:<own port>. RTSP goes on message by message, one at a time, with
our own CSeq; the sound, control and timing go on over UDP, unchanged.
In the environment, for a trial on a real speaker (move.py): KEEP_VOLUME=1 passes no volume on, and
GO=<file> only connects to the speaker once that file is there, and lets it go when the file goes.
"""

import asyncio
import base64
import hashlib
import json
import os
import re
import socket
import struct
import sys
import time

MAX_BODY = 1 << 20
RATE = 44100
KEEP_VOLUME, GO = os.environ.get("KEEP_VOLUME"), os.environ.get("GO")


def log(*what):
    print(f"{time.monotonic():.3f}", *what, file=sys.stderr, flush=True)


def dmap(tag, data):
    return tag.encode() + struct.pack(">I", len(data)) + data


def titles(now):
    text = lambda k: str(now.get(k) or "").encode()[:500].decode(errors="ignore").encode()
    return dmap("mlit", dmap("minm", text("title")) + dmap("asar", text("artist")) + dmap("asal", text("album")))


async def read_message(reader):
    """(first line, [[name, value]…], body), or None at the end."""
    try:
        head = (await reader.readuntil(b"\r\n\r\n")).decode("latin-1")
    except asyncio.IncompleteReadError:
        return None
    first, *lines = head[:-4].split("\r\n")
    headers = [[p.strip() for p in line.split(":", 1)] for line in lines if ":" in line]
    size = int(get(headers, "Content-Length") or 0)
    if not 0 <= size <= MAX_BODY:
        raise ValueError("message too large")
    return first, headers, await reader.readexactly(size) if size else b""


def get(headers, name):
    return next((v for k, v in headers if k.lower() == name.lower()), None)


def put(headers, name, value):
    for h in headers:
        if h[0].lower() == name.lower():
            h[1] = str(value)
            return
    headers.append([name, str(value)])


def pack(first, headers, body=b""):
    return (first + "\r\n" + "".join(f"{k}: {v}\r\n" for k, v in headers) + "\r\n").encode("latin-1") + body


class Pipe(asyncio.DatagramProtocol):
    """One UDP socket; what comes in goes to `got`."""
    def __init__(self, got):
        self.got = got

    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, addr):
        self.got(data, addr)

    def error_received(self, exc):
        pass


async def udp(got, host, ports):
    for port in ports:
        try:
            _t, p = await asyncio.get_running_loop().create_datagram_endpoint(lambda: Pipe(got), local_addr=(host, port))
        except OSError:
            continue
        sock = p.transport.get_extra_info("socket")
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 20)
        return p, sock.getsockname()[1]
    raise OSError("no free port")


class Session:
    def __init__(self, speaker, now, password):
        self.speaker, self.now, self.password = speaker, now, password
        self.cseq = 0
        self.line = asyncio.Lock()          # one request at a time
        self.waiting = None
        self.url = self.session = self.challenge = None
        self.recording = False
        self.stamp = None                   # RTP time of the last sound
        self.sent = None
        self.pipes = []
        self.count = self.gaps = 0
        self.last_seq = None
        self.slow = 0.0

    # ---- RTSP
    async def run(self, reader, writer):
        self.pw_writer = writer
        self.free = False                   # let go of the speaker: PipeWire talks to us only
        for _ in range(200):
            if not GO or os.path.exists(GO):
                break
            await asyncio.sleep(0.1)
        try:
            self.up_reader, self.up_writer = await asyncio.wait_for(asyncio.open_connection(*self.speaker), 5)
        except (OSError, asyncio.TimeoutError) as e:
            log("speaker not reached:", repr(e))
            writer.close()
            return
        self.local = self.up_writer.get_extra_info("sockname")[0]
        tasks = [asyncio.create_task(t) for t in (self.answers(), self.requests(reader), self.tell(), self.let_go())]
        done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        for t in tasks:
            t.cancel()
        for t in done:
            if t.exception():
                log("ended:", repr(t.exception()))
        for w in (writer, self.up_writer):
            w.close()
        self.close_pipes()
        log("closed", "packets", self.count, "gaps", self.gaps)

    def close_pipes(self):
        for p in self.pipes:
            p.transport.close()
        self.pipes = []

    async def ask(self, first, headers, body=b""):
        async with self.line:
            if self.free:
                return "RTSP/1.0 200 OK", [], b""
            self.cseq += 1
            put(headers, "CSeq", self.cseq)
            self.waiting = asyncio.get_running_loop().create_future()
            self.up_writer.write(pack(first, headers, body))
            await self.up_writer.drain()
            return await asyncio.wait_for(self.waiting, 15)

    async def let_go(self):
        while not GO or os.path.exists(GO):
            await asyncio.sleep(0.1)
        self.recording = False
        if self.url and self.session:
            headers = [["CSeq", ""], ["User-Agent", "iTunes/11.0"], ["Session", self.session]]
            if auth := self.authorization("TEARDOWN"):
                headers.append(["Authorization", auth])
            log("let go:", (await self.ask(f"TEARDOWN {self.url} RTSP/1.0", headers))[0])
        self.free = True
        self.close_pipes()
        self.up_writer.close()
        await asyncio.Event().wait()

    async def answers(self):
        while (msg := await read_message(self.up_reader)) is not None:
            if self.waiting and not self.waiting.done() and get(msg[1], "CSeq") in (str(self.cseq), None):
                self.waiting.set_result(msg)
        if self.free:
            await asyncio.Event().wait()
        log("speaker closed the connection")

    async def requests(self, reader):
        while (msg := await read_message(reader)) is not None:
            first, headers, body = msg
            method, url, version = first.split(" ", 2)
            cseq = get(headers, "CSeq")
            if url.startswith("rtsp://127.0.0.1/") and get(headers, "Authorization") is None:
                url = url.replace("127.0.0.1", self.local, 1)
            if method == "ANNOUNCE":
                body = body.replace(b"IN IP4 127.0.0.1\r\ns=", f"IN IP4 {self.local}\r\ns=".encode(), 1) \
                           .replace(b"c=IN IP4 127.0.0.1", f"c=IN IP4 {self.speaker[0]}".encode(), 1)
                put(headers, "Content-Length", len(body))
            if method == "SETUP":
                await self.setup_ours(headers)
            if method in ("TEARDOWN", "FLUSH"):
                self.recording = False
            if KEEP_VOLUME and method == "SET_PARAMETER" and body.startswith(b"volume:"):
                log("kept from the speaker:", body.decode().strip())
                self.pw_writer.write(pack("RTSP/1.0 200 OK", [["CSeq", cseq]]))
                continue
            answer = await self.ask(f"{method} {url} {version}", headers, body)
            code = answer[0].split(" ")[1]
            log(method, *([url] if url.startswith("/") else []), code)
            if url.startswith("rtsp://"):        # not /auth-setup or /feedback
                self.url = url
            if code == "401":
                self.challenge = get(answer[1], "WWW-Authenticate")
            if method == "SETUP" and code == "200":
                self.session = get(answer[1], "Session")
                await self.setup_theirs(answer[1])
            if method == "RECORD" and code == "200":
                self.recording, self.sent = True, None
            if method == "TEARDOWN":
                self.close_pipes()
            put(answer[1], "CSeq", cseq)
            self.pw_writer.write(pack(*answer))
            await self.pw_writer.drain()
        log("PipeWire closed the connection")

    # ---- sound, control and timing
    async def setup_ours(self, headers):
        self.close_pipes()
        transport = get(headers, "Transport")
        pw = {k: ("127.0.0.1", int(re.search(k + r"_port=(\d+)", transport)[1])) for k in ("control", "timing")}
        self.out = {}

        def link(name):
            # from the speaker to PipeWire, only when it comes from the speaker
            return lambda data, addr: addr[0] == self.speaker[0] and self.inner[name].transport.sendto(data, pw[name])

        # The speaker asks the time on 6001 to 6010: what the firewall lets in
        self.inner, ports = {}, {}
        for name in ("control", "timing"):
            self.out[name], ports[name] = await udp(link(name), "0.0.0.0", range(6001, 6011))
            self.pipes.append(self.out[name])
            transport = re.sub(name + r"_port=\d+", f"{name}_port={ports[name]}", transport)
        put(headers, "Transport", transport)

    async def setup_theirs(self, headers):
        transport = get(headers, "Transport")
        self.sound, _ = await udp(lambda *_a: None, "0.0.0.0", [0])
        self.pipes.append(self.sound)
        for name in ("server", "control", "timing"):
            m = re.search(name + r"_port=(\d+)", transport)
            if not m or m[1] == "0":
                if name in ("control", "timing"):
                    self.inner[name], _ = await udp(lambda *_a: None, "127.0.0.1", [0])
                    self.pipes.append(self.inner[name])
                continue
            to = (self.speaker[0], int(m[1]))
            self.inner[name], port = await udp(self.passer(name, to), "127.0.0.1", [0])
            self.pipes.append(self.inner[name])
            transport = re.sub(name + r"_port=\d+", f"{name}_port={port}", transport)
        put(headers, "Transport", transport)

    def passer(self, name, to):
        send = (self.sound if name == "server" else self.out[name]).transport.sendto
        if name != "server":
            return lambda data, _addr: send(data, to)

        def sound(data, _addr):
            send(data, to)
            seq, self.stamp = struct.unpack(">HI", data[2:8])
            self.count += 1
            if self.last_seq is not None and seq != (self.last_seq + 1) & 0xFFFF:
                self.gaps += 1
            self.last_seq = seq
        return sound

    # ---- what plays
    def authorization(self, method):
        if not self.challenge or not self.password:
            return None
        if self.challenge.startswith("Basic"):
            return "Basic " + base64.b64encode(f"iTunes:{self.password}".encode()).decode()
        realm, nonce = (re.search(k + r'="([^"]*)"', self.challenge)[1] for k in ("realm", "nonce"))
        md5 = lambda s: hashlib.md5(s.encode()).hexdigest()
        answer = md5(f"{md5(f'iTunes:{realm}:{self.password}')}:{nonce}:{md5(f'{method}:{self.url}')}")
        return f'Digest username="iTunes", realm="{realm}", nonce="{nonce}", uri="{self.url}", response="{answer}"'

    async def parameter(self, kind, body, stamp):
        headers = [["CSeq", ""], ["User-Agent", "iTunes/11.0"], ["Session", self.session or "1"],
                   ["Content-Type", kind], ["RTP-Info", f"rtptime={stamp}"], ["Content-Length", str(len(body))]]
        if auth := self.authorization("SET_PARAMETER"):
            headers.append(["Authorization", auth])
        first, *_ = await self.ask(f"SET_PARAMETER {self.url} RTSP/1.0", headers, body)
        log("told", kind, first)

    async def tell(self):
        while True:
            await asyncio.sleep(0.25)
            now = self.now()
            if not self.recording or self.stamp is None or not now or now == self.sent:
                continue
            self.sent = now
            stamp = self.stamp
            await self.parameter("application/x-dmap-tagged", titles(now), stamp)
            if now.get("duration"):
                start = stamp - int(now.get("position", 0) * RATE)
                span = (start, stamp, start + int(now["duration"] * RATE))
                await self.parameter("text/parameters",
                                     b"progress: %d/%d/%d\r\n" % tuple(x & 0xFFFFFFFF for x in span), stamp)


async def main():
    port, host, speaker_port, path, *password = sys.argv[1:]

    def now():
        try:
            with open(path) as f:
                return json.load(f)
        except (OSError, ValueError):
            return None

    async def client(reader, writer):
        log("PipeWire connected")
        await Session((host, int(speaker_port)), now, password[0] if password else None).run(reader, writer)

    server = await asyncio.start_server(client, "127.0.0.1", int(port))
    log("ready", os.getpid())
    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    asyncio.run(main())
