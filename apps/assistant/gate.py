"""The gate: the only way out of the fence, and where the key is added.

goose gets a pretend key. Its requests come here over a socket, outside the fence; the gate
puts the real key in and sends them to the one provider the user chose, over HTTPS. So the
assistant can ask its model, but cannot read the key and cannot reach another address. Only
what a conversation needs is let through, so the key is of no use for anything else.
"""
import http.client
import json
import os
import re
import socketserver
import ssl
import threading
from http.server import BaseHTTPRequestHandler
from urllib.parse import urlsplit

# goose: how goose calls it. free: only models that cost nothing are let through.
# strip: what goose puts before the path of this provider, and url has already
PROVIDERS = {
    "openrouter": {"goose": "openrouter", "url": "https://openrouter.ai/api", "strip": "/api", "key": ("Authorization", "Bearer {}"),
                   "post": {"/v1/chat/completions", "/v1/responses"}, "free": True},
    "anthropic": {"goose": "anthropic", "url": "https://api.anthropic.com", "key": ("x-api-key", "{}"),
                  "post": {"/v1/messages", "/v1/messages/count_tokens"}},
    "openai": {"goose": "openai", "url": "https://api.openai.com", "key": ("Authorization", "Bearer {}"),
               "post": {"/v1/chat/completions", "/v1/responses"}},
}
LARGEST = 64 * 1024 * 1024
WAIT = 600                     # seconds without a word from the provider
# Never passed on: every way to give a key, and what belongs to one connection
OURS = {"authorization", "x-api-key", "api-key", "cookie", "proxy-authorization", "host",
        "connection", "keep-alive", "transfer-encoding", "te", "trailer", "upgrade",
        "content-length", "accept-encoding", "expect", "openai-organization", "openai-project"}
BACK = {"content-type", "retry-after", "request-id", "x-request-id"}


class ProviderError(Exception):
    """str(error) is a code of fault(); detail: the words of the provider."""

    def __init__(self, code, detail=""):
        super().__init__(code)
        self.detail = detail


def connect(address, wait):
    url = urlsplit(address)
    if url.scheme == "https":
        return http.client.HTTPSConnection(url.hostname, url.port, timeout=wait,
                                           context=ssl.create_default_context())
    return http.client.HTTPConnection(url.hostname, url.port, timeout=wait)


def fault(status, body):
    """What went wrong at the provider: a code for the window, and the provider's own words."""
    try:
        words = str(json.loads(body)["error"]["message"])
    except (ValueError, KeyError, TypeError):
        words = ""
    low = words.lower()
    if status == 404 and "data policy" in low:
        return "privacy", words
    if status < 500 and "image" in low and ("support" in low or "modalit" in low):
        return "no-pictures", words
    if status == 429 and "per-day" in low:
        return "day-limit", words
    if status == 402 or "credit balance" in low or "quota" in low or "billing" in low:
        return "no-credit", words
    code = {401: "key-refused", 403: "key-refused", 404: "no-model", 429: "too-many"}.get(status)
    return code or ("provider-down" if status >= 500 else "refused"), words


def models(provider, key, url=None):
    """The models this key may use, newest first, as (id, name, whether it can look at pictures: None
    when that is not known): a free question, that also tells whether the key works. Not for goose: the window asks this itself."""
    about = PROVIDERS[provider]
    name, form = about["key"]
    headers = {name: form.format(key), "anthropic-version": "2023-06-01"}
    address = url or about["url"]
    # OpenRouter shows its models to everyone, so there the key is asked about first
    for path in (["/v1/key"] if provider == "openrouter" else []) + ["/v1/models" + ("?limit=100" if provider == "anthropic" else "")]:
        there = connect(address, 20)
        try:
            there.request("GET", urlsplit(address).path + path, None, headers)
            answer = there.getresponse()
            body = answer.read(LARGEST)
        except (OSError, http.client.HTTPException, ValueError):      # ValueError: a key with odd characters
            raise ProviderError("no-connection") from None
        finally:
            there.close()
        if answer.status != 200:
            raise ProviderError(*fault(answer.status, body))
    try:
        found = [m for m in json.loads(body)["data"] if isinstance(m.get("id"), str)]
    except (ValueError, KeyError, TypeError, AttributeError):
        raise ProviderError("provider-down") from None
    if provider == "openrouter":         # free, and able to use tools
        found = [m for m in found if m["id"].endswith(":free") and m["id"][0] != "~" and "tools" in (m.get("supported_parameters") or [])]
        found.sort(key=lambda m: -int(m.get("created") or 0))
        return [(m["id"], re.sub(r"\s*\(free\)$", "", str(m.get("name") or m["id"])), _sees(m)) for m in found]
    if provider == "openai":             # its list also holds models for pictures, speech and search
        found = [m for m in found if re.match(r"(gpt-|o\d|chatgpt-|test-)", m["id"]) and not re.search(
            r"audio|realtime|image|tts|transcribe|search|embed|instruct|moderation|live", m["id"])]
        found.sort(key=lambda m: -int(m.get("created") or 0))
    return [(m["id"], str(m.get("display_name") or m["id"]), None) for m in found]


