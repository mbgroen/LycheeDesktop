#!/bin/sh
# A step of partman (the installer's partitioner), right after it has read the
# disks: takes every partition except the EFI one off the disk that the gate
# chose. Nothing is written until partman writes the new layout.
set -e
[ -s /run/lychee-disk ] && [ -s /run/lychee-esp ] || exit 0
[ -e /run/lychee-wiped ] && exit 0
. /usr/lib/partman/lib/base.sh
disk=$(cat /run/lychee-disk)
esp=$(cat /run/lychee-esp)
for dev in "$DEVICES"/*; do
    [ -d "$dev" ] && [ "$(cat "$dev/device")" = "$disk" ] || continue
    cd "$dev"
    ids=
    keep=
    open_dialog PARTITIONS
    while { read_line num id size type fs path name; [ "$id" ]; }; do
        if [ "$path" = "$esp" ]; then keep=$id
        elif [ "$fs" != free ]; then ids="$ids $id"; fi
    done
    close_dialog
    [ -n "$keep" ] || { logger -t lychee "wipe: $esp not found"; exit 1; }
    for id in $ids; do
        open_dialog DELETE_PARTITION "$id"
        close_dialog
        rm -rf "./$id"
    done
    logger -t lychee "wipe: freed$ids, kept $keep"
done
: >/run/lychee-wiped
