"""Reads the file of a VPN provider (WireGuard .conf, OpenVPN .ovpn) for Settings → Network.

The file comes from somebody else, so nothing in it is trusted. We never hand it to a VPN
program: only the options listed here are taken over, each value checked, into settings for
NetworkManager. Commands in it (PostUp, up, plugin…) are left out and named in Plan.commands;
an option that matters for safety and that we cannot do refuses the file (Problem).
Messages name options and line numbers, never values: a value can be a key.
"""
import ipaddress
import os
import re
import shlex
import stat
import uuid
from base64 import b64decode
from dataclasses import dataclass, field
from pathlib import Path

from gi.repository import GLib

from lychee_app import _

OPENVPN = "org.freedesktop.NetworkManager.openvpn"
KEYS = "/var/lib/lychee/vpn"            # where session/lychee-vpn puts the certificates
LARGEST = 256 * 1024
MARK = 0x4C79                           # on WireGuard's own packets, which go outside the tunnel
UNREACHABLE = 7                         # FR_ACT_UNREACHABLE

WG_COMMANDS = ("preup", "postup", "predown", "postdown")
OVPN_COMMANDS = {
    "up", "down", "down-pre", "up-restart", "up-delay", "route-up", "route-pre-down", "ipchange", "script-security", "plugin",
    "tls-verify", "tls-export-cert", "auth-user-pass-verify", "auth-user-pass-optional", "client-connect", "client-disconnect",
    "client-crresponse", "learn-address", "iproute", "setenv", "setenv-safe", "engine", "providers", "management", "log",
    "log-append", "status", "writepid", "cd", "chroot", "tmp-dir", "config", "daemon", "user", "group", "dns-updown"}
# Without meaning here, or what NetworkManager does itself
OVPN_QUIET = {
    "client", "tls-client", "pull", "nobind", "bind", "persist-key", "persist-tun", "resolv-retry", "verb", "mute",
    "mute-replay-warnings", "auth-nocache", "auth-retry", "explicit-exit-notify", "topology", "sndbuf", "rcvbuf", "route-delay",
    "route-method", "route-metric", "tun-ipv6", "block-outside-dns", "register-dns", "block-ipv6", "ifconfig-nowarn", "fast-io",
    "connect-retry", "connect-retry-max", "remote-random-hostname", "ping-timer-rem", "hand-window", "tran-window", "lport",
    "win-sys", "windows-driver", "service", "ignore-unknown-option", "txqueuelen", "push-peer-info", "ncp-disable",
    "replay-window", "allow-pull-fqdn", "max-routes", "route-gateway", "passtos", "mtu-disc", "suppress-timestamps",
    "tls-timeout", "inactive", "user-nobody", "disable-dco", "single-session", "reneg-bytes", "reneg-pkts", "nice", "mlock"}
# Without these the connection would be less safe than the provider meant, or not work at all
OVPN_REFUSED = {
    "secret", "pkcs12", "pkcs11-id", "pkcs11-providers", "pkcs11-id-management", "cryptoapicert", "static-challenge", "http-proxy",
    "socks-proxy", "http-proxy-option", "verify-hash", "peer-fingerprint", "remote-cert-ku", "tls-remote", "capath", "server",
    "server-ipv6", "server-bridge", "tls-server", "dh", "ifconfig", "ifconfig-ipv6", "client-nat"}
OVPN_FILES = {"ca", "cert", "key", "tls-auth", "tls-crypt", "tls-crypt-v2", "extra-certs", "crl-verify"}

# The PEM parts that belong in each file (session/lychee-vpn checks the same again)
CERTIFICATE = r"(?:X509 |TRUSTED )?CERTIFICATE"
PEM = {"ca": CERTIFICATE, "cert": CERTIFICATE, "extra-certs": CERTIFICATE, "crl-verify": "X509 CRL",
       "key": r"(?:[A-Z]+ )?PRIVATE KEY", "tls-auth": "OpenVPN Static key V1", "tls-crypt": "OpenVPN Static key V1",
       "tls-crypt-v2": "OpenVPN tls-crypt-v2 client key"}


