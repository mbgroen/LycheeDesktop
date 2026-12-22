#!/bin/sh
# The rehearsal of a remote Debian install, on the computer that will get it
# (Ubuntu or Debian, UEFI, GRUB, a netinst disc in the drive). It does not
# partition, format or install anything.
#
#   sudo sh on-laptop.sh prepare   make the installer and add it to GRUB
#   sudo sh on-laptop.sh restart   restart into it, once
#   sudo sh on-laptop.sh remove    take everything away again
#
# After "prepare" a normal restart still gives the usual system.
set -eu
umask 077

here=$(cd "$(dirname "$0")" && pwd)
dir=/boot/lychee-rehearsal
custom=/boot/grub/custom.cfg
entry=lychee-rehearsal
mark="# lychee-rehearsal"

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
    keys=/home/${SUDO_USER:?run this with sudo}/.ssh/authorized_keys

    rm -rf "$dir"
    echo "Making the installer (about a minute)..."
    ESSID=$(field 802-11-wireless.ssid) PSK=$(field 802-11-wireless-security.psk) \
        IFACE=$iface NAME=$(hostname) KEYS=$keys \
        sh "$here/build-installer.sh" "$disc" "$dir" >/dev/null
    [ -n "$mounted" ] && umount "$mounted" && rmdir "$mounted"

    uuid=$(findmnt -nr -o UUID --target "$dir")
    [ -n "$uuid" ] || fail "cannot tell GRUB which disk $dir is on"
    # GRUB sees the file system, not the folder it is mounted on.
    path=$dir
    mountpoint -q /boot && path=/lychee-rehearsal
    cat >"$custom" <<GRUB
$mark
menuentry 'Lychee rehearsal (Debian installer, changes nothing)' --id $entry {
    insmod part_gpt
    insmod ext2
    search --no-floppy --fs-uuid --set=root $uuid
    set gfxpayload=keep
    linux  $path/vmlinuz auto=true priority=critical panic=30 ---
    initrd $path/initrd.gz
}
GRUB
    chmod 644 "$custom"
    grub-script-check "$custom" || fail "the GRUB entry is not right"

    echo
    echo "Ready. Nothing starts differently yet."
    echo "  Network: $iface"
    echo "  Back to: UEFI entry $(current) ($(efibootmgr | sed -n "s/^Boot$(current)\*\? *//p" | cut -f1))"
    modprobe iTCO_wdt 2>/dev/null || true
    sleep 1
    if [ -c /dev/watchdog ]; then
        echo "  Hardware watchdog: present"
    else
        echo "  Hardware watchdog: none (only the timer in the installer)"
    fi
}

restart() {
    check
    [ -s "$dir/initrd.gz" ] && [ -s "$dir/vmlinuz" ] && grep -qx "$mark" "$custom" 2>/dev/null ||
        fail "run prepare first"
    back=$(current)
    order=$(efibootmgr | sed -n 's/^BootOrder: *//p')
    rest=$(echo "$order" | tr ',' '\n' | grep -vx "$back" | paste -sd, -)

    echo "This restarts the computer now. It comes back by itself, at the latest after 30 minutes."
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
