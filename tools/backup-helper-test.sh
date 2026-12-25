#!/usr/bin/env bash
# Tests the helper of the home folder backup (session/lychee-backup) on a file that acts
# as a disk, in a container of its own on this Mac (Docker must run; no password): it
# backs up and restores, and refuses a disk that the system uses.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
docker build -q -t lychee-backup-helper - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 rsync e2fsprogs fdisk util-linux udev >/dev/null
DOCKER
exec docker run --rm --privileged -v /dev:/dev -v "$REPO_DIR/session:/session:ro" lychee-backup-helper bash -c '
set -u
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: $2"; bad=1; fi; }
useradd -m anna
echo hello > /home/anna/letter
export LYCHEE_BACKUP_TEST=1 LYCHEE_BACKUP_TEST_HOME=/home/anna SUDO_USER=anna
/lib/systemd/systemd-udevd --daemon 2>/dev/null      # lsblk asks udev for the file system
helper() { python3 -B /session/lychee-backup "$@" 2>&1 | tail -1; }
truncate -s 300M /var/tmp/disk.img
echo "label: gpt
size=100M
," | sfdisk -q /var/tmp/disk.img
loop=$(losetup -P -f --show /var/tmp/disk.img)
trap "umount /mnt 2>/dev/null; losetup -d $loop" EXIT
mkfs.ext4 -q ${loop}p1; mkfs.ext4 -q ${loop}p2
udevadm trigger; udevadm settle
check "a free disk is backed up to" "$(helper backup ${loop}p1)" done
rm /home/anna/letter
check "and restored from" "$(helper restore ${loop}p1)" done
check "the file is back" "$(cat /home/anna/letter)" hello
mount ${loop}p2 /mnt
check "not when another part is used by the system" "$(helper backup ${loop}p1)" "This disk is in use by the system."
umount /mnt
echo "${loop}p2 /mnt ext4 noauto 0 0" >> /etc/fstab
check "not when the disk is in fstab" "$(helper backup ${loop}p1)" "This disk is in use by the system."
exit $bad'