class Problem(Exception):
    """This file cannot be used; the text is for the person."""


class WrongLine(Problem):
    def __init__(self, line, option):
        super().__init__(_("Line %(line)d of the file is wrong (%(option)s).") % {"line": line, "option": option[:40]})
        self.option = option


@dataclass
class Plan:
    kind: str                                       # "wireguard" or "openvpn"
    name: str
    settings: dict = field(repr=False)              # for AddConnection2, without passwords
    files: dict = field(default_factory=dict, repr=False)    # for session/lychee-vpn
    asks: list = field(default_factory=list)        # "login", "keypass"
    username: str = ""
    password: str = field(default="", repr=False)
    commands: list = field(default_factory=list)    # left out: what would run something
    ignored: list = field(default_factory=list)     # left out: unknown
    all: bool = True                                # takes all traffic (OpenVPN: until you say otherwise)
    networks: list = field(default_factory=list)    # or else only these
    dns: bool = True                                # False: we know it names no DNS server


# ---- reading ---------------------------------------------------------------------

def read_text(path):
    """A small, ordinary text file. Never waits for a pipe or a device."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_CLOEXEC)
    except OSError:
        raise Problem(_("The file %s cannot be opened.") % clean_name(Path(path).name)) from None
    with os.fdopen(fd, "rb") as f:
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            raise Problem(_("This is not a file of a VPN."))
        data = f.read(LARGEST + 1)
    if len(data) > LARGEST or b"\0" in data:
        raise Problem(_("This is not a file of a VPN."))
    try:
        return data.decode("utf-8-sig")
    except UnicodeDecodeError:
        return data.decode("latin-1")


def clean_name(text):
    """A name that is safe to show and to give to a connection."""
    return re.sub(r"\s+", " ", re.sub(r"[^\w .,()@+-]", " ", text)).strip()[:60]


def read(path):
    path = Path(path)
    return parse(read_text(path), clean_name(path.stem) or "VPN", path.parent)


def parse(text, name, folder=None):
    if re.search(r"^\s*\[interface\]", text, re.M | re.I):
        return wireguard(text, name)
    if re.search(r"^\s*(remote|client|<connection>|<ca>)(\s|$)", text, re.M):
        return openvpn(text, name, folder)
    raise Problem(_("This is not a file of a VPN. Choose the WireGuard file (.conf) or the OpenVPN file (.ovpn) of your provider."))


def host(text):
    """A name or address of a server, or None."""
    try:
        return str(ipaddress.ip_address(text))
    except ValueError:
        pass
    return text if len(text) < 254 and re.fullmatch(r"[A-Za-z0-9_]([A-Za-z0-9_.-]*[A-Za-z0-9_])?\.?", text) else None


def number(text, low, high):
    return int(text) if re.fullmatch(r"\d{1,9}", text) and low <= int(text) <= high else None


# ---- what both kinds share ----------------------------------------------------------

def V(kind, value):
    return GLib.Variant(kind, value)


def base(name, kind):
    return {"id": V("s", name), "uuid": V("s", str(uuid.uuid4())), "type": V("s", kind), "autoconnect": V("b", False)}


def addresses(found):
    return V("aa{sv}", [{"address": V("s", str(a.ip)), "prefix": V("u", a.network.prefixlen)} for a in found])


def dns_settings(servers, domains, everything):
    """With all traffic through the VPN, its DNS servers are the only ones asked: a priority
    below zero shuts out those of the other networks (nm-settings, dns-priority)."""
    out = {"dns-priority": V("i", -50 if everything else 0)}
    if servers:
        out["dns-data"] = V("as", [str(s) for s in servers])
    search = list(domains) + (["~"] if everything else [])
    if search:
        out["dns-search"] = V("as", search)
    return out


def no_ipv6_around():
    """Rules for a VPN that takes all traffic but has no IPv6: IPv6 to the internet is
    unreachable instead of going around it, so programs use IPv4 at once. The own network
    (every route in the main table but the default one) and the VPN's own packets stay."""
    family = {"family": V("i", 10)}
    return V("aa{sv}", [
        {**family, "priority": V("u", 30500), "table": V("u", 254), "suppress-prefixlength": V("i", 0)},
        {**family, "priority": V("u", 30501), "invert": V("b", True), "fwmark": V("u", MARK), "fwmask": V("u", 0xFFFFFFFF),
         "action": V("y", UNREACHABLE)}])


