#!/usr/bin/env bash
# Tests the firewall (session/lychee-firewall) for real, in Docker on this Mac: one container is
# the computer, with systemd, SSH, Samba and the packages of this folder unpacked in it; another
# container on the same network looks which ports are open, over IPv4 and IPv6. Nothing on the
# test computers changes, no password. Half a minute; the first time also a few to build the image.
#
#   tools/firewall-test.sh             all parts at the same time, each with containers of its own
#   tools/firewall-test.sh switches    one part: basic, switches, outside or others
#
# The computer gets one extra right: changing its own network (NET_ADMIN). VNC is a pretend
# program behind the real switch and service. Not tested: a real Pi or PC, its kernel, AirPlay
# speakers and printers.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
docker info >/dev/null 2>&1 || { echo "Start Docker first." >&2; exit 1; }
parts="basic switches outside others"
if [ $# -eq 0 ]; then
    docker build -q -t lychee-firewall-test "$repo/tools/firewall" >/dev/null
    logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT; failed=0
    for part in $parts; do "$0" "$part" > "$logs/$part" 2>&1 & echo $! > "$logs/$part.pid"; done
    for part in $parts; do
        wait "$(cat "$logs/$part.pid")" || failed=1
        echo "== $part"; cat "$logs/$part"
    done
    [ "$failed" -eq 0 ] && echo "All parts good." || echo "Something failed, see FAIL above."
    exit "$failed"
fi
part="$1"
case " $parts " in *" $part "*) ;; *) echo "Choose from: $parts" >&2; exit 2 ;; esac
name="lychee-fw-$part-$$"; pc="$name-pc"; other="$name-other"
bad=0
clean() { docker rm -f "$pc" "$other" >/dev/null 2>&1 || true; docker network rm "$name" >/dev/null 2>&1 || true; }
trap clean EXIT
docker build -q -t lychee-firewall-test "$repo/tools/firewall" >/dev/null
docker network create --ipv6 "$name" >/dev/null
docker run -d --name "$pc" --hostname pc --network "$name" --network-alias pc --cap-add NET_ADMIN \
    --security-opt writable-cgroups=true --cgroupns private --tmpfs /run --tmpfs /run/lock --tmpfs /tmp \
    -e container=docker -v "$repo:/src:ro" lychee-firewall-test >/dev/null
docker run -d --name "$other" --network "$name" --network-alias other -v "$repo:/src:ro" \
    lychee-firewall-test python3 -B /src/tools/firewall/net.py helper >/dev/null

on_pc() { docker exec -i "$pc" "$@"; }
on_other() { docker exec -i "$other" "$@"; }
fw() { docker exec -u tester "$pc" sudo -n /usr/libexec/lychee/lychee-firewall "$@"; }       # as Settings does
access() { docker exec -u tester "$pc" sudo -n /usr/libexec/lychee/lychee-access "$@" >/dev/null 2>&1; }
ok() { echo "ok   $1"; }
no() { echo "FAIL $1${2:+: $2}"; bad=$((bad + 1)); }
same() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1" "expected '$2', got '$3'"; fi; }
works() { what="$1"; shift; if out="$("$@" 2>&1)"; then ok "$what"; else no "$what" "$out"; fi; }
fails() { what="$1"; shift; if out="$("$@" 2>&1)"; then no "$what" "it worked"; else ok "$what"; fi; }
ports() {        # ports <what> <port=state…>: the state must be the same over IPv4 and IPv6
    what="$1"; shift; want=""; list=""
    for p in "$@"; do list="$list ${p%=*}"; want="$want${p%=*} ${p#*=} ${p#*=}; "; done
    # shellcheck disable=SC2086
    same "$what" "$want" "$(on_other python3 -B /src/tools/firewall/net.py probe pc $list | sed 's/$/; /' | tr -d '\n')"
}
until_true() { end=$((SECONDS + 8)); while [ $SECONDS -lt $end ]; do "$@" >/dev/null 2>&1 && return 0; sleep 0.2; done; return 1; }
started() { case "$(on_pc systemctl is-system-running 2>/dev/null)" in running|degraded) ;; *) false ;; esac; }
answer() { docker exec -d "$pc" python3 -B /src/tools/firewall/net.py answer; }
rules() { on_pc nft list ruleset 2>/dev/null; }
is() { on_pc python3 -c 'import json,sys; s=json.loads(sys.argv[1]); print(s["on"], s["failed"], s["other"], ",".join(s["open"]))' "$(fw status)"; }

