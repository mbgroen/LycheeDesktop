#!/usr/bin/env bash
# Choose what the Pi starts from next, and restart it.
#
#   tools/opstart.sh sd     start from the SD card (the SSD stays as fallback)
#   tools/opstart.sh ssd    start from the SSD (the SD card stays as fallback)
#   tools/opstart.sh        show what the Pi starts from now
#
# Works on a Pi 4 or 5 with both an SD card and a USB disk. The other one
# is always the fallback, so a card that does not start never locks you out.
# Both systems share the same SSH host keys, so pi5.lan works for either.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-}" in
    sd)  order=0xf41 ;;   # read from right to left: 1 = SD card, 4 = USB, f = try again
    ssd) order=0xf14 ;;
    "")
        pi 'echo "draait nu van: $(findmnt -no SOURCE /)"; rpi-eeprom-config | grep BOOT_ORDER'
        exit 0 ;;
    *)   echo "gebruik: $0 [sd|ssd]" >&2; exit 2 ;;
esac

pi "set -e
tmp=\$(mktemp)
rpi-eeprom-config > \"\$tmp\"
if grep -q '^BOOT_ORDER=$order\$' \"\$tmp\"; then
    echo 'opstartvolgorde was al goed'
else
    sed -i '/^BOOT_ORDER=/d' \"\$tmp\"
    echo 'BOOT_ORDER=$order' >> \"\$tmp\"
    sudo -n rpi-eeprom-config --apply \"\$tmp\" >/dev/null
    echo 'opstartvolgorde wordt $order'
fi
rm -f \"\$tmp\"
sudo -n systemctl reboot" || true
[ "$1" = sd ] && echo "De Pi herstart nu van de SD-kaart." || echo "De Pi herstart nu van de SSD."
