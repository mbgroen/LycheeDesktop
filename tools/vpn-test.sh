#!/usr/bin/env bash
# Tests VPN connections (Settings → Network) for real, in Docker on this Mac: one container is the
# computer, with systemd, NetworkManager, the firewall and the packages of this folder unpacked in
# it; another is the router at home, a website, and the WireGuard and OpenVPN server. The keys are
# made during the test. Nothing on the test computers changes, no password. A minute; the first
# time also a few to build the image.
#
#   tools/vpn-test.sh              all parts at the same time, each with containers of its own
#   tools/vpn-test.sh wireguard    one part: files, keys, wireguard, openvpn, page or install
#
# The computer gets extra rights: its own network, a tunnel device and changing /etc/resolv.conf.
# A person at the desktop may change the network (polkit); here a rule gives "tester" exactly that.
# Not tested: a real Pi or PC, its kernel, a real provider, Wi-Fi that comes and goes, sleep.
# "install" fetches OpenVPN from Debian, so it needs the internet.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
docker info >/dev/null 2>&1 || { echo "Start Docker first." >&2; exit 1; }
parts="files keys wireguard openvpn page install"
docker build -q -t lychee-vpn-test "$repo/tools/vpn" >/dev/null
if [ $# -eq 0 ]; then
    logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT; failed=0
    for part in $parts; do "$0" "$part" > "$logs/$part" 2>&1 & echo $! > "$logs/$part.pid"; done
    for part in $parts; do
        wait "$(cat "$logs/$part.pid")" || failed=1
        echo "== $part"; cat "$logs/$part"
    done
    [ "$failed" -eq 0 ] && echo "All parts good." || echo "Something failed, see FAIL above."
    exit "$failed"
fi
part="$1"; nr=0; found=0
for p in $parts; do nr=$((nr + 1)); [ "$p" != "$part" ] || { found=$nr; }; done
[ "$found" -gt 0 ] || { echo "Choose from: $parts" >&2; exit 2; }
if [ "$part" = files ]; then
    exec docker run --rm -v "$repo:/src:ro" lychee-vpn-test python3 -B /src/tools/vpn/files.py
fi
name="lychee-vpn-$part-$$"; pc="$name-pc"; server="$name-server"; net="172.30.$((100 + found))"; net6="fd30:$found:"
bad=0
clean() { docker rm -f "$pc" "$server" >/dev/null 2>&1 || true; docker network rm "$name" >/dev/null 2>&1 || true; }
trap clean EXIT
start() {        # start <container> <last number of its address> <more options…>
    c="$1"; n="$2"; shift 2
    docker run -d --name "$c" --network "$name" --ip "$net.$n" --ip6 "$net6:$n" --cap-add NET_ADMIN --device /dev/net/tun "$@" \
        --security-opt writable-cgroups=true --security-opt systempaths=unconfined --cgroupns private \
        --tmpfs /run --tmpfs /run/lock --tmpfs /tmp -e container=docker -v "$repo:/src:ro" lychee-vpn-test >/dev/null
}
docker network create --ipv6 --subnet "$net.0/24" --subnet "$net6:/64" "$name" >/dev/null
start "$pc" 3 --cap-add SYS_ADMIN --security-opt apparmor=unconfined
start "$server" 2

on_pc() { docker exec -i "$pc" "$@"; }
on_server() { docker exec -i "$server" "$@"; }
me() { docker exec -i -u tester "$pc" "$@"; }
settings() { me python3 -B /src/tools/vpn/drive.py "$@" 2>&1; }
helper() { docker exec -i -u tester "$pc" sudo -n /usr/libexec/lychee/lychee-vpn "$@"; }
ok() { echo "ok   $1"; }
no() { echo "FAIL $1${2:+: $2}"; bad=$((bad + 1)); }
same() { if [ "$2" = "$3" ]; then ok "$1"; else no "$1" "expected '$2', got '$3'"; fi; }
has() { case "$3" in *"$2"*) ok "$1" ;; *) no "$1" "no '$2' in '$3'" ;; esac; }
works() { what="$1"; shift; if out="$("$@" 2>&1)"; then ok "$what"; else no "$what" "$out"; fi; }
fails() { what="$1"; shift; if out="$("$@" 2>&1)"; then no "$what" "it worked: $out"; else ok "$what"; fi; }
until_true() { end=$((SECONDS + 15)); while [ $SECONDS -lt $end ]; do "$@" >/dev/null 2>&1 && return 0; sleep 0.3; done; return 1; }
started() { case "$(docker exec "$1" systemctl is-system-running 2>/dev/null)" in running|degraded) ;; *) false ;; esac; }
visit() { on_pc python3 -B /src/tools/vpn/net.py visit; }
who() { on_pc python3 -B /src/tools/vpn/net.py who; }
around() { on_server nft reset counters table inet around | awk '/counter/ {n=$2} /packets/ {printf "%s=%s ", n, $2}'; }
file() { on_server cat "/root/give/$1" | me sh -c "umask 077; mkdir -p ~/vpn; cat > ~/vpn/$1"; }
at_home="$net.3 $net6:3"

