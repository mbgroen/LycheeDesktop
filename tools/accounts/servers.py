"""The pretend providers of tools/accounts-test.sh: SMTP, and over https the lists of servers, CalDAV (Radicale,
also as a Nextcloud and as iCloud) and Google's sign-in. Only inside the container; every name and password is made up."""
import asyncio
import json
import os
import ssl
import threading
from pathlib import Path
from socketserver import ThreadingMixIn
from urllib.parse import parse_qs
from wsgiref.simple_server import WSGIRequestHandler, WSGIServer

HERE = Path("/run/pretend")
CALENDARS = {"anna": "cal1", "bea@icloud.com": "abcd-efgh", "only@icloud.com": "ijkl-mnop"}
MAIL = {"anna@example.test": "pass wörd 1", "bea@icloud.com": "abcd-efgh", "anna@guess.test": "guess1"}
seen = open(HERE / "seen", "a", buffering=1)            # what was asked, so the test can check that no password was

(HERE / "htpasswd").write_text("".join(f"{n}:{p}\n" for n, p in CALENDARS.items()))
(HERE / "radicale.conf").write_text(f"[auth]\ntype = htpasswd\nhtpasswd_filename = {HERE}/htpasswd\nhtpasswd_encryption = plain\n"
                                    f"[storage]\nfilesystem_folder = {HERE}/calendars\n[logging]\nlevel = error\n")
os.environ["RADICALE_CONFIG"] = str(HERE / "radicale.conf")
for person in CALENDARS:
    folder = HERE / "calendars/collection-root" / person / "home"
    folder.mkdir(parents=True)
    (folder / ".Radicale.props").write_text(json.dumps({"tag": "VCALENDAR", "D:displayname": "Home of " + person}))
    (folder / "one.ics").write_text("BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//pretend//\r\nBEGIN:VEVENT\r\nUID:one\r\nDTSTAMP:20261229T100000Z\r\n"
                                    "DTSTART:20261231T100000Z\r\nDTEND:20261231T110000Z\r\nSUMMARY:Lunch with Carl\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n")
from radicale import application as radicale  # noqa: E402

XML = """<clientConfig version="1.1"><emailProvider id="x">
<incomingServer type="pop3"><hostname>pop.example.test</hostname><port>995</port><socketType>SSL</socketType><username>%EMAILADDRESS%</username></incomingServer>
<incomingServer type="imap"><hostname>plain.example.test</hostname><port>143</port><socketType>plain</socketType><username>%EMAILADDRESS%</username></incomingServer>
<incomingServer type="imap"><hostname>imap.%EMAILDOMAIN%</hostname><port>993</port><socketType>SSL</socketType><username>%EMAILADDRESS%</username></incomingServer>
<outgoingServer type="smtp"><hostname>smtp.%EMAILDOMAIN%</hostname><port>587</port><socketType>STARTTLS</socketType><username>%EMAILADDRESS%</username></outgoingServer>
</emailProvider></clientConfig>"""


def app(env, answer):
    host, path = env["HTTP_HOST"].split(":")[0], env["PATH_INFO"]
    seen.write(f"{env['REQUEST_METHOD']} {host}{path}?{env.get('QUERY_STRING', '')}\n")

    def give(status, kind, text, *headers):
        body = text.encode()
        answer(status, [("Content-Type", kind), ("Content-Length", str(len(body))), *headers])
        return [body]

    if host == "autoconfig.example.test" and path == "/mail/config-v1.1.xml":
        return give("200 OK", "text/xml", XML)
    if host == "accounts.google.com":
        # The person says yes in the browser; the answer goes back through the address of the program
        q = parse_qs(env["QUERY_STRING"])
        return give("200 OK", "text/plain", f"{q['redirect_uri'][0]}?code=pretend-code&state={q.get('state', [''])[0]}")
    if host == "oauth2.googleapis.com":
        return give("200 OK", "application/json", json.dumps({"access_token": "pretend-token", "refresh_token": "pretend-refresh", "expires_in": 3600, "token_type": "Bearer"}))
    if host == "www.googleapis.com":
        return give("200 OK", "application/json", json.dumps({"id": "1", "email": "anna@gmail.com", "name": "Anna"}))
    if host == "cloud.example.test":
        if not path.startswith("/remote.php/dav"):
            return give("404 Not Found", "text/plain", "")
        env["SCRIPT_NAME"], env["PATH_INFO"] = "/remote.php/dav", path[len("/remote.php/dav"):] or "/"
        return radicale(env, answer)
    if host in ("calendar.example.test", "caldav.icloud.com"):
        return radicale(env, answer)
    return give("404 Not Found", "text/plain", "")


class Quiet(WSGIRequestHandler):
    def log_message(self, *_args):
        pass


class Web(ThreadingMixIn, WSGIServer):
    daemon_threads = True

    def handle_error(self, *_args):
        pass


def secure():
    c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    c.load_cert_chain(HERE / "cert.pem", HERE / "key.pem")
    return c


web = Web(("127.0.0.1", 443), Quiet)
web.set_app(app)
web.socket = secure().wrap_socket(web.socket, server_side=True, do_handshake_on_connect=False)
threading.Thread(target=web.serve_forever, daemon=True).start()

from aiosmtpd.smtp import SMTP, AuthResult, LoginPassword  # noqa: E402


def allowed(_server, _session, _envelope, _way, data):
    good = isinstance(data, LoginPassword) and MAIL.get(data.login.decode()) == data.password.decode()
    return AuthResult(success=good, handled=False)


class Post:
    async def handle_DATA(self, _server, _session, envelope):
        (HERE / "sent").write_bytes(envelope.content)
        return "250 OK"


async def main():
    loop = asyncio.get_running_loop()
    options = {"authenticator": allowed, "auth_required": True, "hostname": "pretend"}
    await loop.create_server(lambda: SMTP(Post(), auth_require_tls=False, **options), "127.0.0.1", 465, ssl=secure())
    await loop.create_server(lambda: SMTP(Post(), tls_context=secure(), require_starttls=True, **options), "127.0.0.1", 587)
    await loop.create_server(lambda: SMTP(Post(), hostname="pretend"), "127.0.0.1", 2525)           # no encryption at all
    (HERE / "ready").touch()
    await asyncio.Event().wait()


asyncio.run(main())
