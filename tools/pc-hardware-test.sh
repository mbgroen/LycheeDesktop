#!/usr/bin/env bash
# Tests the hardware of the test PC with Lychee: graphics, Wi-Fi, Bluetooth, sound and
# their firmware, and that labwc starts when the graphics chip does not work. Changes
# nothing and makes no sound; everything runs off-screen. Half a minute.
#
#   tools/pc-hardware-test.sh          without a password
#   tools/pc-hardware-test.sh log      also looks for missing firmware in the log of the
#                                      kernel (asks for the sudo password: in a Terminal tab)
set -euo pipefail
ON=pc
. "$(dirname "$0")/lib.sh"
if [ "${1:-}" = log ]; then
    ssh -t "${SSH_OPTS[@]}" "$PI" "sudo journalctl -k -b --no-pager -o cat | grep -i firmware | grep -v 'Firmware Bug' |
        grep -iE 'fail|error|missing|not found|unable|direct firmware load' | sort -u | head -n 30 | grep . ||
        echo 'ok    the kernel misses no firmware'"
fi
pi 'cat > /tmp/lychee-graphics-test && chmod 755 /tmp/lychee-graphics-test' < "$REPO_DIR/session/lychee-graphics"
pi 'sh -s' < "$REPO_DIR/tools/pc-hardware/check.sh"
