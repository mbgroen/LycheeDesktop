# Run by tools/raspi-settings-test.sh in the container, as root: session/lychee-advanced.
bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: '$2', not '$3'"; bad=1; fi; }
boot=/boot/firmware
get() { raspi-config nonint "get_$1"; }
# The helper with a pretend computer: what "has" answers is in /tmp/has
mkdir -p /pretend/session /pretend/apps/common
cp /lychee/session/lychee-advanced /pretend/session/
printf 'import sys\nsys.exit(sys.argv[2] not in open("/tmp/has").read().split())\n' > /pretend/apps/common/hardware.py
helper() { sh /pretend/session/lychee-advanced "$@" >/tmp/out 2>&1; }
start() {
    printf 'dtoverlay=vc4-kms-v3d\nhdmi_enable_4kp60=1\n[all]\n' > $boot/config.txt
    echo "console=tty1 root=PARTUUID=1-02 rootwait" > $boot/cmdline.txt
}
mkdir -p /etc/systemd/network /etc/default; echo 'FIRMWARE_RELEASE_STATUS="default"' > /etc/default/rpi-eeprom-update

echo "gpio bootloader composite" > /tmp/has; start
helper serial-login on;  is "serial login, and its port" "$? $(get serial_cons) $(grep -c enable_uart=1 $boot/config.txt)" "0 0 1"
helper serial-login off; is "no serial login" "$? $(get serial_cons)" "0 1"
is "cmdline.txt is one line, as it was" "$(cat $boot/cmdline.txt)" "console=tty1 root=PARTUUID=1-02 rootwait"
helper net-names classic; is "eth0" "$? $(get net_names)" "0 1"
helper net-names own;     is "enx…" "$? $(get net_names)" "0 0"
helper two-bootloaders on; is "refused before generation 5" "$? $(grep -c nospi10 $boot/config.txt)" "2 0"
helper composite on;  is "analogue video" "$? $(get composite)" "0 0"
helper composite off; is "and HDMI again" "$? $(get composite)" "0 1"
helper beta on;  is "test versions" "$? $(grep -c '^deb .* beta$' /etc/apt/sources.list.d/beta.list)" "0 1"
echo 'FIRMWARE_RELEASE_STATUS="latest"' > /etc/default/rpi-eeprom-update
helper beta off; is "the normal ones, also of the bootloader" "$? $(ls /etc/apt/sources.list.d | grep -c beta) $(cat /etc/default/rpi-eeprom-update)" '0 0 FIRMWARE_RELEASE_STATUS="default"'

# A Pi 5 as raspi-config sees it
printf 'Revision\t: d04170\n' > /tmp/cpuinfo
sed 's|/proc/cpuinfo|/tmp/cpuinfo|g' /usr/bin/raspi-config > /usr/local/bin/raspi-config; chmod +x /usr/local/bin/raspi-config
echo "gpio pi5 bootloader" > /tmp/has; start
helper two-bootloaders on;  is "two bootloaders" "$? $(get ab_firmware)" "0 0"
helper two-bootloaders off; is "one bootloader" "$? $(get ab_firmware)" "0 1"
helper composite on; is "refused without the connector" "$?" 2
rm /usr/local/bin/raspi-config

# Administrator without a password
useradd -m -G sudo anna; useradd -m ben; useradd -m -G sudo cleo; echo "anna:pass" | chpasswd
sudo -u anna true 2>/dev/null
free() { su anna -c "sudo -n -k true" 2>/dev/null && echo yes || echo no; }
is "sudo asks anna" "$(free)" no
SUDO_USER=anna helper admin-password never; is "anna: never" "$? $(free) $(stat -c %a /etc/sudoers.d/010_anna-nopasswd)" "0 yes 440"
is "the rules are right" "$(visudo -c >/dev/null 2>&1; echo $?)" 0
SUDO_USER=anna helper admin-password ask; is "anna: asked again" "$? $(free)" "0 no"
SUDO_USER=ben helper admin-password never; is "refused: ben is no administrator" "$? $(ls /etc/sudoers.d | grep -c ben)" "2 0"
SUDO_USER=cleo helper admin-password ask; is "refused: cleo has no password" "$? $(cat /tmp/out)" "2 no-password"
for who in "" root "a b" "../x" "a.b" "-u"; do SUDO_USER="$who" helper admin-password never; is "refused: '$who'" "$?" 2; done
is "no rule is left" "$(ls /etc/sudoers.d | grep -c nopasswd)" 0
# The rules of the package: everything but "never" without a password
cp /lychee/session/lychee-advanced.sudoers /etc/sudoers.d/lychee; chmod 440 /etc/sudoers.d/lychee
mkdir -p /usr/libexec/lychee; printf '#!/bin/sh\necho ran\n' > /usr/libexec/lychee/lychee-advanced; chmod +x /usr/libexec/lychee/lychee-advanced
may() { su anna -c "sudo -n -k /usr/libexec/lychee/lychee-advanced $1" 2>/dev/null || echo asks; }
is "the switches need no password" "$(may 'beta on')" ran
is "administrator without a password does" "$(may 'admin-password never')" asks
is "nor with something behind it" "$(may 'admin-password ask never')" asks
rm /etc/sudoers.d/lychee
for wrong in "x on" "beta x" "beta" "" "beta on x"; do helper $wrong; is "refused: $wrong" "$?" 2; done
exit $bad
