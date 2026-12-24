"""Tests apps/settings/vpnfile.py: which files of a provider are read, what is left out and
what is refused. For tools/vpn-test.sh."""
import base64
import os
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path[:0] = ["/src/apps/settings", "/src/apps/common"]
import vpnfile  # noqa: E402

bad = 0
folder = Path(tempfile.mkdtemp())


def check(what, good, info=""):
    global bad
    print("ok  " if good else "FAIL", what, "" if good else info)
    bad += not good


def parse(text):
    return vpnfile.parse(text, "test", folder)


def refuses(what, text, says):
    try:
        parse(text)
        check(what, False, "it was read")
    except vpnfile.Problem as e:
        check(what, says in str(e) and SECRET not in str(e), str(e))


KEY, SECRET = (base64.b64encode(os.urandom(32)).decode() for _i in range(2))
WG = f"[Interface]\nPrivateKey = {SECRET}\nAddress = 10.0.0.2/32\n%s\n[Peer]\nPublicKey = {KEY}\nEndpoint = vpn.example:51820\nAllowedIPs = %s\n%s\n"
wg = lambda own="", allowed="0.0.0.0/0", peer="": WG % (own, allowed, peer)  # noqa: E731

print("-- WireGuard")
p = parse(wg("PostUp = rm -rf /\npostdown=x\nPreUp = a=b", peer="PersistentKeepalive = 25"))
check("commands are left out and named", p.commands == ["PostUp", "postdown", "PreUp"], p.commands)
check("no trace of them", "rm -rf" not in str({k: {a: b.unpack() for a, b in v.items()} for k, v in p.settings.items()}))
check("no key when it is printed", SECRET not in repr(p))
check("all traffic", p.all and "routing-rules" in p.settings["ipv6"] and p.settings["ipv4"]["dns-priority"].unpack() < 0)
check("no DNS server is noticed", not p.dns and parse(wg("DNS = 10.0.0.1, corp.example")).dns)
p = parse(wg(allowed="10.0.0.0/8, 192.168.3.0/24"))
check("a part", not p.all and p.networks == ["10.0.0.0/8", "192.168.3.0/24"] and "routing-rules" not in p.settings["ipv6"], p.networks)
nearly = ", ".join(str(n) for n in vpnfile.ipaddress.ip_network("0.0.0.0/0").address_exclude(vpnfile.ipaddress.ip_network("192.168.0.0/16")))
for what, allowed in (("two halves", "0.0.0.0/1,128.0.0.0/1"), ("all but the own network", nearly)):
    p = parse(wg(allowed=allowed))
    check(f"{what} is all traffic", p.all and p.settings["wireguard"]["peers"].unpack()[0]["allowed-ips"] == ["0.0.0.0/0"])
p = parse(f"[Interface]\nPrivateKey = {SECRET}\nAddress = 192.168.3.2/32\nDNS = 192.168.3.1\n\n[Peer]\nPublicKey = {KEY}\n"
          f"AllowedIPs = 192.168.3.1/32,192.168.3.2/32,0.0.0.0/0\nEndpoint = 198.51.100.7:51820")
check("the form of a UniFi router: single addresses and everything", p.all and p.dns and "routing-rules" in p.settings["ipv6"]
      and p.settings["wireguard"]["peers"].unpack()[0]["allowed-ips"] == ["0.0.0.0/0"])
check("Windows lines and a byte order mark", parse(wg().replace("\n", "\r\n")).all)
for what, text, says in (
        ("a wrong key", wg().replace(SECRET, SECRET[:-6]), "PrivateKey"), ("no key", wg().replace("PrivateKey", "# "), "private key"),
        ("a wrong address", wg().replace("10.0.0.2/32", "10.0.0.299"), "Line 3"), ("a port that is none", wg().replace("51820", "99999"), "Endpoint"),
        ("a server with a command", wg().replace("vpn.example", "$(id)"), "Endpoint"), ("no server", wg().replace("Endpoint", "#"), "server"),
        ("an unknown option", wg("Jc = 4"), "Jc"), ("another table", wg("Table = 1234"), "Table"), ("no traffic", wg(allowed=""), "AllowedIPs")):
    refuses(what, text, says)

print("-- OpenVPN")


def cert(kind="CERTIFICATE"):
    return f"-----BEGIN {kind}-----\n{SECRET}\n-----END {kind}-----\n"


def ovpn(more="", ca=True, login=True):
    return "client\nremote vpn.example 443 tcp\n" + (f"<ca>\n{cert()}</ca>\n" if ca else "") + ("auth-user-pass\n" if login else "") + more + "\n"