until_true started "$pc" && until_true started "$server" || { echo "The containers do not start." >&2; exit 1; }
docker exec -d "$server" sh -c "sh /src/tools/vpn/server.sh $net.2 > /tmp/log 2>&1"
on_pc sh -c '/src/packaging/build.sh 0.0.1 /tmp/out >/dev/null && for p in desktop pc; do dpkg-deb -x /tmp/out/lychee-${p}_0.0.1_all.deb /tmp/root; done
    cp -a /tmp/root/usr/libexec /tmp/root/usr/share /usr/ && cp -a /tmp/root/usr/lib/. /usr/lib/ && cp /tmp/root/etc/sudoers.d/* /etc/sudoers.d/
    systemctl daemon-reload
    umount /etc/resolv.conf
    printf "[device]\nmanaged=1\n[ifupdown]\nmanaged=true\n" > /etc/NetworkManager/conf.d/test.conf
    # What an administrator at the screen may do, from the rules of NetworkManager and Debian
    cat > /etc/polkit-1/rules.d/10-test.rules
    systemctl restart polkit NetworkManager; nm-online -q -t 5 -s || true' <<'E'
polkit.addRule(function(action, subject) {
    if (subject.user == "tester" && ["org.freedesktop.NetworkManager.settings.modify.system", "org.freedesktop.NetworkManager.settings.modify.own",
        "org.freedesktop.NetworkManager.network-control"].indexOf(action.id) >= 0) return polkit.Result.YES;
});
E
on_pc sh -c "nmcli -t connection add type ethernet con-name Home ifname eth0 ipv4.method manual ipv4.addresses $net.3/24 ipv4.gateway $net.2 ipv4.dns $net.2 \
    ipv6.method manual ipv6.addresses $net6:3/64 ipv6.gateway $net6:2 && nmcli --wait 10 connection up Home" >/dev/null
at_home_now() { [ "$(visit)" = "$at_home" ] && [ "$(who)" = home ]; }
until_true at_home_now || { no "the test network" "$(visit) $(who)"; on_server cat /tmp/log; exit 1; }

if [ "$part" = keys ]; then
echo "-- the root helper for certificates"
id=11111111-2222-3333-4444-555555555555; there="/var/lib/lychee/vpn/$id"
on_server cat /root/k/ca | on_pc sh -c 'cat > /root/ca; chmod 600 /root/ca'
ask() { on_pc python3 -c 'import json,sys; print(json.dumps({"uuid": sys.argv[1], "files": {sys.argv[2]: sys.argv[3].replace("CA", open("/root/ca").read())}}))' "$@"; }
store() { ask "$@" | helper store; }
gone() { echo "{\"uuid\": \"$id\"}" | helper remove; }
nonsense() { echo '[[[' | helper store; }
works "a real certificate" store "$id" ca CA
fails "somebody who is no administrator cannot use it" docker exec -i -u nobodyspecial "$pc" sudo -n /usr/libexec/lychee/lychee-vpn store
fails "other words are refused" helper store x
fails "a certificate that is there is not replaced" store "$id" ca CA
other=11111111-2222-3333-4444-666666666666
fails "a path as number" store ../../../etc/cron.d ca CA
fails "a number with something after it" store "$other
x" ca CA
fails "a file with another name" store "$other" ../ca CA
fails "text that is no certificate" store "$other" ca "root::0:0::/:/bin/sh"
fails "text before a certificate" store "$other" ca "* * * * * root id
CA"
fails "a certificate where a key belongs" store "$other" key CA
fails "nonsense" nonsense
works "the same number with a real certificate is fine" store "$other" ca CA
same "nothing else was written" "$id $other " "$(on_pc sh -c 'ls /var/lib/lychee/vpn | tr "\n" " "')"
same "only root can read it" "700 root 700 root 600 root" "$(on_pc stat -c '%a %U' /var/lib/lychee/vpn "$there" "$there/ca.pem" | tr '\n' ' ' | sed 's/ $//')"
fails "… really" me cat "$there/ca.pem"
on_pc nmcli connection add type dummy ifname d0 con-name d0 connection.uuid "$id" >/dev/null
fails "of a VPN that is there it is not deleted" gone
on_pc nmcli connection delete "$id" >/dev/null
works "of one that is gone it is" gone
fails "… really" on_pc test -e "$there"
fi

if [ "$part" = wireguard ]; then
for f in four both halves part silent; do file $f.conf; done
echo "-- adding"
out="$(settings add /home/tester/vpn/four.conf)"
has "a file with commands is added" "four is added." "$out"
has "… and says what is left out" "left out: PostUp,PreDown" "$out"
same "only root can read the connection" "600 root" "$(on_pc sh -c 'stat -c "%a %U" /etc/NetworkManager/system-connections/four*')"
fails "somebody else does not get the key" docker exec -u nobodyspecial "$pc" sh -c 'nmcli -s -g wireguard.private-key connection show four | grep .'
for f in both halves part silent; do settings add /home/tester/vpn/$f.conf >/dev/null; done

echo "-- IPv4 only, through a VPN that takes everything"
same "nothing goes around it before" "$at_home" "$(visit)"
around >/dev/null
has "connect" "Connected to four." "$(settings connect four)"
has "Settings shows it" "four|WireGuard|on|all|dns" "$(settings list)"
same "the top bar gets what it looks for (shell/Vpn.qml)" "wireguard:activated:four" "$(me nmcli -t -f TYPE,STATE,NAME connection show --active | grep wireguard)"
same "IPv4 goes through the VPN, IPv6 is unreachable at once" "10.9.0.3 none" "$(visit)"
same "names are asked of the VPN" vpn "$(who)"
same "nothing went around it" "web4=0 web6=0 dns=0 " "$(around)"
works "the own network stays reachable, IPv4" on_pc ping -c1 -W2 "$net.2"
works "… and IPv6" on_pc ping -6 -c1 -W2 "$net6:2"
fails "the commands in the file never ran" on_pc test -e /tmp/hacked
echo "-- IPv4 and IPv6: one VPN at a time"
has "connect to another" "Connected to both." "$(settings connect both)"
has "the first is off" "four|WireGuard|off" "$(settings list)"
same "both through the VPN" "10.9.0.2 fd99::2" "$(visit)"
same "names" vpn "$(who)"
same "nothing went around it" "web4=0 web6=0 dns=0 " "$(around)"

echo "-- the firewall"
docker exec -d "$pc" python3 -B /src/tools/firewall/net.py answer
probe() { on_server python3 -B /src/tools/firewall/net.py probe "$@" 2>&1; }
until_true on_pc python3 -c 'import socket; socket.create_connection(("127.0.0.1", 8080), 1)'
printf '10.9.0.2 inside\nfd99::2 inside\n' | on_server sh -c 'cat >> /etc/hosts'
same "without it the VPN can reach a server on the computer" "8080 open open" "$(probe inside 8080)"
works "on" me sudo -n /usr/libexec/lychee/lychee-firewall on
same "with it, not" "8080 dropped dropped; 9999/udp dropped dropped; 445 dropped dropped; " "$(probe inside 8080 9999/udp 445 | sed 's/$/; /' | tr -d '\n')"
same "the VPN still works" "10.9.0.2 fd99::2 vpn" "$(visit) $(who)"
settings disconnect both >/dev/null
has "connecting with the firewall on" "Connected to both." "$(settings connect both)"
same "it works" "10.9.0.2 fd99::2 vpn" "$(visit) $(who)"

echo "-- a server on IPv6, and everything in two halves"
around >/dev/null
has "connect" "Connected to halves." "$(settings connect halves)"
same "through the VPN" "10.9.0.3 none vpn" "$(visit) $(who)"
same "nothing went around it" "web4=0 web6=0 dns=0 " "$(around)"
echo "-- only a part"
has "connect" "Connected to part." "$(settings connect part)"
has "Settings shows it" "part|WireGuard|on|part|" "$(settings list)"
same "the rest goes as before" "$at_home home" "$(visit) $(who)"
works "the network of the VPN is there" on_pc ping -c1 -W2 10.9.0.1
echo "-- a server that does not answer"
has "it says so" "FAILED The server of the VPN does not answer" "$(settings connect silent)"
has "and is off again" "silent|WireGuard|off" "$(settings list)"
same "so the internet works" "$at_home home" "$(visit) $(who)"
echo "-- removing"
for f in four both halves part silent; do settings remove $f >/dev/null; done
same "all gone" "" "$(settings list)"
same "also on the disk" "Home.nmconnection" "$(on_pc ls /etc/NetworkManager/system-connections)"
same "no rules or cards are left" "0 0" "$(on_pc sh -c '(ip rule; ip -6 rule) | grep -c -i 4c79; ip link | grep -c wg-' | tr '\n' ' ' | sed 's/ $//')"
on_server cat /root/k/c /root/k/c2 /root/k/p | on_pc sh -c 'cat > /root/secret'
fails "no key in the log" on_pc sh -c 'journalctl --no-pager | grep -F -f /root/secret'
fi

if [ "$part" = openvpn ]; then
for f in one.ovpn two.ovpn three.ovpn cli.crt cli.key keypass password; do file $f; done
v=/home/tester/vpn
echo "-- a certificate in the file"
out="$(settings add $v/one.ovpn)"
has "a file with commands is added" "one is added." "$out"
has "… and says what is left out" "left out: script-security,up,plugin" "$out"
around >/dev/null
has "connect" "Connected to one." "$(settings connect one)"
has "Settings shows it" "one|OpenVPN|on|all|dns" "$(settings list)"
same "IPv4 through the VPN, IPv6 is unreachable at once" "10.8.1.2 none" "$(visit)"
same "names" vpn "$(who)"
same "nothing went around it" "web4=0 web6=0 dns=0 " "$(around)"
echo "-- the firewall"
docker exec -d "$pc" python3 -B /src/tools/firewall/net.py answer
probe() { on_server python3 -B -c 'import socket,sys
try: socket.create_connection(("10.8.1.2", 8080), 1.5); print("open")
except OSError: print("closed")'; }
until_true on_pc python3 -c 'import socket; socket.create_connection(("127.0.0.1", 8080), 1)'
same "without it the VPN can reach a server on the computer" open "$(probe)"
works "on" me sudo -n /usr/libexec/lychee/lychee-firewall on
same "with it, not" closed "$(probe)"
echo "-- files next to it, a key with a password, a server on IPv6"
has "a wrong password for the key" "two is added." "$(settings add $v/two.ovpn keypass=$v/password)"
has "… does not connect" FAILED "$(settings connect two)"
settings remove two >/dev/null
has "the right one" "two is added." "$(settings add $v/two.ovpn keypass=$v/keypass)"
around >/dev/null
has "connect" "Connected to two." "$(settings connect two)"
same "both through the VPN" "10.8.2.2 fd98:2::1000" "$(visit)"
same "names" vpn "$(who)"
same "nothing went around it" "web4=0 web6=0 dns=0 " "$(around)"
echo "-- a user name and password"
third() { visit | sed 's/^10\.8\.3\.[0-9]*/10.8.3.x/'; }     # a new address each time
has "nothing filled in" "FAILED Fill in the user name" "$(settings add $v/three.ovpn)"
settings add $v/three.ovpn user=anna password=$v/keypass >/dev/null
has "a wrong password says so" "does not accept the user name or password" "$(settings connect three)"
settings remove three >/dev/null
settings add $v/three.ovpn user=anna password=$v/password >/dev/null
has "the right one, over TCP" "Connected to three." "$(settings connect three)"
same "all traffic, though the server names a part" "10.8.3.x none" "$(third)"
has "it says that names are asked outside the VPN" "three|OpenVPN|on|all|no-dns" "$(settings list)"
has "only the VPN's own network" "Connected to three." "$(settings part three)"
same "the website is in it, the rest goes as before" "10.8.3.x $net6:3 home" "$(third) $(who)"
has "and back" "Connected to three." "$(settings all three)"
same "all traffic" "10.8.3.x none" "$(third)"
echo "-- keys"
same "only root can read the certificates" "" "$(on_pc find /var/lib/lychee/vpn ! -user root -o -type f ! -perm 600 -o -type d ! -perm 700)"
on_server cat /root/k/password /root/k/keypass | on_pc sh -c 'cat > /root/secret'
fails "no password on a command line" on_pc sh -c 'cat /proc/[0-9]*/cmdline | tr "\0" "\n" | grep -a -F -f /root/secret'
fails "or in the log" on_pc sh -c 'journalctl --no-pager | grep -F -f /root/secret'
for f in one two three; do settings remove $f >/dev/null; done
same "all gone, the certificates too" "" "$(settings list)$(on_pc ls /var/lib/lychee/vpn)"
same "and home again" "$at_home home" "$(visit) $(who)"
fi

