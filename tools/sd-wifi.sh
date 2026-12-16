#!/bin/bash
# Emergency button: turns Wi-Fi back on on a Pi you can no longer reach
# (for example because Wi-Fi was turned off and there is no cable, screen or keyboard).
#
# On the Mac:
#   1. Unplug the Pi, take out the SD card and put it in the Mac.
#      The boot partition shows up as "bootfs".
#   2. tools/sd-wifi.sh
#   3. Eject the card, put it back in the Pi and plug it in.
#      The Pi starts, turns Wi-Fi on, cleans up and restarts once more.
#
# How: a one-time script on the boot partition, started through systemd.run in
# cmdline.txt (the same way Raspberry Pi Imager passes on settings).
#
# Made to work with a single card swap:
# - cmdline.txt is put back first of all, so the next start is always a
#   normal one, even if something goes wrong on the way;
# - on an error the Pi also simply restarts (run_failure_action);
# - a small service is added that turns Wi-Fi on at every start, as a safety net;
# - what happened is in /boot/firmware/wifi-on.log afterwards.
set -euo pipefail

BOOT="${1:-/Volumes/bootfs}"
[ -f "$BOOT/cmdline.txt" ] || { echo "No boot partition found in $BOOT. Is the SD card in the Mac?" >&2; exit 1; }
grep -q "systemd.run=" "$BOOT/cmdline.txt" && { echo "cmdline.txt already has a systemd.run command; nothing changed." >&2; exit 1; }
grep -q "root=" "$BOOT/cmdline.txt" || { echo "cmdline.txt does not look like a Pi's; nothing changed." >&2; exit 1; }

cp "$BOOT/cmdline.txt" "$BOOT/cmdline.txt.before-wifi-on"

cat > "$BOOT/wifi-on.sh" <<'EOF'
#!/bin/sh
# One-time script, made by tools/sd-wifi.sh of Lychee Desktop.
set +e
B=/boot/firmware
# 1. Clean up first, so the next start is always a normal one
cp $B/cmdline.txt.before-wifi-on $B/cmdline.txt && rm -f $B/cmdline.txt.before-wifi-on
sync
exec >>$B/wifi-on.log 2>&1
echo "== wifi-on $(date)"
# 2. NetworkManager remembers "Wi-Fi off" in this file
S=/var/lib/NetworkManager/NetworkManager.state
if [ -f $S ]; then
  sed -i 's/^WirelessEnabled=false/WirelessEnabled=true/; s/^NetworkingEnabled=false/NetworkingEnabled=true/' $S
  cat $S
fi
# 3. systemd remembers the radio block per device
for f in /var/lib/systemd/rfkill/*wlan*; do [ -f "$f" ] && echo 0 > "$f" && echo "rfkill: $f"; done
rfkill unblock wifi
# 4. Safety net: turn Wi-Fi on at every start (remove later with
#    sudo systemctl disable --now lychee-wifi-on.service)
cat > /etc/systemd/system/lychee-wifi-on.service <<'UNIT'
[Unit]
Description=Lychee Desktop: Wi-Fi on at start-up (safety net for a Pi without a cable)
After=NetworkManager.service
Wants=NetworkManager.service

[Service]
Type=oneshot
ExecStart=/usr/sbin/rfkill unblock wifi
ExecStart=/usr/bin/nmcli radio wifi on

[Install]
WantedBy=multi-user.target
UNIT
mkdir -p /etc/systemd/system/multi-user.target.wants
ln -sf /etc/systemd/system/lychee-wifi-on.service /etc/systemd/system/multi-user.target.wants/lychee-wifi-on.service
echo "safety-net service in place"
rm -f $B/wifi-on.sh
sync
exit 0
EOF

# cmdline.txt is one line: add the command at the end
printf '%s systemd.run=/boot/firmware/wifi-on.sh systemd.run_success_action=reboot systemd.run_failure_action=reboot systemd.unit=kernel-command-line.target\n' \
  "$(tr -d '\n' < "$BOOT/cmdline.txt.before-wifi-on")" > "$BOOT/cmdline.txt"
sync

echo "Done. Eject the SD card, put it in the Pi and plug it in."
echo "The Pi starts twice; after a minute or two it can be reached over Wi-Fi again."
