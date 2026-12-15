#!/usr/bin/env bash
# Adds "LycheeOS" as a desktop you can log in to on the test Pi,
# and chooses which desktop the Pi starts (also when logging in automatically).
#
#   tools/inlogsessie.sh installeer   put the LycheeOS session on the Pi
#   tools/inlogsessie.sh lycheeos     start in LycheeOS from the next login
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
        sudo install -m 644 ~/lycheeos/session/lycheeos.desktop /usr/share/wayland-sessions/lycheeos.desktop
        sudo install -m 644 ~/lycheeos/session/lycheeos-wissel.desktop /usr/share/applications/lycheeos-wissel.desktop
        sudo install -D -m 644 ~/lycheeos/branding/lycheeos.svg /usr/share/icons/hicolor/scalable/apps/lycheeos.svg
        sudo gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true
        sudo rm -f /usr/local/bin/lycheeos-kies   # replaced by lycheeos-wissel
        # Let the remembered choice of your account decide, also when logging in
        # automatically: remove the fixed autologin desktop.
        conf=/etc/lightdm/lightdm.conf
        [ -f $conf.voor-lycheeos ] || sudo cp $conf $conf.voor-lycheeos
        sudo sed -i "/^autologin-session=/d; s/^user-session=.*/user-session=rpd-labwc/" $conf
        echo "LycheeOS staat nu tussen de bureaubladen om in te loggen."'
    ;;
  lycheeos|pi)
    pi "/usr/local/bin/lycheeos-wissel --alleen-kiezen $1"
    ;;
  status)
    pi '/usr/local/bin/lycheeos-wissel 2>/dev/null || echo "LycheeOS is nog niet geïnstalleerd."'
    ;;
  *)
    echo "Gebruik: $0 installeer|lycheeos|pi|status" >&2; exit 1 ;;
esac
