"""Shows what plays (title, artist, album, how far it is) on the display of an AirPlay receiver.
Part of lychee-airplay.

AirPlay 1 sends these in the same connection as the sound, and PipeWire's module does not. So for a
speaker that announces that it takes them ("md" in what it tells the network), the sound of PipeWire
goes through a small relay here, on 127.0.0.1: it passes everything on unchanged (RTSP message by
message, with a numbering of its own; the sound, control and timing over UDP) and adds the titles.
Every other speaker keeps its direct connection.

The relay also asks the speaker how loud it is while it plays, and tells PipeWire when that is not what
it thought: someone turned the knob on the speaker, or it did not take the volume it was sent. A Yamaha
does not tell that over AirPlay, but it does over its own control on the network (MusicCast).

    Relay      the connections, in a thread of its own
    Speakers   which speakers take titles, from Avahi
    Playing    what plays: any program that tells the desktop (MPRIS), as for the media keys

The format: https://openairplay.github.io/airplay-spec/print.html, Metadata.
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
import threading
import time
import urllib.request

from gi.repository import Gio, GLib

RATE = 44100
MAX_BODY = 1 << 20
PORTS = range(6001, 6011)       # where a speaker may ask for the time: open in the firewall
HOST = re.compile(r"^[A-Za-z0-9][A-Za-z0-9.-]*$")
APPLE = re.compile(r"^(Mac|iMac|AppleTV|AudioAccessory)")      # AirPlay 2 only, see lychee-airplay
# The models of Yamaha: they go through the relay for their volume, also those without titles
YAMAHA = re.compile(r"^(R-N|RX-|WX|CX-|NX-|TSR-|HTR-|CRX-|MCR-|CD-NT|NP-S|YSP-|YAS-|ATS-|SR-)")


def log(*what):
    if os.environ.get("LYCHEE_AIRPLAY_LOG"):
        print("titles:", *what, file=sys.stderr, flush=True)


# ---------------------------------------------------------------- RTSP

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


def decibels(body):
    """The volume in the text of a message (0 is full, -30 the softest, -144 muted), or None."""
    m = re.search(rb"^volume: *(-?\d+(?:\.\d+)?)", body, re.M)
    return float(m[1]) if m else None


def musiccast(address):
    """(volume, full volume) of a Yamaha with MusicCast, in its own units; None when it is another speaker,
    is muted or plays something else. Only asks, changes nothing."""
    ask = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with ask.open(f"http://{address}/YamahaExtendedControl/v1/main/getStatus", timeout=2) as r:
        s = json.loads(r.read(5000))
    volume, full = s["volume"], s["max_volume"]
    if s["response_code"] or s["mute"] or s["input"] != "airplay" or not 0 <= volume <= full or full < 10:
        return None
    return volume, full


def pack(first, headers, body=b""):
    return (first + "\r\n" + "".join(f"{k}: {v}\r\n" for k, v in headers) + "\r\n").encode("latin-1") + body


def dmap(tag, data):
    return tag.encode() + struct.pack(">I", len(data)) + data


def text(value):
    clean = "".join(c if c.isprintable() else " " for c in str(value or "")).strip()
    return clean.encode()[:500].decode(errors="ignore").encode()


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
    """One connection of PipeWire, and ours to the speaker."""
    LISTEN, SETTLE = 2, 1.5     # seconds between two questions how loud it is, and after a change
    KNOB = 1                    # the same for a Yamaha, which answers at once
    SHARE = 0.75                # AirPlay's full volume is this part of the scale of a Yamaha (measured: R-N602)

    def __init__(self, relay, speaker):
        self.relay, self.speaker = relay, speaker
        self.address = speaker["address"]
        self.cseq = 0
        self.line = asyncio.Lock()          # one request at a time
        self.waiting = None
        self.url = self.session = self.challenge = None
        self.recording = False
        self.stamp = None                   # RTP time of the last sound
        self.told = None                    # what the speaker was told last
        self.deaf = False                   # it does not take titles after all
        self.pipes = []
        self.behind = None                  # our port that stands for the speaker's (see Relay.behind)
        self.sent = None                    # the volume PipeWire sent last, in dB
        self.sent_at = 0
        self.fresh = False                  # sent by someone's choice, and not looked at yet
        self.taken = None                   # the volume that came from the speaker itself
        self.taken_at = 0

    async def run(self, reader, writer):
        self.pw_writer = writer
        try:
            self.up_reader, self.up_writer = await asyncio.wait_for(
                asyncio.open_connection(self.address, self.speaker["port"]), 5)
        except (OSError, asyncio.TimeoutError) as e:
            log("speaker not reached:", repr(e))
            writer.close()
            return
        self.local = self.up_writer.get_extra_info("sockname")[0]
        tasks = [asyncio.create_task(t) for t in (self.answers(), self.requests(reader), self.tell(), self.listen())]
        try:
            done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
            for t in done:
                if t.exception():
                    log("ended:", repr(t.exception()))
        finally:
            for t in tasks:
                t.cancel()
            for w in (writer, self.up_writer):
                w.close()
            self.close_pipes()
            log("closed")

    def close_pipes(self):
        self.relay.behind.pop(self.behind, None)
        for p in self.pipes:
            p.transport.close()
        self.pipes = []

    async def ask(self, first, headers, body=b"", patience=15):
        async with self.line:
            self.cseq += 1
            put(headers, "CSeq", self.cseq)
            self.waiting = asyncio.get_running_loop().create_future()
            self.up_writer.write(pack(first, headers, body))
            await self.up_writer.drain()
            return await asyncio.wait_for(self.waiting, patience)

    async def answers(self):
        while (msg := await read_message(self.up_reader)) is not None:
            if self.waiting and not self.waiting.done() and get(msg[1], "CSeq") in (str(self.cseq), None):
                self.waiting.set_result(msg)
        log("speaker closed the connection")

    async def requests(self, reader):
        while (msg := await read_message(reader)) is not None:
            first, headers, body = msg
            method, url, version = first.split(" ", 2)
            cseq = get(headers, "CSeq")
            # PipeWire thinks the speaker is here: put the real addresses in. With a password the
            # address of the session is part of the answer to it, and stays as it is
            if url.startswith("rtsp://127.0.0.1/") and get(headers, "Authorization") is None:
                url = url.replace("127.0.0.1", self.local, 1)
            if method == "ANNOUNCE":
                body = body.replace(b"IN IP4 127.0.0.1\r\ns=", f"IN IP4 {self.local}\r\ns=".encode(), 1) \
                           .replace(b"c=IN IP4 127.0.0.1", f"c=IN IP4 {self.address}".encode(), 1)
                put(headers, "Content-Length", len(body))
            if method == "SETUP":
                await self.setup_ours(headers)
            if method == "FLUSH":
                self.recording = False
            if method == "SET_PARAMETER" and (level := decibels(body)) is not None:
                if await self.keeps_its_own(level):
                    self.pw_writer.write(pack("RTSP/1.0 200 OK", [["CSeq", cseq]]))
                    await self.pw_writer.drain()
                    continue
                self.fresh = self.taken is None or abs(level - self.taken) > 0.3      # else only the echo of what it told
                self.sent, self.sent_at = level, time.monotonic()
            if method == "TEARDOWN":
                # PipeWire forgets to begin when something plays again before the goodbye is
                # answered. So it gets its answer now, and makes a new connection the next time
                self.recording = False
                self.pw_writer.write(pack("RTSP/1.0 200 OK", [["CSeq", cseq], ["Connection", "close"]]))
                await self.pw_writer.drain()
                await self.ask(f"{method} {url} {version}", headers, body, 3)
                log(method)
                return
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
                self.recording, self.told, self.stamp = True, None, None
            put(answer[1], "CSeq", cseq)
            self.pw_writer.write(pack(*answer))
            await self.pw_writer.drain()
        log("PipeWire closed the connection")

    # ---- sound, control and timing
    async def setup_ours(self, headers):
        self.close_pipes()
        transport = get(headers, "Transport")
        pw = {k: ("127.0.0.1", int(re.search(k + r"_port=(\d+)", transport)[1])) for k in ("control", "timing")}
        self.outer, self.inner = {}, {}

        def link(name):          # from the speaker, and nobody else, to PipeWire
            def pass_on(data, addr):
                if addr[0] == self.address and name in self.inner:
                    self.inner[name].transport.sendto(data, pw[name])
            return pass_on

        for name in ("control", "timing"):
            self.outer[name], port = await udp(link(name), "0.0.0.0", [*PORTS, 0])
            self.pipes.append(self.outer[name])
            transport = re.sub(name + r"_port=\d+", f"{name}_port={port}", transport)
        put(headers, "Transport", transport)

    async def setup_theirs(self, headers):
        transport = get(headers, "Transport")
        self.sound, _ = await udp(lambda *_a: None, "0.0.0.0", [0])
        self.pipes.append(self.sound)
        for name in ("server", "control", "timing"):
            m = re.search(name + r"_port=(\d+)", transport)
            to = (self.address, int(m[1])) if m and m[1] != "0" else None
            if to is None and name == "server":
                continue
            self.inner[name], port = await udp(self.passer(name, to), "127.0.0.1", [0])
            self.pipes.append(self.inner[name])
            if to:
                transport = re.sub(name + r"_port=\d+", f"{name}_port={port}", transport)
            if name == "server":
                self.behind = port
                self.relay.behind[port] = self.address
        put(headers, "Transport", transport)

    def passer(self, name, to):
        if to is None:
            return lambda *_a: None
        send = (self.sound if name == "server" else self.outer[name]).transport.sendto
        if name != "server":
            return lambda data, _addr: send(data, to)

        def sound(data, _addr):
            send(data, to)
            if len(data) >= 8:
                self.stamp = struct.unpack(">I", data[4:8])[0]
        return sound

    # ---- what plays
    def authorization(self, method):
        password = self.relay.password(self.speaker["host"])
        if not self.challenge or not password:
            return None
        if self.challenge.startswith("Basic"):
            return "Basic " + base64.b64encode(f"iTunes:{password}".encode()).decode()
        found = [re.search(k + r'="([^"]*)"', self.challenge) for k in ("realm", "nonce")]
        if not all(found):
            return None
        realm, nonce = (m[1] for m in found)

        def md5(s):
            return hashlib.md5(s.encode()).hexdigest()
        answer = md5(f"{md5(f'iTunes:{realm}:{password}')}:{nonce}:{md5(f'{method}:{self.url}')}")
        return f'Digest username="iTunes", realm="{realm}", nonce="{nonce}", uri="{self.url}", response="{answer}"'

    async def parameter(self, kind, body, stamp=None, method="SET_PARAMETER"):
        headers = [["CSeq", ""], ["User-Agent", "iTunes/11.0"], ["Session", self.session or "1"],
                   ["Content-Type", kind], ["Content-Length", str(len(body))]]
        if stamp is not None:
            headers.append(["RTP-Info", f"rtptime={stamp}"])
        if auth := self.authorization(method):
            headers.append(["Authorization", auth])
        first, _headers, answer = await self.ask(f"{method} {self.url} RTSP/1.0", headers, body, 4)
        if stamp is not None:
            log("told", kind, first)
        if first.split(" ")[1] != "200":
            raise ValueError(first)
        return answer

    # ---- how loud it is
    def yamaha_is_at(self, units, full):
        """The volume of a Yamaha in dB, as AirPlay counts."""
        return min(0.0, 30 * units / (full * self.SHARE) - 30)

    async def ask_yamaha(self):
        """Its volume in dB; None when it is not known now. What is no Yamaha is asked once."""
        if self.speaker.get("yamaha") is False:
            return None
        try:
            found = await asyncio.to_thread(musiccast, self.address)
        except (OSError, ValueError, KeyError, TypeError) as e:
            if self.speaker.setdefault("yamaha", False) is False:
                log("no Yamaha:", repr(e))
            return None
        self.speaker["yamaha"] = True
        return self.yamaha_is_at(*found) if found else None

    async def turned(self, theirs):
        log("the speaker is at", theirs, "and not at", self.sent)
        self.taken = self.sent = theirs
        self.taken_at = time.monotonic()
        s = self.speaker
        await asyncio.to_thread(self.relay.turned, f"raop_sink.{s['host']}.{s['address']}.{s['port']}", 1 + theirs / 30)

    async def keeps_its_own(self, level):
        """Is this volume of PipeWire not for the speaker? For a Yamaha: the echo of what it told itself (it
        would work against the hand on the knob), and the first one when the speaker is softer already."""
        if self.sent is None:
            theirs = await self.ask_yamaha()
            if theirs is not None and -30 < theirs < level - 0.4:
                await self.turned(theirs)
                return True
        return bool(self.speaker.get("yamaha") and self.taken is not None and abs(level - self.taken) < 0.1
                    and time.monotonic() - self.taken_at < 3)

    async def follow_yamaha(self):
        while True:
            await asyncio.sleep(self.KNOB)
            sent, at = self.sent, self.sent_at
            if not self.recording or sent is None or sent < -30 or time.monotonic() - at < self.KNOB:      # below -30: muted
                continue
            theirs = await self.ask_yamaha()
            # Nothing was chosen on the Pi meanwhile, and more than the rounding to its own steps
            if theirs is not None and self.recording and self.sent_at == at and abs(theirs - sent) > 0.4:
                await self.turned(theirs)

    async def listen(self):
        """Keeps PipeWire's volume the same as that of the speaker. Not every speaker tells the truth, and
        one that always says "full" must never make the sound loud. So what it says counts only when it is
        softer than we think, until it was seen to follow two different volumes; and when it does not
        follow a volume that was just chosen, it is not believed at all."""
        s, first = self.speaker, True
        while not self.recording or self.sent is None:
            await asyncio.sleep(0.2)
        if s.get("yamaha"):
            await self.follow_yamaha()
        while not s.get("silent"):
            await asyncio.sleep(self.LISTEN)
            if not self.recording:
                first = True
                continue
            if self.sent is None or self.sent < -30 or time.monotonic() - self.sent_at < self.SETTLE:     # below -30: muted
                continue
            sent = self.sent
            try:
                theirs = decibels(await self.parameter("text/parameters", b"volume\r\n", method="GET_PARAMETER"))
            except (ValueError, IndexError, asyncio.TimeoutError) as e:
                log("the speaker does not tell its volume:", repr(e))
                theirs = None
            if theirs is None:
                s["silent"] = True
                return
            if theirs < -30 or self.sent != sent or not self.recording:
                continue
            level, ours = (min(1, 1 + x / 30) for x in (theirs, sent))
            fresh, self.fresh = self.fresh, False
            if abs(level - ours) < 0.04:
                if fresh:
                    if abs(s.setdefault("matched", ours) - ours) > 0.05:
                        s["trust"] = 2
            elif fresh and not first:
                log("the speaker does not follow:", sent, theirs)
                s["trust"] = 0
                s.pop("matched", None)
            elif s.get("trust", 1) == 2 or (s.get("trust", 1) == 1 and level < ours):
                await self.turned(theirs)
            first = False

    async def tell(self):
        """Tells every change. Whatever goes wrong here, the sound goes on."""
        self.deaf = "0" not in self.speaker["md"].split(",")
        while True:
            await asyncio.sleep(0.25)
            now = self.relay.now
            if self.deaf or not self.recording or self.stamp is None or not now or now is self.told:
                continue
            before, self.told, stamp = self.told, now, self.stamp
            try:
                if before is None or any(before[k] != now[k] for k in ("title", "artist", "album")):
                    await self.parameter("application/x-dmap-tagged", dmap("mlit", b"".join(
                        dmap(tag, text(now[k])) for tag, k in (("minm", "title"), ("asar", "artist"), ("asal", "album")))), stamp)
                if "2" not in self.speaker["md"]:
                    continue
                if now["length"]:
                    start = stamp - int((now["position"] + time.monotonic() - now["at"]) * RATE)
                    span = tuple(x & 0xFFFFFFFF for x in (start, stamp, start + int(now["length"] * RATE)))
                    await self.parameter("text/parameters", b"progress: %d/%d/%d\r\n" % span, stamp)
                elif before and before["length"]:        # from a song to a station
                    await self.parameter("text/parameters", b"progress: 0/0/0\r\n", stamp)
            except (ValueError, IndexError, asyncio.TimeoutError) as e:
                log("the speaker does not take titles:", repr(e))
                self.deaf = True


class Relay:
    """`password(host)` gives the password of a speaker, or None; `turned(name of the output, 0…1)` is
    told when the speaker has another volume than PipeWire thinks."""
    def __init__(self, password, turned):
        self.password, self.turned = password, turned
        self.now = None            # what plays, from Playing: a new dict for every change
        self.behind = {}           # our port for the sound → the address of the speaker behind it
        self._speakers = {}        # host → {host, address, port, md, relay: our port}
        self._loop = asyncio.new_event_loop()
        threading.Thread(target=self._loop.run_forever, daemon=True).start()

    def speaker(self, host, address, port, md):
        """Makes a way to this speaker, or gives the one there is its new address."""
        known = self._speakers.get(host)
        if known:
            known.update(address=address, port=port, md=md)
            return
        s = {"host": host, "address": address, "port": port, "md": md, "free": asyncio.Lock()}

        async def client(reader, writer):
            try:
                async with asyncio.timeout(8) as patience:      # the one before says goodbye first
                    await s["free"].acquire()
                    patience.reschedule(None)
                try:
                    await Session(self, s).run(reader, writer)
                finally:
                    s["free"].release()
            except Exception as e:      # noqa: BLE001 (only this connection ends; PipeWire makes a new one)
                log("ended:", repr(e))
                writer.close()

        async def serve():
            server = await asyncio.start_server(client, "127.0.0.1", 0)
            return server.sockets[0].getsockname()[1]
        s["relay"] = asyncio.run_coroutine_threadsafe(serve(), self._loop).result(5)
        self._speakers[host] = s


# ---------------------------------------------------------------- which speakers

class Speakers:
    """The speakers that take titles: {host: (address, port, md)}. One that is switched off stays
    known: it comes back the same."""
    AVAHI = "org.freedesktop.Avahi"

    def __init__(self):
        self._services = {}         # name of the service → (host, address, port, {txt})
        self.first = threading.Event()      # set when Avahi has told what is there now
        self._bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
        self._bus.signal_subscribe(self.AVAHI, self.AVAHI + ".ServiceBrowser", None, None, None,
                                   Gio.DBusSignalFlags.NONE, self._signal)
        # Again when Avahi starts again
        Gio.bus_watch_name_on_connection(self._bus, self.AVAHI, Gio.BusNameWatcherFlags.NONE, self._browse, None)

    def takers(self):
        services = list(self._services.values())
        hosts = [s[0] for s in services]
        # Two speakers with the same host name cannot be told apart in PipeWire's rules
        return {host: (address, port, txt.get("md", "")) for host, address, port, txt in services
                if ("0" in txt.get("md", "").split(",") or YAMAHA.match(txt.get("am", ""))) and "UDP" in txt.get("tp", "UDP").upper().split(",")
                and not APPLE.match(txt.get("am", "")) and HOST.match(host) and hosts.count(host) == 1
                and not address.startswith("169.254.")}

    def _call(self, method, args, done):
        def finish(bus, result):
            try:
                done(bus.call_finish(result).unpack())
            except GLib.Error as e:
                log("avahi:", e.message)
        self._bus.call(self.AVAHI, "/", self.AVAHI + ".Server", method, args, None, Gio.DBusCallFlags.NONE, 10000, None, finish)

    def _browse(self, *_a):
        self._call("ServiceBrowserNew", GLib.Variant("(iissu)", (-1, 0, "_raop._tcp", "", 0)), lambda _r: None)      # 0: IPv4

    def _signal(self, _bus, _sender, _path, _interface, signal, args):
        if signal == "ItemNew":
            interface, protocol, name, kind, domain, _flags = args.unpack()
            self._call("ResolveService", GLib.Variant("(iisssiu)", (interface, protocol, name, kind, domain, 0, 0)), self._found)
        elif signal == "AllForNow":
            GLib.timeout_add(500, lambda: self.first.set() or False)       # the answers of the last ones

    def _found(self, r):
        _if, _proto, name, _type, _domain, host, _aproto, address, port, txt, _flags = r
        pairs = [bytes(t).decode("utf-8", "replace").partition("=") for t in txt]
        self._services[name] = (host, address, port, {k: v for k, _eq, v in pairs})
        log("speaker", host, address, port)


# ---------------------------------------------------------------- what plays

class Playing:
    """The program that plays, and started that last; `tell(now)` at every change."""
    PREFIX, PATH = "org.mpris.MediaPlayer2.", "/org/mpris/MediaPlayer2"
    PLAYER, PROPERTIES = "org.mpris.MediaPlayer2.Player", "org.freedesktop.DBus.Properties"

    def __init__(self, tell):
        self._tell = tell
        self._players = {}      # unique name on the bus → {status, metadata, since}
        self._told = None
        self._bus = Gio.bus_get_sync(Gio.BusType.SESSION)
        none = Gio.DBusSignalFlags.NONE
        self._bus.signal_subscribe("org.freedesktop.DBus", "org.freedesktop.DBus", "NameOwnerChanged",
                                   "/org/freedesktop/DBus", "org.mpris.MediaPlayer2",
                                   Gio.DBusSignalFlags.MATCH_ARG0_NAMESPACE, self._owner)
        self._bus.signal_subscribe(None, self.PROPERTIES, "PropertiesChanged", self.PATH, self.PLAYER, none, self._changed)
        self._bus.signal_subscribe(None, self.PLAYER, "Seeked", self.PATH, None, none, self._seeked)
        self._ask("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "ListNames", None,
                  lambda r: [self._look(n) for n in r[0] if n.startswith(self.PREFIX)])

    def _ask(self, name, path, interface, method, args, done, failed=None):
        def finish(bus, result):
            try:
                done(bus.call_finish(result).unpack())
            except GLib.Error as e:
                log("mpris:", e.message)
                if failed:
                    failed()
        self._bus.call(name, path, interface, method, args, None, Gio.DBusCallFlags.NO_AUTO_START, 2000, None, finish)

    def _look(self, name):
        self._ask("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "GetNameOwner",
                  GLib.Variant("(s)", (name,)), lambda r: self._all(r[0]))

    def _all(self, owner):
        self._ask(owner, self.PATH, self.PROPERTIES, "GetAll", GLib.Variant("(s)", (self.PLAYER,)),
                  lambda r: self._update(owner, r[0]))

    def _owner(self, _bus, _sender, _path, _interface, _signal, args):
        name, old, new = args.unpack()
        if old:
            self._players.pop(old, None)
        if new:
            self._look(name)
        self._choose()

    def _changed(self, _bus, sender, _path, _interface, _signal, args):
        _which, changed, left_out = args.unpack()
        if "Metadata" in left_out or "PlaybackStatus" in left_out:
            self._all(sender)
        elif "Metadata" in changed or "PlaybackStatus" in changed:
            self._update(sender, changed)

    def _seeked(self, _bus, sender, *_a):
        if sender in self._players:
            self._told = None
            self._choose()

    def _update(self, owner, props):
        p = self._players.setdefault(owner, {"status": "", "metadata": {}, "since": 0})
        status = props.get("PlaybackStatus", p["status"])
        if status == "Playing" != p["status"]:
            p["since"] = time.monotonic()
        p["status"] = status
        p["metadata"] = props.get("Metadata", p["metadata"])
        self._choose()

    def _choose(self):
        playing = [(p["since"], owner) for owner, p in self._players.items()
                   if p["status"] == "Playing" and p["metadata"].get("xesam:title")]
        if not playing:
            self._told = None        # goes on later: then how far it is counts again
            self._tell(None)
            return
        since, owner = max(playing)
        m = self._players[owner]["metadata"]
        artist = m.get("xesam:artist") or ""
        length = m.get("mpris:length")
        now = {"title": str(m["xesam:title"]), "artist": artist if isinstance(artist, str) else ", ".join(map(str, artist)),
               "album": str(m.get("xesam:album") or ""), "length": length / 1e6 if isinstance(length, (int, float)) and length > 0 else 0}
        if self._told == (since, now):
            return
        self._told = told = (since, dict(now))

        def tell(position):
            if self._told is not told:       # changed again meanwhile
                return
            self._tell({**now, "position": max(0, position / 1e6) if isinstance(position, (int, float)) else 0, "at": time.monotonic()})
        if now["length"]:
            self._ask(owner, self.PATH, self.PROPERTIES, "Get", GLib.Variant("(ss)", (self.PLAYER, "Position")),
                      lambda r: tell(r[0]), lambda: tell(0))
        else:
            tell(0)


class Titles:
    """All of it together, for lychee-airplay."""
    def __init__(self, password, turned=lambda _name, _level: None):
        self.relay = Relay(password, turned)
        self._speakers = None
        ready = threading.Event()

        def run():
            context = GLib.MainContext()
            context.push_thread_default()        # the answers and signals come in this thread
            for name, make in (("_speakers", Speakers), ("_playing", lambda: Playing(self._tell))):
                try:
                    setattr(self, name, make())
                except GLib.Error as e:          # no Avahi, or no session bus: then without titles
                    print("airplay: no titles:", e.message, file=sys.stderr, flush=True)
            ready.set()
            GLib.MainLoop.new(context, False).run()
        threading.Thread(target=run, daemon=True).start()
        ready.wait(5)
        if self._speakers:
            self._speakers.first.wait(3)

    def _tell(self, now):
        if now:
            log("plays:", now["title"], "/", now["artist"])
        self.relay.now = now

    def behind(self, port):
        """The address of the speaker behind our port for the sound."""
        return self.relay.behind.get(port)

    def ways(self):
        """{host: (address and port of the speaker, our port)} of the speakers to go through the relay."""
        if not self._speakers:
            return {}
        takers = self._speakers.takers()
        for host, (address, port, md) in takers.items():
            self.relay.speaker(host, address, port, md)
        return {host: (address, port, self.relay._speakers[host]["relay"]) for host, (address, port, _md) in sorted(takers.items())}