if [ "$part" = page ]; then
for f in both.conf one.ovpn three.ovpn password; do file $f; done
echo "-- the page, with pretend clicks"
me env QT_QPA_PLATFORM=offscreen python3 -B /src/tools/vpn/page.py 2>&1 || no "the page"
fi

if [ "$part" = install ]; then
echo "-- a computer that does not have OpenVPN yet"
file one.ovpn
on_pc sh -c 'apt-get purge -y -q network-manager-openvpn openvpn' >/dev/null 2>&1
fails "it is gone" on_pc test -e /usr/lib/NetworkManager/VPN/nm-openvpn-service.name
docker network connect bridge "$pc"        # to the real internet, for apt
on_pc sh -c 'nmcli device set eth1 managed no; ip route del default; ip route add default via "$(ip -4 -o addr show eth1 | sed -E "s/.* inet ([0-9.]+)\.[0-9]+\/.*/\1.1/")"; echo nameserver 1.1.1.1 > /etc/resolv.conf; apt-get update -q' >/dev/null 2>&1
has "adding a file installs it" "one is added." "$(settings add /home/tester/vpn/one.ovpn)"
docker network disconnect bridge "$pc"
on_pc nmcli --wait 10 connection up Home >/dev/null
has "and it connects without a restart" "Connected to one." "$(settings connect one)"
same "through the VPN" "10.8.1.2 none vpn" "$(visit) $(who)"
fi

[ "$bad" -eq 0 ] && echo "All good." || { echo "$bad failed."; exit 1; }
