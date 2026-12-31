"""An extension with a web address (MCP over "streamable HTTP"), as lines of JSON.

goose has no network, so this runs outside its fence, in the window: it passes every message on
to the one address the user gave, with the key, and brings back what is said. It never follows a
redirect, since that would take the key to another address. The older way (SSE) is not supported,
and neither is signing in on a website (OAuth): then the user needs a key.
"""
import http.client
import ipaddress
import json
import socket
import ssl
import threading
from urllib.parse import urlsplit

WAIT = 300                     # a tool can take long
LARGEST = 16 * 1024 * 1024
# Headers that belong to this file
OURS = {"host", "content-length", "content-type", "accept", "connection", "transfer-encoding",
        "mcp-session-id", "mcp-protocol-version"}


class WebError(Exception):
    """str(error) is a code: web-address, web-open, web-none, web-key, web-other."""

    def __init__(self, code, detail=""):
        super().__init__(code)
        self.detail = detail


def check(address):
    """The address, when it can be used."""
    address = address.strip()
    try:
        parts = urlsplit(address)
        good = parts.scheme in ("https", "http") and parts.hostname and not parts.username and parts.port != 0
    except ValueError:
        good = False
    if not good or not address.isascii() or any(c.isspace() for c in address):
        raise WebError("web-address")
    return address


def fault(error):
    """(code, detail) of an error in an answer; ours have the code in `data`."""
    error = error if isinstance(error, dict) else {}
    data = error.get("data")
    if isinstance(data, dict) and str(data.get("lychee", "")).startswith("web-"):
        return data["lychee"], str(error.get("message") or "")[:300]
    return "ext-ended", str(error.get("message") or "")[:300]


def connect(parts):
    """https; plain http only inside the home network, since anyone on the way can read it."""
    if parts.scheme == "https":
        return http.client.HTTPSConnection(parts.hostname, parts.port or 443, timeout=WAIT, context=ssl.create_default_context())
    try:
        found = socket.getaddrinfo(parts.hostname, parts.port or 80, type=socket.SOCK_STREAM)[0][4][0]
    except OSError:
        raise WebError("web-none") from None
    if not ipaddress.ip_address(found.split("%")[0]).is_private:
        raise WebError("web-open")
    return http.client.HTTPConnection(found, parts.port or 80, timeout=WAIT)      # the address that was checked


class Bridge:
    def __init__(self, address, headers, link):
        """link: a socket, with lines of JSON from who uses the extension. It is closed here."""
        self.parts, self.headers, self.link = urlsplit(check(address)), headers, link
        self.session = self.version = self.fault = None       # fault: why it could not begin
        self._lock, self._open, self._stopped = threading.Lock(), set(), False
        threading.Thread(target=self._read, daemon=True).start()

    def _read(self):
        try:
            with self.link.makefile("rb") as lines:
                while line := lines.readline(LARGEST):
                    try:
                        message = json.loads(line)
                    except ValueError:
                        continue
                    if isinstance(message, dict) and "id" in message and message.get("method") != "initialize":
                        threading.Thread(target=self._pass, args=(message,), daemon=True).start()
                    else:                              # in order
                        self._pass(message)
        except OSError:
            pass
        self._goodbye()
        self.link.close()

    def _say(self, message):
        with self._lock:
            try:
                self.link.sendall(json.dumps(message).encode() + b"\n")
            except OSError:
                pass

    def _ask(self, method, body=None):
        there = connect(self.parts)
        self._open.add(there)
        headers = {**self.headers, "Accept": "application/json, text/event-stream", "User-Agent": "lychee-assistant",
                   "Host": self.parts.netloc}
        if body is not None:
            headers["Content-Type"] = "application/json"
        if self.session:
            headers["Mcp-Session-Id"] = self.session
        if self.version:
            headers["MCP-Protocol-Version"] = self.version
        path = (self.parts.path or "/") + ("?" + self.parts.query if self.parts.query else "")
        there.request(method, path, body, headers)
        return there, there.getresponse()

    def _pass(self, message):
        number = message.get("id") if isinstance(message, dict) and "method" in message else None
        there = None
        try:
            there, answer = self._ask("POST", json.dumps(message).encode())
            if answer.status in (401, 403):
                raise WebError("web-key")
            if not 200 <= answer.status < 300:
                raise WebError("web-other", f"HTTP {answer.status}")
            if message.get("method") == "initialize":
                self.session = answer.getheader("Mcp-Session-Id")
            if self._answers(answer, message) or number is None:
                return
            raise WebError("web-other")
        except WebError as error:
            wrong = error
        except (OSError, http.client.HTTPException, ValueError) as error:
            wrong = WebError("web-none", type(error).__name__)
        finally:
            if there:
                self._open.discard(there)
                there.close()
        if message.get("method") == "initialize":
            self.fault = (str(wrong), wrong.detail)
        if number is not None and not self._stopped:
            self._say({"jsonrpc": "2.0", "id": number, "error": {
                "code": -32000, "message": wrong.detail or str(wrong), "data": {"lychee": str(wrong)}}})

    def _answers(self, answer, asked):
        """Pass on what comes back; True when the answer to the question was in it."""
        kind = (answer.getheader("Content-Type") or "").split(";")[0].strip().lower()
        found = False

        def one(text):
            nonlocal found
            said = json.loads(text)
            for part in said if isinstance(said, list) else [said]:
                if not isinstance(part, dict):
                    continue
                if "method" not in part and part.get("id") == asked.get("id"):
                    found = True
                    if asked.get("method") == "initialize" and isinstance(part.get("result"), dict):
                        self.version = str(part["result"].get("protocolVersion") or "") or None
                self._say(part)

        if kind == "application/json":
            body = answer.read(LARGEST)
            if body.strip():
                one(body)
        elif kind == "text/event-stream":
            data, size = [], 0
            while not found and (line := answer.readline(LARGEST)):
                line = line.rstrip(b"\r\n")
                size += len(line)
                if size > 4 * LARGEST:
                    raise WebError("web-other")
                if line.startswith(b"data:"):
                    data.append(line[5:].removeprefix(b" "))
                elif not line and data:
                    text, data = b"\n".join(data), []
                    if text.strip():
                        one(text)
        return found

    def _goodbye(self):
        if self.session and not self._stopped:
            self._stopped = True
            try:
                there, _ = self._ask("DELETE")
                there.close()
            except (OSError, http.client.HTTPException, WebError):
                pass

    def stop(self):
        for there in list(self._open):                  # whatever still waits for an answer
            try:
                if there.sock:
                    there.sock.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