# ---- WireGuard -------------------------------------------------------------------------

def wg_key(text):
    try:
        return text if len(b64decode(text, validate=True)) == 32 else None
    except ValueError:
        return None


def is_most(networks):
    """More than half of the internet: of all IPv4 addresses, or of the IPv6 ones in use (2000::/3)."""
    networks = list(ipaddress.collapse_addresses(networks))
    if not networks or networks[0].version == 4:
        return sum(n.num_addresses for n in networks) > 2 ** 31
    public = ipaddress.ip_network("2000::/3")
    return sum(min(n.num_addresses, public.num_addresses) for n in networks if n.overlaps(public)) > public.num_addresses // 2


def wireguard(text, name):
    own = {"address": [], "dns": [], "domains": []}
    peers, commands, part = [], [], None
    for nr, raw in enumerate(text.splitlines(), 1):
        line = raw.split("#")[0].strip()
        if not line:
            continue
        if line.startswith("["):
            if line.lower() == "[interface]" and part is None:
                part = own
            elif line.lower() == "[peer]" and part is not None:
                part = {"allowed": []}
                peers.append(part)
            else:
                raise WrongLine(nr, "[…]")
            continue
        option, equals, value = (s.strip() for s in line.partition("="))
        if not re.fullmatch(r"[A-Za-z0-9]{1,40}", option) or not equals or part is None:
            raise WrongLine(nr, "?")
        low = option.lower()
        items = [v.strip() for v in value.split(",") if v.strip()]
        try:
            if part is own:
                if low in WG_COMMANDS:
                    if option not in commands:
                        commands.append(option)
                elif low == "privatekey":
                    own["key"] = wg_key(value) or 1 / 0
                elif low == "address":
                    own["address"] += [ipaddress.ip_interface(v) for v in items]
                elif low == "dns":
                    for v in items:
                        try:
                            own["dns"].append(ipaddress.ip_address(v))
                        except ValueError:
                            own["domains"].append(host(v) or 1 / 0)
                elif low == "mtu":
                    own["mtu"] = number(value, 576, 65535) or 1 / 0
                elif low == "listenport":
                    own["port"] = number(value, 0, 65535)
                    if own["port"] is None:
                        raise ValueError
                elif low in ("saveconfig", "fwmark"):
                    pass                     # NetworkManager has its own way
                elif low == "table" and value.lower() == "auto":
                    pass
                else:
                    raise Problem(_("The file asks for something Lychee cannot do: %s.") % option)
            elif low == "publickey":
                part["public"] = wg_key(value) or 1 / 0
            elif low == "presharedkey":
                part["preshared"] = wg_key(value) or 1 / 0
            elif low == "allowedips":
                part["allowed"] += [ipaddress.ip_network(v, strict=False) for v in items]
            elif low == "endpoint":
                server, _colon, port = value.rpartition(":")
                bare = server[1:-1] if server.startswith("[") and server.endswith("]") else server
                if not host(bare) or not number(port, 1, 65535) or (":" in bare) != (bare != server):
                    raise ValueError
                part["endpoint"] = value
            elif low == "persistentkeepalive":
                part["alive"] = 0 if value.lower() == "off" else number(value, 0, 65535)
                if part["alive"] is None:
                    raise ValueError
            else:
                raise Problem(_("The file asks for something Lychee cannot do: %s.") % option)
        except (ValueError, ZeroDivisionError):
            raise WrongLine(nr, option) from None
    if "key" not in own:
        raise Problem(_("The private key is missing in the file."))
    if not own["address"]:
        raise Problem(_("The address of this computer in the VPN is missing in the file."))
    if not peers or any("public" not in p for p in peers) or not any("endpoint" in p for p in peers):
        raise Problem(_("The server is missing in the file."))
    if not any(p["allowed"] for p in peers):
        raise Problem(_("The file does not say which traffic goes through the VPN (AllowedIPs)."))

    # NetworkManager only keeps the VPN's own packets out of the tunnel when it reads 0.0.0.0/0.
    # So a list that comes down to everything (0.0.0.0/1 and 128.0.0.0/1, or all but the own
    # network, which stays reachable anyway) becomes that
    for p in peers:
        four, six = ([n for n in p["allowed"] if n.version == v] for v in (4, 6))
        p["allowed"] = ([ipaddress.ip_network("0.0.0.0/0")] if is_most(four) else four) \
            + ([ipaddress.ip_network("::/0")] if is_most(six) else six)
    allowed = [n for p in peers for n in p["allowed"]]
    everything = any(n.version == 4 and n.prefixlen == 0 for n in allowed)
    four, six = ([a for a in own["address"] if a.version == v] for v in (4, 6))
    # IPv6 through the VPN needs an address in it
    six_inside = bool(six) and any(n.version == 6 and n.prefixlen == 0 for n in allowed)

    connection = base(name, "wireguard")
    connection["interface-name"] = V("s", "wg-" + connection["uuid"].unpack()[:8])
    tunnel = {"private-key": V("s", own["key"]), "private-key-flags": V("u", 0), "fwmark": V("u", MARK)}
    if own.get("port"):
        tunnel["listen-port"] = V("u", own["port"])
    if own.get("mtu"):
        tunnel["mtu"] = V("u", own["mtu"])
    listed = []
    for p in peers:
        peer = {"public-key": V("s", p["public"]),
                "allowed-ips": V("as", [str(n) for n in p["allowed"] if (four if n.version == 4 else six)])}
        if "endpoint" in p:
            peer["endpoint"] = V("s", p["endpoint"])
        if "preshared" in p:
            peer.update({"preshared-key": V("s", p["preshared"]), "preshared-key-flags": V("u", 0)})
        if p.get("alive"):
            peer["persistent-keepalive"] = V("u", p["alive"])
        listed.append(peer)
    tunnel["peers"] = V("aa{sv}", listed)

    def family(version, found):
        servers = [d for d in own["dns"] if d.version == version]
        out = {"method": V("s", "manual" if found else "disabled")}
        if found:
            out["address-data"] = addresses(found)
            out.update(dns_settings(servers, own["domains"], everything))
        return out
    ipv4, ipv6 = family(4, four), family(6, six)
    if everything and not six_inside:
        if not six:
            ipv6["method"] = V("s", "link-local")      # "disabled" would leave the rules out too
        ipv6["routing-rules"] = no_ipv6_around()
    return Plan("wireguard", name, {"connection": connection, "wireguard": tunnel, "ipv4": ipv4, "ipv6": ipv6},
                commands=commands, all=everything, networks=[] if everything else [str(n) for n in allowed], dns=any(four if d.version == 4 else six for d in own["dns"]))


