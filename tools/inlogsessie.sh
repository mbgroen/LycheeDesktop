#!/usr/bin/env bash
# Adds "Lychee Desktop" as a desktop you can log in to on the test Pi,
# and chooses which desktop the Pi starts (also when logging in automatically).
#
#   tools/inlogsessie.sh installeer   put the Lychee Desktop session on the Pi
#   tools/inlogsessie.sh lycheeos     start in Lychee Desktop from the next login
#   tools/inlogsessie.sh pi           start in the normal Raspberry Pi desktop again
#   tools/inlogsessie.sh status       show which desktop is chosen
#
# On the Pi itself: the "Wissel naar ..." buttons, or  lycheeos-wissel lycheeos|pi
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-status}" in
  installeer)
    "$TOOLS_DIR/naar-pi.sh"
    pi 'sudo install -m 755 ~/lycheeos/session/lycheeos-session /usr/local/bin/lycheeos-session
        sudo install -m 755 ~/lycheeos/session/lycheeos-wissel /usr/local/bin/lycheeos-wissel
        sudo install -m 755 ~/lycheeos/session/lycheeos-inlogkeuze /usr/local/sbin/lycheeos-inlogkeuze
        sudo install -m 440 ~/lycheeos/session/lycheeos-inlogkeuze.sudoers /etc/sudoers.d/lycheeos-inlogkeuze
        sudo visudo -c -q -f /etc/sudoers.d/lycheeos-inlogkeuze || { sudo rm -f /etc/sudoers.d/lycheeos-inlogkeuze; echo "Fout in sudoers-bestand, niet geïnstalleerd." >&2; exit 1; }
        sudo install -m 755 ~/lycheeos/session/lycheeos-toegang /usr/local/sbin/lycheeos-toegang
        sudo install -m 440 ~/lycheeos/session/lycheeos-toegang.sudoers /etc/sudoers.d/lycheeos-toegang
        sudo visudo -c -q -f /etc/sudoers.d/lycheeos-toegang || { sudo rm -f /etc/sudoers.d/lycheeos-toegang; echo "Fout in sudoers-bestand, niet geïnstalleerd." >&2; exit 1; }
        sudo install -m 755 ~/lycheeos/session/lycheeos-tijd /usr/local/sbin/lycheeos-tijd
        sudo install -m 440 ~/lycheeos/session/lycheeos-tijd.sudoers /etc/sudoers.d/lycheeos-tijd
        sudo visudo -c -q -f /etc/sudoers.d/lycheeos-tijd || { sudo rm -f /etc/sudoers.d/lycheeos-tijd; echo "Fout in sudoers-bestand, niet geïnstalleerd." >&2; exit 1; }
        sudo install -m 755 ~/lycheeos/session/lycheeos-aansluiting /usr/local/sbin/lycheeos-aansluiting
        sudo install -m 440 ~/lycheeos/session/lycheeos-aansluiting.sudoers /etc/sudoers.d/lycheeos-aansluiting
        sudo visudo -c -q -f /etc/sudoers.d/lycheeos-aansluiting || { sudo rm -f /etc/sudoers.d/lycheeos-aansluiting; echo "Fout in sudoers-bestand, niet geïnstalleerd." >&2; exit 1; }
        sudo install -m 644 ~/lycheeos/session/lycheeos.desktop /usr/share/wayland-sessions/lycheeos.desktop
        sudo install -m 644 ~/lycheeos/session/lycheeos-wissel.desktop /usr/share/applications/lycheeos-wissel.desktop
        sudo install -D -m 644 ~/lycheeos/branding/lycheeos.svg /usr/share/icons/hicolor/scalable/apps/lycheeos.svg
        sudo gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true
        sudo rm -f /usr/local/bin/lycheeos-kies   # replaced by lycheeos-wissel
        echo "Lychee Desktop staat nu tussen de bureaubladen om in te loggen."'
    ;;
  lycheeos|pi)
    pi "/usr/local/bin/lycheeos-wissel --alleen-kiezen $1"
    ;;
  status)
    pi '/usr/local/bin/lycheeos-wissel 2>/dev/null || echo "Lychee Desktop is nog niet geïnstalleerd."'
    ;;
  *)
    echo "Gebruik: $0 installeer|lycheeos|pi|status" >&2; exit 1 ;;
esac