until_true started || { echo "The container does not start." >&2; docker logs "$pc" | tail; exit 1; }
on_pc sh -c '/src/packaging/build.sh 0.0.1 /tmp/out >/dev/null && for p in desktop pi; do dpkg-deb -x /tmp/out/lychee-${p}_0.0.1_all.deb /tmp/root; done
    cp -a /tmp/root/usr/libexec /tmp/root/usr/share /usr/ && cp -a /tmp/root/usr/lib/. /usr/lib/ && cp /tmp/root/etc/sudoers.d/* /etc/sudoers.d/
    # The pretend VNC: the port is answered by net.py
    printf "[Service]\nExecStart=/usr/bin/sleep infinity\n[Install]\nWantedBy=multi-user.target\n" > /etc/systemd/system/wayvnc.service
    # A pretend raspi-config: nonint do_ssh|do_vnc 0|1
    printf "#!/bin/sh\ncase \$2 in do_ssh) s=ssh ;; do_vnc) s=wayvnc ;; *) exit 1 ;; esac\n[ \$3 = 0 ] && systemctl enable --now \$s || systemctl disable --now \$s\n" > /usr/bin/raspi-config
    chmod +x /usr/bin/raspi-config
    # A pretend NetworkManager, to see that the firewall is there first
    printf "[Unit]\nWants=network-pre.target\nAfter=network-pre.target\n[Service]\nExecStart=/usr/bin/sleep infinity\n[Install]\nWantedBy=multi-user.target\n" > /etc/systemd/system/pretend-net.service
    systemctl daemon-reload; systemctl -q enable pretend-net'
answer
until_true on_other python3 -B /src/tools/firewall/net.py probe pc 8080

if [ "$part" = basic ]; then
echo "-- off"
same "it starts off" "False False  " "$(is)"
ports "without it everything is open" 8080=open 9999/udp=open 22=refused
fails "somebody who is no administrator cannot use it" docker exec -u nobodyspecial "$pc" sudo -n /usr/libexec/lychee/lychee-firewall on
for word in load unload update "on off" "status; id" ""; do
    # shellcheck disable=SC2086
    fails "refused without a password: '$word'" fw $word
done
access ssh on

echo "-- turning it on, with connections that are there already"
on_other sh -c 'mkdir -p ~/.ssh && ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519'
on_other cat /root/.ssh/id_ed25519.pub | on_pc sh -c 'install -d -m 700 -o tester -g tester ~tester/.ssh && cat > ~tester/.ssh/authorized_keys && chown tester ~tester/.ssh/authorized_keys'
docker exec -d "$other" sh -c 'mkfifo /tmp/in; (exec 3<>/tmp/in; ssh -T -o StrictHostKeyChecking=no tester@pc cat <&3 > /tmp/ssh-out 2>/tmp/ssh-err)'
docker exec -d "$pc" sh -c 'python3 -B /src/tools/firewall/net.py idle other > /tmp/idle 2>&1'
says() { on_other sh -c "echo $1 > /tmp/in"; until_true on_other grep -q "$1" /tmp/ssh-out; }
until_true on_other test -p /tmp/in
works "an SSH connection" says one
until_true on_pc grep -q connected /tmp/idle
works "on" fw on
same "status" "True False  ssh" "$(is)"
works "the SSH connection from before still works" says two
on_other touch /tmp/speak
works "a quiet connection the computer made before still hears the other side" until_true on_pc grep -q hello /tmp/idle

works "SSH off" access ssh off
works "the SSH connection that is there stays" says three
access ssh on

echo "-- on"
ports "only SSH, names and AirPlay are open" 22=open 5900=dropped 445=dropped 8080=dropped 139=dropped 5353/udp=open 6001/udp=open 9999/udp=dropped
works "ping, IPv4" on_other ping -4 -c1 -W2 pc
works "ping, IPv6" on_other ping -6 -c1 -W2 pc
works "the computer itself can go out" on_pc python3 -c 'import socket; socket.create_connection(("other", 7777), 3)'
works "and reach itself" on_pc python3 -c 'import socket; socket.create_connection(("127.0.0.1", 8080), 3); socket.create_connection(("::1", 8080), 3)'
same "who it asks something may answer (SSDP)" me "$(on_pc python3 -B /src/tools/firewall/net.py ask)"

echo "-- off again"
works "off" fw off
same "status" "False False  ssh" "$(is)"
ports "everything is open" 8080=open 22=open 9999/udp=open
fails "nothing is left of it" on_pc nft list table inet lychee
fi

if [ "$part" = switches ]; then
access ssh on
works "on" fw on
works "VNC on" access vnc on
ports "VNC is open at once" 5900=open 22=open 445=dropped
works "VNC off" access vnc off
ports "VNC is closed" 5900=dropped 22=open
on_pc sh -c 'printf "shared-Pass 1\n" | SUDO_UID=$(id -u tester) /usr/libexec/lychee/lychee-share password' >/dev/null
works "sharing on" docker exec -u tester "$pc" sudo -n /usr/libexec/lychee/lychee-share on
ports "sharing is open at once" 445=open 139=dropped
works "sharing off" docker exec -u tester "$pc" sudo -n /usr/libexec/lychee/lychee-share off
ports "sharing is closed" 445=dropped
works "SSH off" access ssh off
ports "SSH is closed" 22=dropped
echo "-- after a restart"
access vnc on; access ssh on
docker restart -t 3 "$pc" >/dev/null
until_true started || no "it starts again"
answer
until_true open_now 5900 || true
same "still on" "True False  ssh,vnc" "$(is)"
ports "the same ports" 22=open 5900=open 445=dropped 8080=dropped
at() { on_pc systemctl show -p "$2" --value "$1"; }
works "it was there before the network" test "$(at lychee-firewall.service ActiveEnterTimestampMonotonic)" -lt "$(at pretend-net.service ExecMainStartTimestampMonotonic)"
fi

if [ "$part" = outside ]; then
echo "-- changed outside Settings"
works "on" fw on
open_now() { on_other python3 -B /src/tools/firewall/net.py probe pc "$1" | grep -q "open open"; }
on_pc systemctl enable --now ssh >/dev/null 2>&1
works "systemctl enable ssh opens it by itself" until_true open_now 22
on_pc sh -c 'echo "Port 2222" > /etc/ssh/sshd_config.d/port.conf; systemctl restart ssh'
works "another port for SSH opens by itself" until_true open_now 2222
ports "and the old one is closed" 22=dropped 2222=open
on_pc sh -c 'rm /etc/ssh/sshd_config.d/port.conf; systemctl restart ssh'
works "and back" until_true open_now 22
on_pc systemctl disable --now ssh >/dev/null 2>&1
on_pc systemctl start ssh
works "started without being enabled opens it too" until_true open_now 22

for pause in 0.9 1 1.1 1.2; do       # a change just when the last one is being dealt with
    on_pc sh -c "systemctl disable --now ssh; sleep $pause; systemctl enable --now ssh" >/dev/null 2>&1
    works "on again after $pause seconds" until_true open_now 22
done
echo "-- Lychee Desktop is removed"
works "the script of the package" on_pc sh -c 'cp /src/packaging/maintscript /tmp/lychee-desktop.postrm
    DPKG_MAINTSCRIPT_NAME=postrm DPKG_MAINTSCRIPT_PACKAGE=lychee-desktop sh /tmp/lychee-desktop.postrm remove'
fails "no rules are left" on_pc nft list table inet lychee
same "and nothing that starts them" "" "$(on_pc sh -c 'ls -d /etc/systemd/system/*.wants/lychee-firewall* 2>/dev/null')"
fi

if [ "$part" = others ]; then
echo "-- a firewall of somebody else"
refuses() {     # refuses <what> <name>: "on" refuses, says why, and changes nothing
    before="$(rules)"
    out="$(fw on 2>&1)" && no "$1" "it was turned on" || same "$1" "This computer already has a firewall of its own ($2)." "$out"
    same "… and their rules are as they were" "$before" "$(rules)"
}
theirs() { printf 'table inet filter {\n chain input {\n type filter hook input priority 0; policy drop;\n iif lo accept\n ct state established accept\n tcp dport 22 accept\n }\n}\n' | on_pc nft -f -; }
theirs; refuses "rules in nftables" nftables
on_pc nft delete table inet filter
on_pc iptables -A INPUT -p tcp --dport 23 -j REJECT; refuses "rules of iptables" nftables
on_pc nft delete table ip filter
on_pc ip6tables -P INPUT DROP; refuses "only for IPv6" nftables
on_pc nft delete table ip6 filter
on_pc sh -c 'mkdir -p /etc/ufw; echo ENABLED=yes > /etc/ufw/ufw.conf'; refuses "ufw" ufw
on_pc sh -c 'echo ENABLED=no > /etc/ufw/ufw.conf'
# What programs add for themselves is no reason to refuse
on_pc sh -c 'iptables -N f2b-sshd; iptables -A f2b-sshd -s 192.0.2.1 -j REJECT; iptables -A INPUT -p tcp --dport 22 -j f2b-sshd
             iptables -t raw -A PREROUTING -d 172.31.0.2 -j DROP; nft add table inet filter; nft "add chain inet filter input { type filter hook input priority 0; }"'
works "rules of fail2ban and Docker, and an empty table, are no such firewall" fw on
theirs
same "theirs comes later: both are there, and it says so" "True False nftables " "$(is)"
works "off leaves theirs alone" fw off
works "… it is still there" on_pc sh -c 'nft list table inet filter | grep -q "policy drop"; nft list table ip filter | grep -q f2b-sshd'
fi

[ "$bad" -eq 0 ] && echo "All good." || { echo "$bad failed."; exit 1; }
