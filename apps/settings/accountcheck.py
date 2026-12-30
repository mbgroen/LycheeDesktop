"""Finds the servers of an email address, and tries whether a name and password work there.

For Settings → Online accounts (accounts.py), which runs this beside the window. Nothing is kept or
written here. Passwords go only over a secure connection with a valid certificate, and never into
a message. To find the servers of an address only the part after the @ leaves this Pi.
"""
import base64
import http.client
import imaplib
import re
import smtplib
import socket
import ssl
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, replace
from urllib.parse import urljoin, urlsplit

from gi.repository import Gio, GLib

from lychee_app import _

WAIT = 12           # seconds a server gets
GUESS = 5           # … when we only guess that it is there
DATABASE = "https://autoconfig.thunderbird.net/v1.1/"       # Thunderbird's list, which GNOME uses too
GOOGLE = ("gmail.com", "googlemail.com")
ICLOUD = ("icloud.com", "me.com", "mac.com")
MICROSOFT = ("outlook.com", "hotmail.com", "live.com", "msn.com", "hotmail.nl", "live.nl", "outlook.de", "hotmail.de", "hotmail.fr", "live.fr",
             "outlook.fr", "hotmail.it", "hotmail.es", "outlook.es", "hotmail.co.uk", "live.co.uk")
DAV = "{DAV:}"
CALDAV = "{urn:ietf:params:xml:ns:caldav}"


class Problem(Exception):
    """What went wrong, in words for the person."""


class Refused(Problem):
    """The server does not accept this name and password."""


class NotFound(Problem):
    """The servers of the address are not known: they have to be typed."""


@dataclass
class Server:
    """security: "ssl" (from the start) or "starttls"."""
    host: str
    port: int
    security: str
    user: str = ""


ICLOUD_MAIL = (Server("imap.mail.me.com", 993, "ssl"), Server("smtp.mail.me.com", 587, "starttls"))
ICLOUD_CALENDAR = "https://caldav.icloud.com/"


def unreachable(host, error):
    """In words why a server could not be reached."""
    if isinstance(error, ssl.SSLCertVerificationError):
        return Problem(_("The certificate of %s is not valid, so your password was not sent.") % host)
    if isinstance(error, ssl.SSLError):
        return Problem(_("%s has no secure connection here, so your password was not sent.") % host)
    if not Gio.NetworkMonitor.get_default().get_network_available():
        return Problem(_("There is no network. Connect to it first, and try again."))
    return Problem(_("%s cannot be reached. Check the address and your internet connection.") % host)


def refused(host):
    return Refused(_("%s does not accept this name and password.") % host)


def host_name(text):
    """A server as typed, "imap.example.com" or "imap.example.com:993": (host, port or 0)."""
    m = re.fullmatch(r"([A-Za-z0-9](?:[A-Za-z0-9.-]{0,251}[A-Za-z0-9])?)(?::(\d{1,5}))?", text.strip())
    if not m or int(m[2] or 0) > 65535:
        raise Problem(_("This is not the address of a server: %s") % text.strip()[:80])
    return m[1].lower(), int(m[2] or 0)


def split_address(address):
    """(the part before the @, the domain) of an email address."""
    m = re.fullmatch(r"([^@\s\"<>,;:\\]+)@([^@\s]+)", address.strip())
    try:
        domain = m[2].encode("idna").decode().lower()
        host_name(domain)
    except (TypeError, UnicodeError, Problem):
        raise Problem(_("Fill in a whole email address, as name@example.com.")) from None
    if "." not in domain:
        raise Problem(_("Fill in a whole email address, as name@example.com."))
    return m[1], domain


