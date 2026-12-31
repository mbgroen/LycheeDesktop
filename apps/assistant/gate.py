"""The gate: the only way out of the fence, and where the key is added.

goose gets a pretend key. Its requests come here over a socket, outside the fence; the gate
puts the real key in and sends them to the one provider the user chose, over HTTPS. So the
assistant can ask its model, but cannot read the key and cannot reach another address. Only
what a conversation needs is let through, so the key is of no use for anything else.
"""
import http.client
import os
import socketserver
import ssl
import threading
from http.server import BaseHTTPRequestHandler
from urllib.parse import urlsplit

PROVIDERS = {
    "anthropic": {"url": "https://api.anthropic.com", "key": ("x-api-key", "{}"),
                  "post": {"/v1/messages", "/v1/messages/count_tokens"}},
    "openai": {"url": "https://api.openai.com", "key": ("Authorization", "Bearer {}"),
               "post": {"/v1/chat/completions", "/v1/responses"}},
}
LARGEST = 64 * 1024 * 1024
WAIT = 600                     # seconds without a word from the provider
# Never passed on: every way to give a key, and what belongs to one connection
OURS = {"authorization", "x-api-key", "api-key", "cookie", "proxy-authorization", "host",
        "connection", "keep-alive", "transfer-encoding", "te", "trailer", "upgrade",
        "content-length", "accept-encoding", "expect", "openai-organization", "openai-project"}
BACK = {"content-type", "retry-after", "request-id", "x-request-id"}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = WAIT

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
        self.pass_on(self.rfile.read(int(length)))

    def pass_on(self, body):
        key = self.server.key()
        if not key:
            return self.refuse(401, "no-key")
        headers = {name: value for name, value in self.headers.items()
                   if name.lower() not in OURS}
        name, form = self.server.provider["key"]
        headers[name] = form.format(key)
        url = urlsplit(self.server.url)
        if url.scheme == "https":
            there = http.client.HTTPSConnection(url.hostname, url.port, timeout=WAIT,
                                                context=ssl.create_default_context())
        else:
            there = http.client.HTTPConnection(url.hostname, url.port, timeout=WAIT)
        started = False
        try:
            there.request(self.command, self.path, body, headers)
            answer = there.getresponse()      # a redirect is passed back, never followed
            started = self.close_connection = True
            self.send_response(answer.status)
            for name, value in answer.getheaders():
                if name.lower() in BACK or "ratelimit" in name.lower():
                    self.send_header(name, value)
            self.send_header("Connection", "close")
            self.end_headers()
            while data := answer.read1(65536):
                self.wfile.write(data)        # at once, so the answer appears while it is made
        except (OSError, http.client.HTTPException):
            if not started:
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
        self.url = url or self.provider["url"]
        super().__init__(path, Handler)
        os.chmod(path, 0o600)
        threading.Thread(target=self.serve_forever, daemon=True).start()

    def handle_error(self, request, client_address):
        pass                   # goose hung up

    def close(self):
        self.shutdown()
        self.server_close()
