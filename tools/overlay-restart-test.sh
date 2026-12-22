#!/usr/bin/env bash
# Tests "Forget changes at restart" for real on the test Pi: it RESTARTS the Pi
# and, between on and off, the Pi forgets everything saved on it. sudo asks for
# your password on the Pi: run it in a terminal. It needs the installed package
# to have `lychee-system overlay` (tools/package.sh, then install it).
#
#   tools/overlay-restart-test.sh on      turn it on, restart, and check that it is on
#   tools/overlay-restart-test.sh off     save a file, turn it off, restart, and check that
#                                         the file is gone and the Pi is as it was
set -euo pipefail
. "$(dirname "$0")/lib.sh"
H=/usr/libexec/lychee
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (is: $2)"; bad=1; fi; }
restart() {
    old="$(pi cat /proc/sys/kernel/random/boot_id)"
    echo "The Pi restarts now (your password on the Pi, if it asks):"
    ssh -t "${SSH_OPTS[@]}" "$PI" sudo systemctl reboot || true
    for _ in $(seq 60); do
        sleep 3
        new="$(pi cat /proc/sys/kernel/random/boot_id 2>/dev/null || true)"
        [ -n "$new" ] && [ "$new" != "$old" ] && { sleep 10; return; }
    done
    echo "The Pi did not come back within three minutes."; exit 1
}
root() { pi "findmnt -no FSTYPE / | tail -n 1"; }
bootfs() { pi "findmnt -no OPTIONS /boot/firmware | cut -d, -f1"; }

case "${1:-}" in
  on)
    pi "dpkg-query -W -f '\${db:Status-Status}' overlayroot 2>/dev/null | grep -qx installed || sudo -n $H/lychee-packages install overlayroot | tail -n 1"
    pi "rm -f ~/lychee-forget-me; echo kept > ~/lychee-keep-me; cp /etc/fstab /boot/firmware/cmdline.txt ~/.cache/; sync"
    pi "sudo -n $H/lychee-system overlay on"
    restart
    check "the system is an overlay" "$(root)" overlay
    check "the boot partition is read-only" "$(bootfs)" ro
    check "what was there before is there" "$(pi cat lychee-keep-me)" kept
    check "updates are refused" "$(pi "sudo -n $H/lychee-packages upgrade 2>&1" || true)" overlay
    check "config.txt says why" "$(pi "sudo -n $H/lychee-bootconfig overlay infrared on 2>&1" || true)" read-only ;;
  off)
    pi "echo lost > ~/lychee-forget-me; sync"
    pi "sudo -n $H/lychee-system overlay off"
    restart
    check "the system is ordinary again" "$(root)" ext4
    check "the boot partition can be written" "$(bootfs)" rw
    check "/etc/fstab is as it was" "$(pi 'cmp /etc/fstab ~/.cache/fstab && echo same')" same
    check "cmdline.txt is as it was" "$(pi 'cmp /boot/firmware/cmdline.txt ~/.cache/cmdline.txt && echo same')" same
    check "the file from in between is gone" "$(pi 'ls ~/lychee-forget-me 2>/dev/null' || true)" ""
    pi "rm -f ~/lychee-keep-me ~/.cache/fstab ~/.cache/cmdline.txt" ;;
  *) sed -n '2,/^set/p' "$0" | grep '^#'; exit 2 ;;
esac
exit $bad