# -- the web -------------------------------------------------------------------------
def request(method, url, headers=None, body=None, wait=WAIT, most=500_000):
    """One request over https: (status, headers, body). It does not follow a redirect itself."""
    parts = urlsplit(url)
    if parts.scheme != "https" or not parts.hostname:
        raise Problem(_("%s has no secure connection here, so your password was not sent.") % (parts.hostname or url[:80]))
    connection = http.client.HTTPSConnection(parts.hostname, parts.port, timeout=wait, context=ssl.create_default_context())
    try:
        path = (parts.path or "/") + ("?" + parts.query if parts.query else "")
        connection.request(method, path, body, {"User-Agent": "Lychee-Desktop", **(headers or {})})
        answer = connection.getresponse()
        return answer.status, answer.headers, answer.read(most)
    except (OSError, http.client.HTTPException, ValueError) as e:
        raise unreachable(parts.hostname, e) from None
    finally:
        connection.close()


# -- mail: finding the servers ----------------------------------------------------------
def read_config(data, address):
    """The first usable IMAP and SMTP server of an autoconfig file, or None."""
    local, domain = address.split("@", 1)
    try:
        root = ET.fromstring(data)
    except ET.ParseError:
        return None
    found = {}
    for tag, kind in (("incomingServer", "imap"), ("outgoingServer", "smtp")):
        for node in root.iter(tag):
            text = {c.tag: (c.text or "").strip() for c in node}
            security = {"SSL": "ssl", "STARTTLS": "starttls"}.get(text.get("socketType", ""))
            if node.get("type") != kind or not security or kind in found:
                continue
            fill = {"%EMAILADDRESS%": address, "%EMAILLOCALPART%": local, "%EMAILDOMAIN%": domain}
            user, host = text.get("username", ""), text.get("hostname", "")
            for mark, value in fill.items():
                user, host = user.replace(mark, value), host.replace(mark, value)
            try:
                host, _port = host_name(host)
                port = int(text.get("port", ""))
            except (Problem, ValueError):
                continue
            if 0 < port < 65536:
                found[kind] = Server(host, port, security, user)
    return (found["imap"], found["smtp"]) if len(found) == 2 else None


def look_up(domain, address, own=True):
    """What the provider itself, or the list of Thunderbird, says about a domain."""
    urls = [f"https://autoconfig.{domain}/mail/config-v1.1.xml", f"https://{domain}/.well-known/autoconfig/mail/config-v1.1.xml"] if own else []

    def one(url):
        try:
            status, _headers, body = request("GET", url, wait=GUESS)
        except Problem:
            return None
        return read_config(body, address) if status == 200 else None
    # The provider itself first; Thunderbird's list only when it says nothing
    return first(one, urls) or first(one, [DATABASE + domain])


def first(look, things):
    """Looks at all of them at the same time, and gives the first good answer in their order."""
    if not things:
        return None
    with ThreadPoolExecutor(len(things)) as pool:
        return next((answer for answer in list(pool.map(look, things)) if answer), None)


def mail_hosts(domain):
    """The domains of the servers that receive mail for a domain (MX), e.g. ["google.com"]."""
    try:
        records = Gio.Resolver.get_default().lookup_records(domain, Gio.ResolverRecordType.MX, None)
    except GLib.Error:
        return []
    names = [host.rstrip(".").lower() for _nr, host in sorted(r.unpack() for r in records)]
    found = []
    for name in names:
        labels = name.split(".")
        for parent in (".".join(labels[-3:]), ".".join(labels[-2:])):
            if parent.count(".") and parent not in found:
                found.append(parent)
    return found


def answers(server):
    """The server, if there is such a one with a valid certificate. No name or password is sent."""
    try:
        if server.security == "ssl":
            with socket.create_connection((server.host, server.port), GUESS) as s:
                with ssl.create_default_context().wrap_socket(s, server_hostname=server.host):
                    return server
        with smtplib.SMTP(server.host, server.port, timeout=GUESS) as s:
            s.starttls(context=ssl.create_default_context())
            return server
    except (OSError, smtplib.SMTPException):
        return None


