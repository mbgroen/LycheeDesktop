#!/usr/bin/env bash
# Tests the firewall on the test Pi (or PC, with ON=pc) from this Mac, with the installed package
# (tools/package.sh, tools/install-test.sh). Half a minute, no password. SSH must be on; VNC is
# looked at when it is on.
#
#   tools/firewall-real.sh          turns it on and off, with SSH and VNC connected
#   tools/firewall-real.sh look     only which ports are open now, for example after a restart
#
# Should it lock us out, then the computer turns it off by itself after two minutes. In the end
# the firewall is as it was. The other tests are in tools/firewall-test.sh.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
exec python3 - "${1:-}" "$PI_HOST" ssh "${SSH_OPTS[@]}" "$PI" <<'PY'
import json, socket, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
word, host, *ssh = sys.argv[1:]
FW = "sudo -n /usr/libexec/lychee/lychee-firewall "
bad = 0
def check(what, ok, more=""):
    global bad
    bad += not ok
    print("ok  " if ok else "FAIL", what, "" if ok else more, flush=True)
def pi(command, **k):
    return subprocess.run([*ssh, command], capture_output=True, text=True, timeout=60, **k).stdout.strip()
def status():
    return json.loads(pi(FW + "status"))
def probe(address, port):
    try:
        socket.create_connection((address, port), 2).close()
        return "open"
    except ConnectionRefusedError:
        return "refused"
    except OSError:
        return "dropped"
v4 = socket.getaddrinfo(host, 22, socket.AF_INET)[0][4][0]
v6 = pi("ip -6 -o addr show scope global | awk '{print $4}' | cut -d/ -f1").split()
v6 = [a for a in v6 if probe(a, 22) == "open"][:1]      # one this Mac can reach
def ports(*numbers):
    with ThreadPoolExecutor(16) as pool:
        return {(kind, n): pool.submit(probe, a, n) for kind, a in [("IPv4", v4), *(("IPv6", a) for a in v6)] for n in numbers}
def expect(what, **want):
    found = {k: f.result() for k, f in ports(*(int(k[1:]) for k in want)).items()}
    wrong = [f"{k} {n}: {s}" for (k, n), s in found.items() if s != want[f"p{n}"]]
    check(what + (" (IPv4 and IPv6)" if v6 else " (only IPv4: no IPv6 between this Mac and it)"), not wrong, ", ".join(wrong))
def ping(name):
    return subprocess.run(["ping", "-c1", "-t3", name], capture_output=True).returncode == 0
def discovered():
    out = pi("sudo -n /usr/libexec/lychee/lychee-printers discover")
    try:
        return len(json.loads(out))
    except ValueError:
        return 0
def servers():
    return int(pi("cd /usr/share/lychee/apps/music && PYTHONPATH=../common python3 -B -c 'import dlna; print(len(dlna.discover()))'") or 0)

now = status()
print("now:", now, flush=True)
if word == "look":
    want = {"p22": "open", "p8099": "dropped" if now["on"] else "refused"}
    want["p5900"] = "open" if "vnc" in now["open"] else want["p8099"]
    expect("the ports are as they should be", **want)
    sys.exit(bool(bad))
if now["other"]:
    sys.exit("There is another firewall.")
if now["on"]:
    pi(FW + "off")
vnc = "vnc" in now["open"]
net = pi("nohup sh -c 'sleep 120; " + FW + "off' >/dev/null 2>&1 & echo $!")
# A server somebody installed themselves
server = pi("nohup timeout 110 python3 -c 'import socket,time\nfor f in (2,10):\n s=socket.socket(f,1); s.setsockopt(1,2,1)\n if f==10: s.setsockopt(41,26,1)\n s.bind((\"\",8099)); s.listen(); globals()[\"s%d\"%f]=s\ntime.sleep(100)' >/dev/null 2>&1 & echo $!")
try:
    time.sleep(1)
    expect("off: a server on another port can be reached", p8099="open", p22="open")
    with ThreadPoolExecutor() as pool:
        a, b = pool.submit(discovered), pool.submit(servers)
        before = a.result(), b.result()
    name = pi("hostname") + ".local"
    named = ping(name)
    shell = subprocess.Popen([*ssh, "cat"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    def says(text):
        shell.stdin.write(text + "\n"); shell.stdin.flush()
        return shell.stdout.readline().strip() == text
    check("an SSH connection", says("one"))
    if vnc:
        screen = socket.create_connection((v4, 5900), 5)
        screen.settimeout(5)
        hello = screen.recv(12)
        check("a VNC connection", hello.startswith(b"RFB"))
    pi(FW + "on")
    check("on", status()["on"])
    check("the SSH connection stays", says("two"))
    if vnc:
        screen.sendall(hello)            # the next step of logging in
        check("the VNC connection stays", len(screen.recv(100)) > 0)
        screen.close()
    want = {"p22": "open", "p8099": "dropped", "p111": "dropped", "p445": "dropped", "p5900": "open" if vnc else "dropped"}
    expect("on: only what is turned on can be reached", **want)
    check("ping", ping(v4))
    if named:
        check("its name on the network (mDNS)", ping(name))
    else:
        print(f"     not tested: {name} was not found without the firewall either (a VPN, another network?)")
    with ThreadPoolExecutor() as pool:
        a, b = pool.submit(discovered), pool.submit(servers)
        after = a.result(), b.result()
    print("     printers and media servers found, before and with the firewall:", before, after)
    check("it finds as many as before", after[0] >= before[0] and after[1] >= before[1])
    check("internet", pi("curl -sm10 -o /dev/null -w '%{http_code}' https://deb.debian.org/") in ("200", "301", "302"))
    print("     the start of it:", pi("systemctl is-enabled lychee-firewall.service lychee-firewall-changed.path | tr '\\n' ' '"))
finally:
    pi(FW + "off")
    pi(f"pkill -P {net}; kill {net} {server}")
check("off again", not status()["on"])
expect("and it can be reached again", p22="open", p445="refused")
if now["on"]:
    pi(FW + "on")
    check("on again, as it was", status()["on"])
print("All good." if not bad else f"{bad} failed.")
sys.exit(bool(bad))
PY
