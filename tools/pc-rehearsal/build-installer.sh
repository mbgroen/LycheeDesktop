#!/bin/sh
# Makes the installer for the rehearsal from a Debian netinst disc: its kernel,
# and its initrd with our answers, the login key and the watchdog added.
# Needs no root. Runs on Linux (cpio, dpkg-deb, xz).
#
#   build-installer.sh DISC OUTPUT
#
# DISC is the folder where the disc is mounted. From the environment:
#   KEYS      file with the public SSH keys that may log in
#   IFACE     network interface to use
#   NAME      name of the computer on the network
#   ESSID     Wi-Fi name; leave out for a cable
#   PSK       Wi-Fi password
#   NET_SECONDS, TOTAL_SECONDS  see watchdog.sh
# The result in OUTPUT holds the Wi-Fi password: keep it private.
set -eu
umask 077

disc=$1
out=$2
here=$(cd "$(dirname "$0")" && pwd)
: "${KEYS:?}" "${IFACE:?}" "${NAME:?}"

fail() { echo "build-installer: $*" >&2; exit 1; }
[ -f "$disc/install.amd/vmlinuz" ] || fail "$disc is not a Debian amd64 disc"
[ -s "$KEYS" ] || fail "no SSH keys in $KEYS"
kernel=$(ls "$disc"/pool/main/l/linux-signed-amd64/linux-image-[0-9]*-amd64_*.deb | head -n1)
[ -f "$kernel" ] || fail "no kernel package on the disc"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
add=$work/add
# These folders are unpacked over the installer's own: they need normal
# permissions, or its services cannot read /usr and /etc.
umask 022
mkdir -p "$add/.ssh" "$add/etc" \
    "$add/usr/lib/debian-installer-startup.d" "$add/usr/lib/lychee-watchdog" \
    "$add/usr/lib/firmware"

{
    cat "$here/preseed.cfg"
    printf 'd-i netcfg/choose_interface select %s\n' "$IFACE"
    printf 'd-i netcfg/get_hostname string %s\n' "$NAME"
    printf 'd-i netcfg/hostname string %s\n' "$NAME"
    if [ -n "${ESSID:-}" ]; then
        printf 'd-i netcfg/wireless_show_essids select manual\n'
        printf 'd-i netcfg/wireless_essid string %s\n' "$ESSID"
        printf 'd-i netcfg/wireless_essid_again string %s\n' "$ESSID"
        printf 'd-i netcfg/wireless_security_type select wpa\n'
        printf 'd-i netcfg/wireless_wpa string %s\n' "${PSK:?}"
    fi
} >"$add/preseed.cfg"

cp "$KEYS" "$add/.ssh/authorized_keys"
chmod 700 "$add/.ssh"
chmod 644 "$add/.ssh/authorized_keys"
{
    echo "NET_SECONDS=${NET_SECONDS:-600}"
    echo "TOTAL_SECONDS=${TOTAL_SECONDS:-1800}"
} >"$add/etc/lychee-rehearsal.conf"
# /lib is a link to /usr/lib in the installer: only add below usr/.
cp "$here/watchdog.sh" "$add/usr/lib/debian-installer-startup.d/S34lychee-rehearsal"
chmod 755 "$add/usr/lib/debian-installer-startup.d/S34lychee-rehearsal"

# The hardware watchdog of Intel chipsets is not in the installer.
dpkg-deb -x "$kernel" "$work/kernel"
for m in watchdog mfd-core lpc_ich intel_pmc_bxt iTCO_vendor_support iTCO_wdt; do
    f=$(find "$work/kernel" -name "$m.ko.xz" | head -n1)
    [ -n "$f" ] || continue
    xz -dc "$f" >"$add/usr/lib/lychee-watchdog/$m.ko"
done
[ -f "$add/usr/lib/lychee-watchdog/iTCO_wdt.ko" ] || fail "no watchdog module in $kernel"

# Wi-Fi firmware for Intel cards, so it is there before the installer looks.
for deb in "$disc"/firmware/firmware-iwlwifi_*.deb; do
    [ -f "$deb" ] || continue
    dpkg-deb -x "$deb" "$work/firmware"
    find "$work/firmware" -name 'iwlwifi-6000g2a-*' -exec cp {} "$add/usr/lib/firmware/" \;
done

chmod 600 "$add/preseed.cfg"

umask 077
mkdir -p "$out"
cp "$disc/install.amd/vmlinuz" "$out/vmlinuz"
cp "$disc/install.amd/initrd.gz" "$work/initrd.gz"
chmod u+w "$work/initrd.gz"
# Linux unpacks archives one after another, so ours can simply follow Debian's.
(cd "$add" && find . -mindepth 1 | cpio -o -H newc -R 0:0 --quiet) | gzip -9 >"$work/add.gz"
cat "$work/initrd.gz" "$work/add.gz" >"$out/initrd.gz"
echo "build-installer: made $out/vmlinuz and $out/initrd.gz"
