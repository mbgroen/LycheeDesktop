#!/bin/sh
# The installer stops here, before it looks at a disk, until "lychee-go erase".
# Then it checks that this is the right computer and makes sure that from now on
# every restart gives the installer again: the old system is about to go.
. /etc/lychee-install.conf
log() { logger -t lychee "gate: $*"; }
esp_dir=/tmp/lychee-esp

prepare() {
    model=$(cat /sys/class/dmi/id/product_name 2>/dev/null)
    [ "$model" = "$PRODUCT" ] || { why="this is a $model, not a $PRODUCT"; return 1; }
    disks=
    for d in /sys/block/sd* /sys/block/nvme*n* /sys/block/mmcblk*; do
        [ -e "$d" ] && disks="$disks /dev/${d##*/}"
    done
    set -- $disks
    [ $# = 1 ] || { why="expected one disk, found:${disks:- none}"; return 1; }
    disk=$1
    esp=
    for p in "$disk"*; do
        [ "$(blkid -o value -s UUID "$p" 2>/dev/null)" = "$ESP_UUID" ] && esp=$p
    done
    [ -n "$esp" ] || { why="the EFI partition of this installer is not on $disk"; return 1; }

    modprobe vfat 2>/dev/null
    mkdir -p "$esp_dir"
    mount -t vfat "$esp" "$esp_dir" || { why="cannot mount $esp"; return 1; }
    dir=$esp_dir/lychee-install
    if [ -s "$dir/vmlinuz" ] && [ -s "$dir/initrd.gz" ] && [ -s "$dir/rescue.cfg" ] &&
        cp "$dir/rescue.cfg" "$esp_dir/EFI/ubuntu/grub.cfg.new" &&
        mv "$esp_dir/EFI/ubuntu/grub.cfg.new" "$esp_dir/EFI/ubuntu/grub.cfg" &&
        sync && cmp "$dir/rescue.cfg" "$esp_dir/EFI/ubuntu/grub.cfg"; then
        umount "$esp_dir" || { why="cannot unmount $esp"; return 1; }
    else
        umount "$esp_dir"
        why="could not make the way back on $esp"
        return 1
    fi
    echo "$esp" >/run/lychee-esp
    echo "$disk" >/run/lychee-disk
}

log "waiting for the go-ahead"
: >/run/lychee-waiting
while :; do
    while [ ! -e /run/lychee-go ]; do sleep 2; done
    why=
    prepare >/dev/null 2>&1 && break
    log "refused: $why"
    echo "$why" >/run/lychee-refused
    rm -f /run/lychee-go
done
log "installing on $(cat /run/lychee-disk), keeping $(cat /run/lychee-esp)"
