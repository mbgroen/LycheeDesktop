#!/usr/bin/env bash
# Tests copying the system to another disk (session/lychee-copy) on files that act as
# disks: no real disk is written to.
#
#   tools/copy-test.sh            a small pretend system, in a container on this Mac (Docker must run)
#   tools/copy-test.sh real       the same on the test Pi (sudo asks for your password: run it in a terminal)
#   tools/copy-test.sh disk ST9320325AS   really copies the test Pi to its USB disk of this model, and
#                                 ERASES it: only after a yes of whoever owns it (terminal, as above)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
work=lychee-copy-test       # a volume of Docker: the Mac has no files with holes for Docker

box() {     # box <platform> <image> <command…>: may use loop devices, and has a udev of its own
    platform=$1; image=$2; shift 2
    docker run --rm --privileged --platform "$platform" -v /dev:/dev -v "$REPO_DIR:/src:ro" -v "$work:/work" "$image" \
        sh -c '/usr/lib/systemd/systemd-udevd --daemon >/dev/null 2>&1; exec "$@"' sh "$@"
}
build() { docker build -q --platform linux/arm64 -t lychee-copy-test "$TOOLS_DIR/copy" >/dev/null; }
pi_way() { build; box linux/arm64 lychee-copy-test python3 -B /src/tools/copy/pi.py /src/session/lychee-copy; }
real() {
    there="$(pi 'mktemp -d /tmp/lychee-copy.XXXXXX')"
    pi "mkdir -p $there/session"
    scp -q "${SSH_OPTS[@]}" "$REPO_DIR/session/lychee-copy" "$PI:$there/session/"
    scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/copy/pi.py" "$PI:$there/"
    ssh -t "${SSH_OPTS[@]}" "$PI" "sudo python3 -B $there/pi.py $there/session/lychee-copy real; code=\$?; rm -rf $there; exit \$code"
}
disk() {    # the disk is found by its model at the last moment, never by sda or sdb
    there="$(pi 'mktemp -d /tmp/lychee-copy.XXXXXX')"
    pi "mkdir -p $there/session"
    scp -q "${SSH_OPTS[@]}" "$REPO_DIR/session/lychee-copy" "$PI:$there/session/"
    cat <<'ONPI' | pi "cat > $there/go.sh"
found=$(lsblk -dnbro PATH,MODEL,TRAN,DISK-SEQ,SIZE | awk -v m="$1" '$2 == m && $3 == "usb"')
[ "$(printf '%s\n' "$found" | grep -c .)" = 1 ] || { echo "No USB disk of model $1, or more than one."; exit 1; }
set -- $found
echo "This disk will be erased, and gets a copy of this Pi:"; lsblk -o PATH,MODEL,SIZE,LABEL,MOUNTPOINT "$1"
sudo python3 -B "$(dirname "$0")/session/lychee-copy" "$1" "$4" | grep -v "^progress .*[1-9]$" || exit 1
sync; udevadm settle; lsblk -o PATH,SIZE,LABEL,PARTUUID "$1"
echo "This Pi itself:"; findmnt -no SOURCE,PARTUUID /
ONPI
    ssh -t "${SSH_OPTS[@]}" "$PI" "bash -o pipefail $there/go.sh '$1'; code=\$?; rm -rf $there; [ \$code = 0 ] && echo 'The copy is ready.' || echo 'NOT copied.'; exit \$code"
}
case "${1:-pi}" in
    pi) pi_way ;;
    real) real ;;
    disk) disk "${2:?which model? see: lsblk -dno MODEL}" ;;
    *) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