def _sees(model):
    """OpenRouter tells what a model takes."""
    about = model.get("architecture")
    takes = about.get("input_modalities") if isinstance(about, dict) else None
    return "image" in takes if isinstance(takes, list) else None


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = WAIT

    def parse_request(self):
        good = super().parse_request()
        if good:
            self.path = self.path.removeprefix(self.server.provider.get("strip", ""))
        return good

    def log_message(self, *_):
        pass                   # a request holds what the user wrote

    def refuse(self, status, code):
        self.close_connection = True
        body = b'{"error":{"type":"lychee_gate","message":"%s"}}' % code.encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.split("?")[0] != "/v1/models":
            return self.refuse(403, "not-allowed")
        self.pass_on(None)

    def do_POST(self):
        if self.path.split("?")[0] not in self.server.provider["post"]:
            return self.refuse(403, "not-allowed")
        length = self.headers.get("Content-Length", "")
        if not length.isdecimal() or "Transfer-Encoding" in self.headers:
            return self.refuse(411, "length-needed")
        if int(length) > LARGEST:
            return self.refuse(413, "too-large")
        body = self.rfile.read(int(length))
        if self.server.provider.get("free"):
            try:                                 # sent on as it was understood here
                asked = json.loads(body)
                free = asked["model"].endswith(":free") and not asked.get("models") and not asked.get("plugins")
                body = json.dumps(asked).encode()
            except (ValueError, KeyError, TypeError, AttributeError):
                free = False
            if not free:
                self.server.fault = ("no-model", "")
                return self.refuse(403, "not-free")
        self.pass_on(body)

    def pass_on(self, body):
        key = self.server.key()
        if not key:
            return self.refuse(401, "no-key")
        headers = {name: value for name, value in self.headers.items()
                   if name.lower() not in OURS}
        name, form = self.server.provider["key"]
        headers[name] = form.format(key)
        there = connect(self.server.url, WAIT)
        started = False
        try:
            there.request(self.command, urlsplit(self.server.url).path + self.path, body, headers)
            answer = there.getresponse()      # a redirect is passed back, never followed
            started = self.close_connection = True
            self.send_response(answer.status)
            for name, value in answer.getheaders():
                if name.lower() in BACK or "ratelimit" in name.lower():
                    self.send_header(name, value)
            self.send_header("Connection", "close")
            self.end_headers()
            if body is not None:
                self.server.fault = None
                if answer.status >= 400:
                    data = answer.read(65536)
                    self.server.fault = fault(answer.status, data)
                    self.wfile.write(data)
            while data := answer.read1(65536):
                self.wfile.write(data)        # at once, so the answer appears while it is made
        except (OSError, http.client.HTTPException):
            if not started:
                self.server.fault = ("no-connection", "")
                self.refuse(502, "no-connection")
        finally:
            there.close()


class Gate(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True

    def __init__(self, path, provider, key, url=None):
        """key: a function that gives the key, asked at every request, so it is kept nowhere.
        url: another address, for the tests."""
        self.provider = PROVIDERS[provider]
        self.key = key
        self.fault = None      # why the last question failed: (code, words of the provider)
        self.url = url or self.provider["url"]
        super().__init__(path, Handler)
        os.chmod(path, 0o600)
        threading.Thread(target=self.serve_forever, daemon=True).start()

    def handle_error(self, request, client_address):
        pass                   # goose hung up

    def close(self):
        self.shutdown()
        self.server_close()