data = lambda p: p.settings["vpn"]["data"].unpack()  # noqa: E731
p = parse(ovpn('up "/bin/sh -c id"\ndown x\nplugin /tmp/a.so\nscript-security 3\nroute-up y\ntls-verify z\nsetenv PATH /tmp\n--up q\niproute /tmp/i'))
check("commands are left out and named", set(p.commands) == {"up", "down", "plugin", "script-security", "route-up", "tls-verify", "setenv", "iproute"}, p.commands)
check("only known settings are left", set(data(p)) == {"ca", "remote", "proto-tcp", "dev-type", "connection-type", "password-flags"}, data(p))
check("nothing secret in the settings", SECRET not in str(data(p)) + repr(p))
check("unknown ones are named", parse(ovpn("something new")).ignored == ["something"])
check("text around a certificate goes", parse(ovpn(f"<extra-certs>\nup /bin/sh\n{cert()}more\n</extra-certs>")).files["extra-certs"] == cert())
p = parse(ovpn("<connection>\nremote a.example\nport 1000\nproto udp\n</connection>\n<connection>\nremote ::1 5 udp6\n</connection>"))
check("more servers", data(p)["remote"] == "vpn.example:443:tcp, a.example:1000:udp, [::1]:5:udp6" and "proto-tcp" not in data(p), data(p)["remote"])
p = parse(ovpn("route-nopull\nroute 10.1.0.0 255.255.0.0"))
check("only its own routes", not p.all and p.settings["ipv4"]["route-data"].unpack() == [{"dest": "10.1.0.0", "prefix": 16}])
check("a login in the file", parse(ovpn("<auth-user-pass>\nanna\npw\n</auth-user-pass>")).username == "anna")
(folder / "locked.key").write_text(cert("ENCRYPTED PRIVATE KEY"))
(folder / "my.crt").write_text(cert())
p = parse(ovpn("cert /etc/ssl/my.crt\nkey ..\\\\..\\\\locked.key", login=False))
check("files next to it, whatever folder it says", p.asks == ["keypass"] and set(p.files) == {"ca", "cert", "key"}, p.asks)
(folder / "secret.txt").write_text(SECRET)
for what, text, says in (
        ("a file that is no key", ovpn("cert my.crt\nkey secret.txt"), "key"), ("a file that is not there", ovpn("cert x/other.crt"), "other.crt"),
        ("another file of the computer", ovpn("cert /etc/passwd"), "passwd"), ("a certificate that is none", ovpn("<cert>\nhello\n</cert>"), "cert"),
        ("an option hidden in a value", ovpn('cipher "--plugin"'), "cipher"), ("… in the server", ovpn('remote "--up" 5'), "remote"),
        ("a server with a comma", ovpn("remote a,b 5"), "remote"), ("a number that is none", ovpn("ping 1x"), "ping"),
        ("a part without an end", ovpn("<cert>\nx"), "cert"), ("no server", ovpn().replace("remote", "#"), "server"),
        ("no certificate of the server", ovpn(ca=False), "(ca)"), ("half a certificate", ovpn("cert my.crt"), "cert and key"),
        ("no way to log in", ovpn(login=False), "log in"), ("tap", ovpn("dev tap0"), "tap"), ("a new code every time", ovpn('static-challenge "Code" 1'), "code"),
        ("a check we cannot do", ovpn("verify-hash aa:bb"), "verify-hash"), ("a proxy", ovpn("http-proxy a 1"), "http-proxy")):
    refuses(what, text, says)

print("-- other files")
refuses("a letter", "Dear customer,\n", "not a file of a VPN")
os.mkfifo(folder / "pipe")
(folder / "big").write_text("client\n" * 100000)
(folder / "zip").write_bytes(b"PK\3\4\0\0")
for what in ("pipe", "big", "zip", "nowhere"):
    try:
        vpnfile.read(folder / what)
        check(what, False)
    except vpnfile.Problem:
        check(what, True)
(folder / "My <b>VPN.conf").write_text("\ufeff" + wg())
check("a safe name", vpnfile.read(folder / "My <b>VPN.conf").name == "My b VPN", vpnfile.read(folder / "My <b>VPN.conf").name)
# Any text: a message, never a crash
source = os.urandom(20000)
text = wg() + ovpn()
crashed = ""
for i in range(0, 20000, 4):
    a, b, c = int.from_bytes(source[i:i + 2], "big") % len(text), source[i + 2], source[i + 3]
    try:
        for whole in (wg(), ovpn("cert my.crt\nroute 1 2 3\nkeepalive 1 2")):
            at = a % len(whole)
            parse(whole[:at] + chr(b) + whole[at + c % 9:])
    except vpnfile.Problem:
        pass
    except Exception as e:  # noqa: BLE001
        crashed = repr(e)
check("5000 damaged files", not crashed, crashed)
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))
