#!/bin/sh
# The other side of tools/vpn-test.sh, in a container of its own: the router and DNS server at
# home, a "website" behind it (203.0.113.1 and 2001:db8:1::1) that tells who visits, and the VPN
# servers. All keys are made here, now, and go away with the container. The files a provider
# would give are put in /root/give.
#
#   server.sh <address at home>
set -e
umask 077; home="$1"; k=/root/k; give=/root/give
mkdir -p $k $give; cd $k
systemctl stop NetworkManager 2>/dev/null || true
sysctl -qw net.ipv4.ip_forward=1 net.ipv6.conf.all.forwarding=1
ip link add web type dummy; ip link set web up
for a in 203.0.113.1/24 198.51.100.1/24; do ip addr add $a dev web; done
for a in 2001:db8:1::1/64 2001:db8:2::1/64; do ip -6 addr add $a dev web nodad; done

# Counts what goes around the VPN: to the website, or a DNS question, straight from the cable
nft -f - <<'N'
table inet around {
    counter web4 {}
    counter web6 {}
    counter dns {}
    chain in {
        type filter hook prerouting priority -300;
        iif eth0 ip daddr 203.0.113.0/24 counter name web4
        iif eth0 ip6 daddr 2001:db8:1::/64 counter name web6
        iif eth0 udp dport 53 counter name dns
    }
}
N

# ---- WireGuard: wg0 with IPv4 and IPv6 inside, for two computers' keys
wg genkey > s; wg genkey > c; wg genkey > c2; wg genpsk > p
ip link add wg0 type wireguard; ip addr add 10.9.0.1/24 dev wg0; ip -6 addr add fd99::1/64 dev wg0 nodad
wg set wg0 listen-port 51820 private-key s \
    peer "$(wg pubkey < c)" preshared-key p allowed-ips 10.9.0.2/32,fd99::2/128 \
    peer "$(wg pubkey < c2)" allowed-ips 10.9.0.3/32
ip link set wg0 up
conf() {        # conf <name> <key> <address> <allowed> <endpoint> <extra lines of Interface>
    {
        printf '# made for the test\n[Interface]\nPrivateKey = %s\nAddress = %s\n%b\n' "$(cat "$2")" "$3" "$6"
        printf '[Peer]\nPublicKey = %s\nAllowedIPs = %s\nEndpoint = %s\n' "$(wg pubkey < s)" "$4" "$5"
        [ "$2" != c ] || printf 'PresharedKey = %s\n' "$(cat p)"
    } > "$give/$1.conf"
}
dns="DNS = 10.9.0.1"
conf four c2 10.9.0.3/32 "0.0.0.0/0, ::/0" 198.51.100.1:51820 "$dns\nPostUp = touch /tmp/hacked; id\nPreDown = touch /tmp/hacked"
conf both c "10.9.0.2/32, fd99::2/128" "0.0.0.0/0, ::/0" 198.51.100.1:51820 "$dns"
conf halves c2 10.9.0.3/32 "0.0.0.0/1, 128.0.0.0/1" "[2001:db8:2::1]:51820" "$dns"
conf part c "10.9.0.2/32, fd99::2/128" "10.9.0.0/24, fd99::/64" 198.51.100.1:51820 ""
conf silent c2 10.9.0.3/32 0.0.0.0/0 198.51.100.1:51999 "$dns"

# ---- OpenVPN: 1 with a certificate, IPv4 only; 2 also IPv6; 3 with a user name, and only its own network
q="-newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -days 30"
openssl req -x509 $q -nodes -subj /CN=testca -keyout cak -out ca 2>/dev/null
sign() {
    openssl req $q -nodes -subj "/CN=$1" -keyout "$1.key" -out r 2>/dev/null
    printf 'extendedKeyUsage=%s\nkeyUsage=digitalSignature\n' "$2" > x
    openssl x509 -req -in r -CA ca -CAkey cak -CAcreateserial -days 30 -extfile x -out "$1.crt" 2>/dev/null
}
sign srv serverAuth; sign cli clientAuth
openssl rand -hex 12 > keypass; openssl rand -base64 12 | sed 's/^/a b"$/' > password
openssl pkcs8 -topk8 -in cli.key -out cli.locked -passout file:keypass
openvpn --genkey tls-crypt tc
printf '#!/bin/sh\n[ "$(head -1 "$1")" = anna ] && [ "$(sed -n 2p "$1")" = "$(cat %s/password)" ]\n' $k > check; chmod 700 check
serve() {
    n=$1; shift
    openvpn --daemon --log $k/log$n --dev tun1$n --dev-type tun --port 119$n --topology subnet --server 10.8.$n.0 255.255.255.0 \
        --ca $k/ca --cert $k/srv.crt --key $k/srv.key --dh none --tls-crypt $k/tc --keepalive 5 20 --script-security 2 "$@"
}
serve 1 --proto udp --local 198.51.100.1 --push "redirect-gateway def1" --push "dhcp-option DNS 10.8.1.1"
serve 2 --proto udp6 --local 2001:db8:2::1 --push "redirect-gateway def1 ipv6" --server-ipv6 fd98:2::/64 --push "dhcp-option DNS 10.8.2.1"
serve 3 --proto tcp-server --local 198.51.100.1 --push "route 203.0.113.0 255.255.255.0" --auth-user-pass-verify $k/check via-file --verify-client-cert none
tag() { echo "<$1>"; cat "$2"; echo "</$1>"; }
ovpn() { printf 'client\ndev tun\nnobind\npersist-key\nremote %s\nremote-cert-tls server\n' "$1"; tag ca ca; tag tls-crypt tc; }
{ ovpn "198.51.100.1 1191 udp"; printf 'script-security 2\nup "/tmp/evil.sh now"\nplugin /tmp/evil.so\n'; tag cert cli.crt; tag key cli.key; } > $give/one.ovpn
{ ovpn "2001:db8:2::1 1192 udp6"; printf 'cert certs/cli.crt\nkey "C:\\\\VPN\\\\cli.key"\n'; } > $give/two.ovpn
cp cli.crt $give/; cp cli.locked $give/cli.key; cp keypass password $give/
{ ovpn "198.51.100.1 1193 tcp"; echo "auth-user-pass /etc/hostname"; } > $give/three.ovpn

# ---- names: who was asked is in the answer
name() { dnsmasq --no-resolv --no-hosts --bind-interfaces --listen-address="$1" --except-interface=lo --address=/who.test/"$2" --pid-file=/run/dns-"$2"; }
sleep 0.5
name "$home" 192.0.2.10; name 10.9.0.1 192.0.2.20; name 10.8.1.1 192.0.2.20; name 10.8.2.1 192.0.2.20
exec python3 -B /src/tools/vpn/net.py website
