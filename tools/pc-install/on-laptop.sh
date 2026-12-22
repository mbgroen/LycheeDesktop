#!/bin/sh
# A remote Debian install, on the computer that will get it (Ubuntu with UEFI
# and GRUB, a netinst disc in the drive). Nothing here erases anything: that is
# "lychee-go erase", in the installer.
#
#   sudo sh on-laptop.sh prepare   make the installer and add it to GRUB
#   sudo sh on-laptop.sh restart   restart into it, once
#   sudo sh on-laptop.sh remove    take everything away again
#
# After "prepare" a normal restart still gives the usual system.
set -eu
umask 077

here=$(cd "$(dirname "$0")" && pwd)
# On the EFI partition, which stays: the installer must survive the old system.
dir=/boot/efi/lychee-install
custom=/boot/grub/custom.cfg
entry=lychee-install
mark="# lychee-install"

fail() { echo "STOPPED: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || fail "run this with sudo"

check() {
    [ -d /sys/firmware/efi ] || fail "this computer does not start with UEFI"
    grep -q 'custom\.cfg' /boot/grub/grub.cfg || fail "GRUB does not read custom.cfg"
    grep -q 'next_entry' /boot/grub/grub.cfg || fail "GRUB cannot start something once"
    if [ -e "$custom" ] && ! grep -qx "$mark" "$custom"; then
        fail "$custom is already in use"
    fi
    [ "$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo 1)" = 1 ] ||
        fail "plug in the mains adapter first"
}

# The UEFI entry we are running from now: the way back.
current() { efibootmgr | sed -n 's/^BootCurrent: *//p'; }

prepare() {
    check
    for tool in dpkg-deb cpio xz openssl; do
        command -v "$tool" >/dev/null || fail "$tool is not installed"
    done
    disc=$(findmnt -n -l -o TARGET /dev/sr0 2>/dev/null | head -n1 || true)
    mounted=
    if [ -z "$disc" ]; then
        disc=$(mktemp -d)
        mount -o ro /dev/sr0 "$disc" || fail "no disc in the drive"
        mounted=$disc
    fi
    iface=$(ip -o route show default | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -n1)
    con=$(nmcli --escape no -g GENERAL.CONNECTION device show "$iface")
    field() { nmcli --escape no -s -g "$1" connection show "$con"; }
    [ "$(field 802-11-wireless-security.key-mgmt)" = wpa-psk ] ||
        fail "only a Wi-Fi network with a WPA2 password works"
    user=${SUDO_USER:?run this with sudo}
    esp=$(findmnt -n -o UUID /boot/efi) && [ -n "$esp" ] || fail "no EFI partition on /boot/efi"
    # The recipe in build-installer.sh only uses one of this size again.
    [ "$(lsblk -bno SIZE "$(findmnt -n -o SOURCE /boot/efi)")" -ge 500000000 ] ||
        fail "the EFI partition is smaller than 500 MB"

    echo "Choose the password for $user on Debian (you need it for sudo; nothing shows while you type)."
    trap 'stty echo' EXIT
    stty -echo
    while :; do
        printf 'New password: '
        read -r one
        printf '\nThe same again: '
        read -r two
        echo
        [ -n "$one" ] && [ "$one" = "$two" ] && break
        echo "Not the same, or empty. Once more."
    done
    stty echo
    trap - EXIT
    hash=$(printf '%s\n' "$one" | openssl passwd -6 -stdin)
    one= two=

    rm -rf "$dir"
    echo "Making the installer (about a minute)..."
    # Swap a little larger than the memory, so that hibernation can be tested.
    ESSID=$(field 802-11-wireless.ssid) PSK=$(field 802-11-wireless-security.psk) \
        IFACE=$iface NAME=$(hostname) KEYS=/home/$user/.ssh/authorized_keys \
        PRODUCT=$(cat /sys/class/dmi/id/product_name) ESP_UUID=$esp \
        USERNAME=$user USERHASH=$hash TIMEZONE=$(timedatectl show -P Timezone) \
        SWAP_MB=$(awk '/^MemTotal/ { print int($2 * 1.024 / 1000 + 1024) }' /proc/meminfo) \
        sh "$here/build-installer.sh" "$disc" "$dir" >/dev/null
    [ -n "$mounted" ] && umount "$mounted" && rmdir "$mounted"
    { echo "$mark"; cat "$dir/once.cfg"; } >"$custom"
    chmod 644 "$custom"
    grub-script-check "$custom" || fail "the GRUB entry is not right"
    grub-script-check "$dir/rescue.cfg" || fail "the GRUB entry is not right"
    sync

    echo
    echo "Ready. Nothing starts differently yet, and nothing has been erased."
    echo "  Network: $iface"
    echo "  Back to: UEFI entry $(current) ($(efibootmgr | sed -n "s/^Boot$(current)\*\? *//p" | cut -f1))"
}

restart() {
    check
    [ -s "$dir/initrd.gz" ] && [ -s "$dir/vmlinuz" ] && grep -qx "$mark" "$custom" 2>/dev/null ||
        fail "run prepare first"
    back=$(current)
    order=$(efibootmgr | sed -n 's/^BootOrder: *//p')
    rest=$(echo "$order" | tr ',' '\n' | grep -vx "$back" | paste -sd, -)

    echo "This restarts the computer now. Without a go-ahead it comes back by itself after 30 minutes."
    printf 'Type yes to restart: '
    read -r answer
    [ "$answer" = yes ] || fail "not restarted"

    # The firmware starts the usual system, not the disc in the drive.
    efibootmgr -q -o "$back${rest:+,$rest}"
    efibootmgr -q -n "$back"
    grub-reboot "$entry"
    grub-editenv list | grep -qx "next_entry=$entry" || fail "GRUB did not take the one-time entry"
    systemctl reboot
}

remove() {
    grub-editenv /boot/grub/grubenv unset next_entry
    if [ -e "$custom" ] && grep -qx "$mark" "$custom"; then rm -f "$custom"; fi
    rm -rf "$dir"
    echo "Removed."
}

case ${1:-} in
    prepare) prepare ;;
    restart) restart ;;
    remove) remove ;;
    *) fail "say prepare, restart or remove" ;;
esac
