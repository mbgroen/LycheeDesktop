#!/bin/sh
# Makes the installer from a Debian netinst disc: its kernel, and its initrd
# with our answers, the login key and the scripts of this folder added.
# Needs no root. Runs on Linux and macOS.
#
#   build-installer.sh DISC OUTPUT
#
# DISC is the folder with the contents of the disc. From the environment:
#   KEYS       file with the public SSH keys that may log in
#   IFACE      network interface to use
#   NAME       name of the computer on the network
#   ESSID      Wi-Fi name; leave out for a cable
#   PSK        Wi-Fi password
#   PRODUCT    model of the computer; the installer refuses any other
#   ESP_UUID   UUID of its EFI partition, where OUTPUT will be
#   USERNAME   user to make, who may use sudo
#   USERHASH   the password of that user, encrypted (openssl passwd -6)
#   TIMEZONE   for example Europe/Amsterdam
#   SWAP_MB    size of the swap partition
#   NET_SECONDS, WAIT_SECONDS  see guard.sh
#   EXTRA      more words for the kernel
# The result in OUTPUT holds the Wi-Fi password: keep it private.
set -eu
umask 077

disc=$1
out=$2
here=$(cd "$(dirname "$0")" && pwd)
: "${KEYS:?}" "${IFACE:?}" "${NAME:?}" "${PRODUCT:?}" "${ESP_UUID:?}"
: "${USERNAME:?}" "${USERHASH:?}" "${TIMEZONE:?}" "${SWAP_MB:?}"

fail() { echo "build-installer: $*" >&2; exit 1; }
[ -f "$disc/install.amd/vmlinuz" ] || fail "$disc is not a Debian amd64 disc"
[ -s "$KEYS" ] || fail "no SSH keys in $KEYS"
kernel=$(ls "$disc"/pool/main/l/linux-signed-amd64/linux-image-[0-9]*-amd64_*.deb | head -n1)
[ -f "$kernel" ] || fail "no kernel package on the disc"
undeb() {
    if command -v dpkg-deb >/dev/null; then
        dpkg-deb -x "$1" "$2"
    else
        mkdir -p "$2" && bsdtar -xOf "$1" 'data.tar*' | bsdtar -xf - -C "$2"
    fi
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
add=$work/add
lib=$add/usr/lib/lychee
# These folders are unpacked over the installer's own: they need normal
# permissions, or its services cannot read /usr and /etc.
umask 022
# /lib, /bin and /sbin are links to /usr in the installer: only add below usr/.
mkdir -p "$add/.ssh" "$add/etc" "$add/usr/bin" "$lib/watchdog" "$lib/installed" \
    "$add/usr/lib/debian-installer-startup.d" "$add/usr/lib/partman/init.d" \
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
    printf 'd-i passwd/user-fullname string %s\n' "$USERNAME"
    printf 'd-i passwd/username string %s\n' "$USERNAME"
    printf 'd-i passwd/user-password-crypted password %s\n' "$USERHASH"
    printf 'd-i time/zone string %s\n' "$TIMEZONE"
    # The firmware by name: ours is already loaded, so the installer does not
    # notice that the computer needs it.
    printf 'd-i pkgsel/include string sudo wpasupplicant iw firmware-iwlwifi\n'
    # $reusemethod: the EFI partition that is there, not formatted.
    printf 'd-i partman-auto/expert_recipe string lychee ::'
    printf ' 500 600 1024 free $iflabel{ gpt } $reusemethod{ } method{ efi } format{ } .'
    printf ' 4000 10000 -1 ext4 $primary{ } method{ format } format{ }'
    printf ' use_filesystem{ } filesystem{ ext4 } mountpoint{ / } .'
    printf ' %s %s %s linux-swap $primary{ } method{ swap } format{ } .\n' "$SWAP_MB" "$SWAP_MB" "$SWAP_MB"
} >"$add/preseed.cfg"

cp "$KEYS" "$add/.ssh/authorized_keys"
chmod 700 "$add/.ssh"
chmod 644 "$add/.ssh/authorized_keys"
{
    echo "NET_SECONDS=${NET_SECONDS:-600}"
    echo "WAIT_SECONDS=${WAIT_SECONDS:-1800}"
    echo "PRODUCT='$PRODUCT'"
    echo "ESP_UUID='$ESP_UUID'"
    echo "USERNAME='$USERNAME'"
    [ -n "${ESSID:-}" ] && echo "WIFI=yes" || echo "WIFI=no"
} >"$add/etc/lychee-install.conf"

cp "$here/guard.sh" "$add/usr/lib/debian-installer-startup.d/S34lychee-guard"
cp "$here/installer/lychee-go" "$add/usr/bin/lychee-go"
cp "$here/installer/gate.sh" "$lib/gate"
cp "$here/installer/late.sh" "$lib/late"
cp "$here/installer/wipe.sh" "$add/usr/lib/partman/init.d/60lychee-wipe"
cp "$here"/installed/* "$lib/installed/"
chmod 755 "$add/usr/lib/debian-installer-startup.d/S34lychee-guard" "$add/usr/bin/lychee-go" \
    "$lib/gate" "$lib/late" "$add/usr/lib/partman/init.d/60lychee-wipe"

# The hardware watchdog of Intel chipsets is not in the installer.
undeb "$kernel" "$work/kernel"
for m in watchdog mfd-core lpc_ich intel_pmc_bxt iTCO_vendor_support iTCO_wdt; do
    f=$(find "$work/kernel" -name "$m.ko.xz" | head -n1)
    [ -n "$f" ] || continue
    xz -dc "$f" >"$lib/watchdog/$m.ko"
done
[ -f "$lib/watchdog/iTCO_wdt.ko" ] || fail "no watchdog module in $kernel"

# Wi-Fi firmware for Intel cards, so it is there before the installer looks.
for deb in "$disc"/firmware/firmware-iwlwifi_*.deb; do
    [ -f "$deb" ] || continue
    undeb "$deb" "$work/firmware"
    find "$work/firmware" -name 'iwlwifi-6000g2a-*' -exec cp {} "$add/usr/lib/firmware/" \;
done

chmod 600 "$add/preseed.cfg"

umask 077
mkdir -p "$out"
cp "$disc/install.amd/vmlinuz" "$out/vmlinuz"
cp "$disc/install.amd/initrd.gz" "$work/initrd.gz"
chmod u+w "$out/vmlinuz" "$work/initrd.gz"
# Linux unpacks archives one after another, so ours can simply follow Debian's.
(cd "$add" && find . -mindepth 1 | cpio -o -H newc -R 0:0 --quiet) | gzip -9 >"$work/add.gz"
cat "$work/initrd.gz" "$work/add.gz" >"$out/initrd.gz"

# How GRUB starts it from the EFI partition: once from the old system, and (the
# rescue one) by itself after the go-ahead, when the old system is gone.
start() {
    cat <<GRUB
    search --no-floppy --fs-uuid --set=root $ESP_UUID
    linux  /lychee-install/vmlinuz auto=true priority=critical panic=30 ${EXTRA:-} $1 ---
    initrd /lychee-install/initrd.gz
GRUB
}
{
    echo "menuentry 'Lychee: install Debian (waits for a go-ahead)' --id lychee-install {"
    start ""
    echo "}"
} >"$out/once.cfg"
{
    echo "# lychee-install: the old system is gone, start the installer"
    echo "set timeout=3"
    echo "menuentry 'Lychee: install Debian (waits for a go-ahead)' {"
    start lychee.rescue
    echo "}"
} >"$out/rescue.cfg"
echo "build-installer: made $out"
