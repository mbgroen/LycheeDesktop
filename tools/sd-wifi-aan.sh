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
#
# Ontworpen om met één keer kaart wisselen te werken:
# - cmdline.txt wordt als allereerste teruggezet, dus de volgende start is
#   altijd een gewone start, ook als er onderweg iets misgaat;
# - bij een fout start de Pi ook gewoon opnieuw (run_failure_action);
# - er komt een kleine dienst bij die Wi-Fi bij elke start aanzet, als vangnet;
# - wat er gebeurde staat daarna in /boot/firmware/wifi-aan.log.
set -euo pipefail

BOOT="${1:-/Volumes/bootfs}"
[ -f "$BOOT/cmdline.txt" ] || { echo "Geen opstartpartitie gevonden in $BOOT. Zit de SD-kaart in de Mac?" >&2; exit 1; }
grep -q "systemd.run=" "$BOOT/cmdline.txt" && { echo "cmdline.txt bevat al een systemd.run-opdracht; niets veranderd." >&2; exit 1; }
grep -q "root=" "$BOOT/cmdline.txt" || { echo "cmdline.txt ziet er niet uit als die van een Pi; niets veranderd." >&2; exit 1; }

cp "$BOOT/cmdline.txt" "$BOOT/cmdline.txt.voor-wifi-aan"

cat > "$BOOT/wifi-aan.sh" <<'EOF'
#!/bin/sh
# Eenmalig, gemaakt door tools/sd-wifi-aan.sh van Lychee Desktop.
set +e
B=/boot/firmware
# 1. Eerst opruimen, zodat de volgende start altijd gewoon is
cp $B/cmdline.txt.voor-wifi-aan $B/cmdline.txt && rm -f $B/cmdline.txt.voor-wifi-aan
sync
exec >>$B/wifi-aan.log 2>&1
echo "== wifi-aan $(date)"
# 2. NetworkManager onthoudt "Wi-Fi uit" in dit bestand
S=/var/lib/NetworkManager/NetworkManager.state
if [ -f $S ]; then
  sed -i 's/^WirelessEnabled=false/WirelessEnabled=true/; s/^NetworkingEnabled=false/NetworkingEnabled=true/' $S
  cat $S
fi
# 3. systemd onthoudt de radio-blokkade per apparaat
for f in /var/lib/systemd/rfkill/*wlan*; do [ -f "$f" ] && echo 0 > "$f" && echo "rfkill: $f"; done
rfkill unblock wifi
# 4. Vangnet: bij elke start Wi-Fi aanzetten (later weg te halen met
#    sudo systemctl disable --now lychee-wifi-aan.service)
cat > /etc/systemd/system/lychee-wifi-aan.service <<'UNIT'
[Unit]
Description=Lychee Desktop: Wi-Fi aan bij opstarten (vangnet voor een Pi zonder kabel)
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
ln -sf /etc/systemd/system/lychee-wifi-aan.service /etc/systemd/system/multi-user.target.wants/lychee-wifi-aan.service
echo "vangnet-dienst geplaatst"
rm -f $B/wifi-aan.sh
sync
exit 0
EOF

# cmdline.txt is één regel: plak de opdracht erachter
printf '%s systemd.run=/boot/firmware/wifi-aan.sh systemd.run_success_action=reboot systemd.run_failure_action=reboot systemd.unit=kernel-command-line.target\n' \
  "$(tr -d '\n' < "$BOOT/cmdline.txt.voor-wifi-aan")" > "$BOOT/cmdline.txt"
sync

echo "Klaar. Werp de SD-kaart uit, stop hem in de Pi en zet de stroom erop."
echo "De Pi start twee keer; na een minuut of twee is hij weer via Wi-Fi bereikbaar."
