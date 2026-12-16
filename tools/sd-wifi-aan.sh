#!/bin/bash
# Noodknop: zet Wi-Fi weer aan op een Pi die je niet meer kunt bereiken
# (bijvoorbeeld omdat Wi-Fi is uitgezet en er geen kabel, scherm of toetsenbord is).
#
# Gebruik op de Mac:
#   1. Haal de stroom van de Pi, haal de SD-kaart eruit en stop hem in de Mac.
#      De opstartpartitie verschijnt als "bootfs".
#   2. tools/sd-wifi-aan.sh
#   3. Werp de kaart uit, stop hem terug in de Pi en zet de stroom erop.
#      De Pi start, zet Wi-Fi aan, ruimt dit op en start nog één keer opnieuw.
#
# Hoe: een eenmalig script op de opstartpartitie, gestart via systemd.run in
# cmdline.txt (dezelfde manier waarop Raspberry Pi Imager instellingen meegeeft).
set -euo pipefail

BOOT="${1:-/Volumes/bootfs}"
[ -f "$BOOT/cmdline.txt" ] || { echo "Geen opstartpartitie gevonden in $BOOT. Zit de SD-kaart in de Mac?" >&2; exit 1; }
grep -q "systemd.run=" "$BOOT/cmdline.txt" && { echo "cmdline.txt bevat al een systemd.run-opdracht; niets veranderd." >&2; exit 1; }

cp "$BOOT/cmdline.txt" "$BOOT/cmdline.txt.voor-wifi-aan"

cat > "$BOOT/wifi-aan.sh" <<'EOF'
#!/bin/sh
# Eenmalig, gemaakt door tools/sd-wifi-aan.sh van Lychee Desktop.
set +e
# NetworkManager onthoudt "Wi-Fi uit" in dit bestand
sed -i 's/^WirelessEnabled=false/WirelessEnabled=true/' /var/lib/NetworkManager/NetworkManager.state
# systemd onthoudt de radio-blokkade per apparaat
for f in /var/lib/systemd/rfkill/*wlan*; do [ -f "$f" ] && echo 0 > "$f"; done
rfkill unblock wifi
# Opruimen: cmdline.txt terug zoals hij was
mv /boot/firmware/cmdline.txt.voor-wifi-aan /boot/firmware/cmdline.txt
rm -f /boot/firmware/wifi-aan.sh
sync
exit 0
EOF

# cmdline.txt is één regel: plak de opdracht erachter
printf '%s systemd.run=/boot/firmware/wifi-aan.sh systemd.run_success_action=reboot systemd.unit=kernel-command-line.target\n' \
  "$(tr -d '\n' < "$BOOT/cmdline.txt.voor-wifi-aan")" > "$BOOT/cmdline.txt"

echo "Klaar. Werp de SD-kaart uit, stop hem in de Pi en zet de stroom erop."
echo "De Pi start twee keer; na een minuut of twee is hij weer via Wi-Fi bereikbaar."