# ---- OpenVPN ------------------------------------------------------------------------------

def pem(kind, text):
    """Only the PEM parts of a file, or None. Everything around them is left out."""
    found = re.findall(r"-----BEGIN (%s)-----([\s\S]*?)-----END \1-----" % PEM[kind], text)
    if not found or any(re.search(r"[^A-Za-z0-9+/=\s:,.-]", body) for _title, body in found):
        return None
    return "".join(f"-----BEGIN {title}-----{body}-----END {title}-----\n" for title, body in found).replace("\r", "")


def beside(folder, mentioned, option, nr):
    """The text of a certificate next to the .ovpn. Only the name counts, not the folder it
    says: a file from somebody else does not choose what is read on this computer."""
    name = re.split(r"[/\\]", mentioned)[-1]
    if folder is None or name in ("", ".", ".."):
        raise WrongLine(nr, option)
    path = Path(folder) / name
    if not path.is_file():
        raise Problem(_("This VPN also needs the file %s. Put it in the same folder and try again.") % (clean_name(name) or "?"))
    return read_text(path)


def lines_of(text):
    """(line number, words, inline text or None) of an .ovpn. The options in <connection> count
    for the servers in it: those lines get the tag as the first word."""
    lines = text.splitlines()
    nr = 0
    while nr < len(lines):
        line = lines[nr].strip()
        nr += 1
        if not line or line[0] in "#;":
            continue
        tag = re.fullmatch(r"<([a-z0-9-]{1,40})>", line)
        if tag and tag[1] == "connection" or line == "</connection>":
            yield nr, [line], None
        elif tag:
            start, body = nr, []
            while nr < len(lines) and lines[nr].strip() != f"</{tag[1]}>":
                body.append(lines[nr])
                nr += 1
            if nr >= len(lines):
                raise WrongLine(start, tag[1])
            nr += 1
            yield start, [tag[1]], "\n".join(body) + "\n"
        else:
            try:
                words = shlex.split(line, comments=True)
            except ValueError:
                raise WrongLine(nr, "?") from None
            if words:
                yield nr, [words[0].removeprefix("--"), *words[1:]], None


