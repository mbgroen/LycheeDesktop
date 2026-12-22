#!/bin/sh
# The last step of the installer: what this computer needs to be reachable, a
# check that it is all there, and the order in which the firmware starts things.
# When a check fails the installer stops here, still reachable over SSH.
. /etc/lychee-install.conf
src=/usr/lib/lychee/installed
t=/target
fail() { logger -t lychee "late: FAILED: $*"; exit 1; }

home=$t/home/$USERNAME
[ -d "$home" ] || fail "no home folder"
mkdir -p "$home/.ssh" && cp /.ssh/authorized_keys "$home/.ssh/authorized_keys" || fail "login key"
chmod 700 "$home/.ssh"
chmod 600 "$home/.ssh/authorized_keys"
chroot $t chown -R "$USERNAME:$USERNAME" "/home/$USERNAME/.ssh" || fail "login key owner"

mkdir -p $t/etc/systemd/logind.conf.d
cp $src/50-stay-awake.conf $t/etc/systemd/logind.conf.d/ || fail "stay awake"
cp $src/wifi-awake $t/etc/network/if-up.d/lychee-wifi-awake || fail "wifi awake"
cp $src/lychee-online $t/usr/local/sbin/lychee-online || fail "online check"
cp $src/lychee-online.service $t/etc/systemd/system/ || fail "online service"
chmod 755 $t/etc/network/if-up.d/lychee-wifi-awake $t/usr/local/sbin/lychee-online
chroot $t systemctl enable lychee-online.service || fail "online service"

[ -x $t/usr/sbin/sshd ] || fail "no SSH server"
[ -s $t/boot/efi/EFI/debian/grubx64.efi ] || fail "no boot loader"
[ -s $t/boot/efi/lychee-install/rescue.cfg ] || fail "the installer is not on the EFI partition any more"
[ -s $t/boot/grub/grub.cfg ] || fail "no boot menu"
ls $t/boot/vmlinuz-* $t/boot/initrd.img-* >/dev/null || fail "no kernel"
chroot $t id -nG "$USERNAME" | grep -qw sudo || fail "$USERNAME may not use sudo"
if [ "$WIFI" = yes ]; then
    grep -q wpa-ssid $t/etc/network/interfaces || fail "no Wi-Fi settings"
    ls $t/usr/lib/firmware/iwlwifi-* >/dev/null || fail "no Wi-Fi firmware"
    [ -x $t/usr/sbin/wpa_supplicant ] || [ -x $t/sbin/wpa_supplicant ] || fail "no wpa_supplicant"
    chmod 600 $t/etc/network/interfaces
fi

# The firmware starts Debian once; only when Debian finds itself on the network
# (lychee-online) does it become the usual system. Until then: this installer.
mount | grep -q "on $t/sys " || mount -t sysfs sysfs $t/sys
ls $t/sys/firmware/efi/efivars/Boot* >/dev/null 2>&1 ||
    mount -t efivarfs efivarfs $t/sys/firmware/efi/efivars
esp=$(cat /run/lychee-esp)
number=$(cat "/sys/class/block/${esp##*/}/partition")
chroot $t /usr/local/sbin/lychee-online first "$(cat /run/lychee-disk)" "$number" ||
    fail "the start order"
logger -t lychee "late: done"
sync
