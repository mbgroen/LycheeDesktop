# Run by tools/raspi-settings-test.sh in the container, as root.
bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: '$2', not '$3'"; bad=1; fi; }
mkdir -p /boot/firmware /etc/profile.d /etc/apt/apt.conf.d
echo "dtparam=audio=on" > /boot/firmware/config.txt
for c in systemctl journalctl iw; do printf '#!/bin/sh\necho %s "$@" >> /tmp/asked\n' $c > /usr/local/bin/$c; chmod +x /usr/local/bin/$c; done
printf '#!/bin/sh\necho ext4\n' > /usr/local/bin/findmnt; chmod +x /usr/local/bin/findmnt     # a container is an overlay itself
helper() { sh /lychee/session/lychee-system "$@" >/tmp/out 2>&1; }
get() { raspi-config nonint "get_$1"; }
proxy() { sh -c '. /etc/profile.d/proxy.sh; echo "$http_proxy $https_proxy $HTTPS_PROXY $no_proxy"'; }

helper wifi-saving off; is "Wi-Fi: no saving" "$? $(get wifi_power_save)" "0 0"
helper wifi-saving on;  is "Wi-Fi: saving" "$? $(get wifi_power_save)" "0 1"
helper link-local on;   is "an address of its own" "$? $(get link_local_fallback)" "0 1"
helper link-local off;  is "and not" "$? $(get link_local_fallback)" "0 0"

p=http://proxy.example.com:8080
helper proxy $p localhost,.local; is "proxy" "$? $(proxy)" "0 $p $p $p localhost,.local"
is "apt uses it" "$(grep -c "$p" /etc/apt/apt.conf.d/01proxy)" 2
helper proxy http://10.0.0.1:3128 ""; is "another one, without exceptions" "$? $(proxy)" "0 http://10.0.0.1:3128 http://10.0.0.1:3128 http://10.0.0.1:3128 "
is "apt has only the new one" "$(grep -c Proxy /etc/apt/apt.conf.d/01proxy)" 2
before="$(cat /etc/profile.d/proxy.sh /etc/apt/apt.conf.d/01proxy)"
nl='
'
for wrong in 'http://a";id;"' "http://a${nl}touch /tmp/x" 'http://$(id)' 'http://`id`' 'proxy:80' 'http://' 'ftp://a' 'http://me:secret@a:80' 'http://a b' ''; do
    helper proxy "$wrong"; is "refused: $(echo "$wrong" | tr '\n' ' ')" "$?" 2
done
helper proxy http://a:80 "x\";id;\""; is "refused: strange exceptions" "$?" 2
helper proxy http://a:80 "x${nl}id"; is "refused: exceptions on two lines" "$?" 2
is "and nothing changed" "$(cat /etc/profile.d/proxy.sh /etc/apt/apt.conf.d/01proxy)" "$before"
helper proxy off; is "no proxy" "$? $(proxy)" "0    "
is "nor for apt" "$(grep -c Proxy /etc/apt/apt.conf.d/01proxy)" 0

storage() { cat /etc/systemd/journald.conf.d/*.conf | grep -E "^(Storage|System)" | tr '\n' ' '; }
helper logs keep;   is "logs are kept, at most 200 MB" "$? $(storage)" "0 Storage=persistent SystemMaxUse=200M "
helper logs forget; is "logs only in memory" "$? $(storage)" "0 Storage=volatile "
helper logs x;      is "refused: logs x" "$?" 2
is "the journal hears it" "$(grep -c "restart systemd-journald" /tmp/asked)" 2
helper led on;      is "no light here: it says so" "$?" 2

# The name of the Pi, from Setup (there is no person here yet); raspi-config writes these two files
export MOCK_HOSTNAME_FILE=/tmp/hostname MOCK_HOSTS_FILE=/tmp/hosts
echo raspberrypi > /tmp/hostname; printf '127.0.0.1\tlocalhost\n127.0.1.1\traspberrypi\n' > /tmp/hosts
setup() { sh /lychee/session/lychee-setup "$@" >/tmp/out 2>&1; }
setup hostname pi-kitchen; is "Setup: the name of the Pi" "$? $(cat /tmp/hostname) $(awk '/127.0.1.1/ { print $2 }' /tmp/hosts)" "0 pi-kitchen pi-kitchen"
is "and name.local follows" "$(grep -c "try-restart.*avahi-daemon" /tmp/asked)" 1
setup hostname "-x;id"; is "refused: a strange name" "$? $(cat /tmp/hostname)" "2 pi-kitchen"
exit $bad