def openvpn(text, name, folder):
    data, files, remotes, routes, routes6, dns, domains = {}, {}, [], {}, {}, [], []
    commands, ignored, asks = [], [], []
    username = password = ""
    common = {"proto": "udp", "port": 1194}
    block, waiting, nopull, split = None, [], False, False
    same = {"cipher": "cipher", "auth": "auth", "data-ciphers": "data-ciphers", "ncp-ciphers": "data-ciphers",
            "data-ciphers-fallback": "data-ciphers-fallback", "tls-cipher": "tls-cipher", "tls-version-min": "tls-version-min",
            "tls-version-max": "tls-version-max", "remote-cert-tls": "remote-cert-tls", "ns-cert-type": "ns-cert-type",
            "allow-compression": "allow-compression"}
    numbers = {"tun-mtu": "tunnel-mtu", "fragment": "fragment-size", "mssfix": "mssfix", "reneg-sec": "reneg-seconds",
               "ping": "ping", "ping-restart": "ping-restart", "ping-exit": "ping-exit", "connect-timeout": "connect-timeout",
               "server-poll-timeout": "connect-timeout"}

    def note(where, option):
        if option not in where:
            where.append(option)

    for nr, (option, *values), inline in lines_of(text):
        if option == "<connection>":
            block, waiting = {}, []
            continue
        if option == "</connection>":
            remotes += [(h, p, o, dict(block or {})) for h, p, o in waiting]
            block = None
            continue
        if not re.fullmatch(r"[a-z0-9-]{1,40}", option):
            raise WrongLine(nr, "?")
        value = values[0] if values else ""
        # NetworkManager gives values to openvpn as arguments: one that starts with "-" would be an option
        if option not in OVPN_COMMANDS and any(v.startswith("-") or not v.isprintable() for v in values):
            raise WrongLine(nr, option)
        if option in OVPN_FILES:
            if inline is None and value == "[inline]":
                continue
            body = pem(option, inline if inline is not None else beside(folder, value, option, nr))
            if body is None:
                raise Problem(_("The certificate or key in the file is wrong (%s).") % option)
            files[option] = body
            if option == "tls-auth" and inline is None and len(values) > 1:
                option, value = "key-direction", values[1]
            else:
                continue
        if option == "remote":
            port = number(values[1], 1, 65535) if len(values) > 1 else None
            if not values or not host(value) or (len(values) > 1 and port is None):
                raise WrongLine(nr, option)
            one = (host(value), port, protocol(values[2], nr) if len(values) > 2 else None)
            waiting.append(one) if block is not None else remotes.append((*one, {}))
        elif option in ("port", "rport", "proto"):
            here = common if block is None else block
            if option == "proto":
                here["proto"] = protocol(value, nr)
            else:
                here["port"] = number(value, 1, 65535)
                if here["port"] is None:
                    raise WrongLine(nr, option)
        elif option in ("dev", "dev-type"):
            if not value.startswith("tun"):
                raise Problem(_("The file asks for something Lychee cannot do: %s.") % "dev tap")
        elif option in same:
            if not re.fullmatch(r"[A-Za-z0-9_.:+@=-]{1,1000}", value):
                raise WrongLine(nr, option)
            data[same[option]] = value
        elif option in numbers:
            if option == "mssfix" and not values:
                data["mssfix"] = "yes"
            elif option == "tun-mtu" and number(value, 576, 65535) is None or number(value, 0, 10 ** 8) is None:
                raise WrongLine(nr, option)
            else:
                data[numbers[option]] = value
        elif option == "keepalive":
            if len(values) != 2 or number(value, 0, 10 ** 6) is None or number(values[1], 0, 10 ** 6) is None:
                raise WrongLine(nr, option)
            data.update({"ping": value, "ping-restart": values[1]})
        elif option == "remote-cert-eku":
            if value not in ("TLS Web Server Authentication", "1.3.6.1.5.5.7.3.1"):
                raise Problem(_("The file asks for something Lychee cannot do: %s.") % option)
            data["remote-cert-tls"] = "server"
        elif option == "verify-x509-name":
            kind = values[1] if len(values) > 1 else "subject"
            if not value or kind not in ("subject", "name", "name-prefix"):
                raise WrongLine(nr, option)
            data["verify-x509-name"] = f"{kind}:{value}"
        elif option == "key-direction":
            if value not in ("0", "1"):
                raise WrongLine(nr, option)
            data["ta-dir"] = value
        elif option == "comp-lzo":
            data["comp-lzo"] = {"no": "no-by-default", "yes": "yes"}.get(value, "adaptive")
        elif option == "compress":
            if value not in ("", "lzo", "lz4", "lz4-v2", "stub", "stub-v2", "migrate"):
                raise WrongLine(nr, option)
            data["compress"] = value or "yes"
        elif option in ("float", "remote-random"):
            data[option] = "yes"
        elif option == "auth-user-pass":
            # A file name after it is not read: it could name any file, and the server gets what is in it
            note(asks, "login")
            if inline:
                username, password = (inline.split("\n") + ["", ""])[:2]
        elif option == "askpass":
            pass                    # we look at the key itself
        elif option in ("route", "route-ipv6"):
            found = network(option, values)
            if found is None:
                note(ignored, option)
            elif found.version == 4:
                routes[found] = 1
            else:
                routes6[found] = 1
        elif option == "route-nopull":
            nopull = True
        elif option == "pull-filter":
            if value == "ignore" and len(values) > 1 and values[1].startswith("redirect"):
                split = True        # not all traffic, only the routes of the server
            else:
                note(ignored, option)
        elif option in ("redirect-gateway", "redirect-private"):
            pass                    # all traffic is what we begin with
        elif option in ("dhcp-option", "dhcp-options", "dns"):
            if value.upper() in ("DNS", "DNS6") and len(values) > 1:
                try:
                    dns.append(ipaddress.ip_address(values[1]))
                except ValueError:
                    raise WrongLine(nr, option) from None
            elif value.upper() in ("DOMAIN", "DOMAIN-SEARCH") and len(values) > 1 and host(values[1]):
                domains.append(values[1])
            else:
                note(ignored, option)
        elif option in OVPN_REFUSED:
            if option == "static-challenge":
                raise Problem(_("This VPN asks for a new code every time. Lychee cannot do that yet."))
            raise Problem(_("The file asks for something Lychee cannot do: %s.") % option)
        elif option == "setenv" and value in ("opt", "CLIENT_CERT", "FORWARD_COMPATIBLE", "UV_ID", "UV_NAME", "PUSH_PEER_INFO"):
            pass                    # only words for the app of OpenVPN itself
        elif option in OVPN_COMMANDS:
            note(commands, option)
        elif option not in OVPN_QUIET:
            note(ignored, option)

    if not remotes:
        raise Problem(_("The server is missing in the file."))
    if "ca" not in files:
        raise Problem(_("The certificate of the server is missing in the file (ca)."))
    if ("cert" in files) != ("key" in files):
        raise Problem(_("The file has only half of your certificate: cert and key belong together."))
    if "cert" not in files and "login" not in asks:
        raise Problem(_("The file has no certificate and no user name to log in with."))
    if any(n.prefixlen == 0 for n in (*routes, *routes6)):
        routes, routes6 = ({n: 1 for n in found if n.prefixlen} for found in (routes, routes6))

    everything = not (nopull or split)
    servers = []
    for server, port, proto, own in remotes:
        proto = proto or own.get("proto") or common["proto"]
        servers.append("%s:%d:%s" % (f"[{server}]" if ":" in server else server, port or own.get("port") or common["port"], proto))
    data["remote"] = ", ".join(servers)
    if all(":tcp" in s for s in servers):
        data["proto-tcp"] = "yes"
    data["dev-type"] = "tun"
    data["connection-type"] = "tls" if "login" not in asks else "password-tls" if "cert" in files else "password"
    connection = base(name, "vpn")
    where = f"{KEYS}/{connection['uuid'].unpack()}"
    for kind, option in (("ca", "ca"), ("cert", "cert"), ("key", "key"), ("tls-auth", "ta"), ("tls-crypt", "tls-crypt"),
                         ("tls-crypt-v2", "tls-crypt-v2"), ("extra-certs", "extra-certs"), ("crl-verify", "crl-verify-file")):
        if kind in files:
            data[option] = f"{where}/{kind}.pem"
    if "ta" not in data:
        data.pop("ta-dir", None)
    if "cert" in files:
        data["cert-pass-flags"] = "0"
        if re.search(r"BEGIN ENCRYPTED|Proc-Type: 4,ENCRYPTED", files["key"]):
            asks.append("keypass")
        else:
            data["cert-pass-flags"] = "4"       # not needed
    if "login" in asks:
        data["password-flags"] = "0"

    ipv4 = {"method": V("s", "auto"), **dns_settings([d for d in dns if d.version == 4], domains, everything)}
    ipv6 = {"method": V("s", "auto"), **dns_settings([d for d in dns if d.version == 6], domains, everything)}
    ipv4["route-data"] = V("aa{sv}", [{"dest": V("s", str(n.network_address)), "prefix": V("u", n.prefixlen)} for n in routes])
    ipv6["route-data"] = V("aa{sv}", [{"dest": V("s", str(n.network_address)), "prefix": V("u", n.prefixlen)} for n in routes6]
                           + ([no_ipv6_route()] if everything else []))
    for part in (ipv4, ipv6):
        if nopull:
            part["ignore-auto-routes"] = V("b", True)
        if not everything:
            part["never-default"] = V("b", True)
    return Plan("openvpn", name,
                {"connection": connection, "vpn": {"service-type": V("s", OPENVPN), "data": V("a{ss}", data)}, "ipv4": ipv4, "ipv6": ipv6},
                files, asks, username, password, commands, ignored, all=everything)


def no_ipv6_route():
    """The same as no_ipv6_around for OpenVPN, where only the server says if there is IPv6. If
    it has, that route (metric 50) is used first; if not, this one before those of the other
    networks (100 and more)."""
    return {"dest": V("s", "::"), "prefix": V("u", 0), "metric": V("u", 75), "type": V("s", "unreachable")}


def protocol(text, nr):
    if text not in ("udp", "udp4", "udp6", "tcp", "tcp4", "tcp6", "tcp-client", "tcp4-client", "tcp6-client"):
        raise WrongLine(nr, "proto")
    return text.replace("-client", "")


def network(option, values):
    try:
        if option == "route-ipv6":
            return ipaddress.IPv6Network(values[0], strict=False) if len(values) == 1 else None
        if len(values) > 2 and values[2] not in ("default", "vpn_gateway"):
            return None
        return ipaddress.IPv4Network((values[0], values[1] if len(values) > 1 else "255.255.255.255"), strict=False)
    except (ValueError, IndexError):
        return None