def find_mail(address):
    """The mail servers of an address: (IMAP, SMTP)."""
    _local, domain = split_address(address)
    if domain in GOOGLE:
        raise Problem(_("The mail of this address is at Google: choose Google for it."))
    if domain in ICLOUD:
        raise Problem(_("This is an iCloud address: choose iCloud for it."))
    microsoft = Problem(_("Mail from Microsoft (Outlook, Hotmail) does not work in Mail: Microsoft wants a sign-in that Mail does not have."))
    if domain in MICROSOFT:
        raise microsoft
    servers = look_up(domain, address)
    if servers:
        return servers
    for parent in mail_hosts(domain):       # an own domain at a large provider
        if parent in ("google.com", "googlemail.com"):
            raise Problem(_("The mail of this address is at Google: choose Google for it."))
        if parent == "outlook.com":
            raise microsoft
        servers = look_up(parent, address, own=False)
        if servers:
            return servers
    imap = first(answers, [Server(f"{n}.{domain}", 993, "ssl") for n in ("imap", "mail")])
    smtp = imap and first(answers, [s for n in ("smtp", "mail") for s in (Server(f"{n}.{domain}", 465, "ssl"), Server(f"{n}.{domain}", 587, "starttls"))])
    if smtp:
        return imap, smtp
    if not Gio.NetworkMonitor.get_default().get_network_available():
        raise Problem(_("There is no network. Connect to it first, and try again."))
    raise NotFound(_("The servers of this address were not found. Fill them in: your provider has them on its website."))


# -- mail: trying the name and password ---------------------------------------------------
def plain(user, password):
    return b"\0" + user.encode() + b"\0" + password.encode()


def try_imap(server, password):
    context = ssl.create_default_context()
    try:
        if server.security == "ssl":
            box = imaplib.IMAP4_SSL(server.host, server.port, ssl_context=context, timeout=WAIT)
        else:
            box = imaplib.IMAP4(server.host, server.port, timeout=WAIT)
    except (OSError, imaplib.IMAP4.error) as e:
        raise unreachable(server.host, e) from None
    try:
        if server.security != "ssl":
            try:
                box.starttls(context)
            except imaplib.IMAP4.error:
                raise Problem(_("%s has no secure connection here, so your password was not sent.") % server.host) from None
        try:
            if "AUTH=PLAIN" in box.capabilities:
                box.authenticate("PLAIN", lambda _challenge: plain(server.user, password))
            else:
                box.login(server.user, password)
        except imaplib.IMAP4.abort as e:
            raise unreachable(server.host, e) from None
        except (imaplib.IMAP4.error, UnicodeError):
            raise refused(server.host) from None
    except OSError as e:
        raise unreachable(server.host, e) from None
    finally:
        try:
            box.logout()
        except (OSError, imaplib.IMAP4.error):
            pass


def try_smtp(server, password):
    """Returns how it signs in there: "plain" or "login"."""
    context = ssl.create_default_context()
    try:
        if server.security == "ssl":
            post = smtplib.SMTP_SSL(server.host, server.port, timeout=WAIT, context=context)
        else:
            post = smtplib.SMTP(server.host, server.port, timeout=WAIT)
    except (OSError, smtplib.SMTPException) as e:
        raise unreachable(server.host, e) from None
    try:
        post.ehlo()
        if server.security != "ssl":
            try:
                post.starttls(context=context)
            except smtplib.SMTPException:
                raise Problem(_("%s has no secure connection here, so your password was not sent.") % server.host) from None
            post.ehlo()
        ways = post.esmtp_features.get("auth", "").upper().split()
        if "PLAIN" in ways:
            way = "plain"
            code, _text = post.docmd("AUTH", "PLAIN " + base64.b64encode(plain(server.user, password)).decode())
        elif "LOGIN" in ways:
            way = "login"
            code, _text = post.docmd("AUTH", "LOGIN")
            for part in (server.user, password):
                if code == 334:
                    code, _text = post.docmd(base64.b64encode(part.encode()).decode())
        else:
            raise Problem(_("%s wants a way to sign in that Mail does not have.") % server.host)
        if code == 235:
            return way
        if 400 <= code < 500:
            raise Problem(_("%s does not let you in now. Try again later.") % server.host)
        raise refused(server.host)
    except (OSError, smtplib.SMTPException) as e:
        raise unreachable(server.host, e) from None
    finally:
        post.close()


def try_mail(imap, smtp, address, password):
    """Tries both servers and fills in the name they want: the whole address, or the part before the @."""
    short = address.split("@")[0]
    imap.user = first_accepted(imap, try_imap, [short, address] if imap.host == ICLOUD_MAIL[0].host else [address, short], password)[0]
    # The other server mostly wants the same name; iCloud (Apple says so) the whole address
    names = [address, short] if imap.user != short or imap.host == ICLOUD_MAIL[0].host else [short, address]
    smtp.user, way = first_accepted(smtp, try_smtp, names, password)
    return way


def first_accepted(server, attempt, names, password):
    """(the name that the server accepts, what attempt() said of it)."""
    names = [server.user] if server.user else names
    for name in names:
        try:
            return name, attempt(replace(server, user=name), password)
        except Refused:
            if name == names[-1]:
                raise


# -- calendars -----------------------------------------------------------------------------
def web_address(text):
    """An address as typed, always https."""
    text = text.strip()
    if text.lower().startswith("http://"):
        raise Problem(_("Use an address that starts with https://, so your password cannot be read on the way."))
    url = text if text.lower().startswith("https://") else "https://" + text
    try:
        parts = urlsplit(url)
        host_name(parts.netloc)
    except (Problem, ValueError):
        raise Problem(_("This is not the address of a server: %s") % text[:80]) from None
    if parts.query or parts.fragment or not url.isprintable() or " " in url:
        raise Problem(_("This is not the address of a server: %s") % text[:80])
    return url if parts.path else url + "/"


def ask(url, user, password, *names):
    """PROPFIND of one address with these properties, following redirects: (status, last address, the answer as XML)."""
    space = {"d": "DAV:", "c": "urn:ietf:params:xml:ns:caldav"}
    body = ('<?xml version="1.0" encoding="utf-8"?><d:propfind xmlns:d="DAV:" xmlns:c="%s"><d:prop>%s</d:prop></d:propfind>'
            % (space["c"], "".join(f"<{n}/>" for n in names))).encode()
    headers = {"Depth": "0", "Content-Type": "application/xml; charset=utf-8",
               "Authorization": "Basic " + base64.b64encode(f"{user}:{password}".encode()).decode()}
    for _nr in range(5):
        status, given, answer = request("PROPFIND", url, headers, body)
        if status not in (301, 302, 307, 308) or not given.get("Location"):
            break
        url = urljoin(url, given["Location"])       # request() refuses one that is not https
    try:
        tree = ET.fromstring(answer) if status == 207 else None
    except ET.ParseError:
        tree = None
    return status, url, tree


def link(tree, name):
    node = tree.find(f".//{name}/{DAV}href") if tree is not None else None
    return node.text.strip() if node is not None and node.text else ""


def find_calendar(address, user, password):
    """The address where the calendars of this person are found."""
    start = web_address(address)
    root = "https://" + urlsplit(start).netloc
    wrong = None
    for url in dict.fromkeys((start, root + "/.well-known/caldav")):
        try:
            status, there, tree = ask(url, user, password, "d:current-user-principal", "c:calendar-home-set", "d:resourcetype")
        except Problem as e:
            wrong = wrong or e
            continue
        if status in (401, 403):
            wrong = refused(urlsplit(there).hostname)
            continue
        person = link(tree, DAV + "current-user-principal")
        if tree is None:
            continue
        if link(tree, CALDAV + "calendar-home-set") or tree.find(f".//{CALDAV}calendar") is not None:
            return there
        if person:
            status, _where, tree = ask(urljoin(there, person), user, password, "c:calendar-home-set")
            if link(tree, CALDAV + "calendar-home-set"):
                return there
    raise wrong or Problem(_("There are no calendars at %s. Check the address.") % urlsplit(start).hostname)


def nextcloud_address(text):
    """The address of a Nextcloud, also when somebody copied it from the browser."""
    url = web_address(text.split("/index.php")[0].split("/apps/")[0].split("/remote.php")[0])
    return url.rstrip("/") + "/"
