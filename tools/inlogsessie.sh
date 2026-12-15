#!/usr/bin/env bash
# Adds "LycheeOS" as a desktop you can log in to on the test Pi,
# and chooses which desktop the Pi starts automatically.
#
#   tools/inlogsessie.sh installeer   put the LycheeOS session on the Pi
#   tools/inlogsessie.sh lycheeos     start in LycheeOS from the next login
#   tools/inlogsessie.sh pi           start in the normal Raspberry Pi desktop again
#   tools/inlogsessie.sh status       show which desktop is chosen
#
# On the Pi itself the same choice is:  sudo lycheeos-kies lycheeos|pi
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-status}" in
  installeer)
    "$TOOLS_DIR/naar-pi.sh"
    pi 'sudo install -m 755 ~/lycheeos/session/lycheeos-session /usr/local/bin/lycheeos-session
        sudo install -m 755 ~/lycheeos/session/lycheeos-kies /usr/local/bin/lycheeos-kies
        sudo install -m 644 ~/lycheeos/session/lycheeos.desktop /usr/share/wayland-sessions/lycheeos.desktop
        echo "LycheeOS staat nu tussen de bureaubladen om in te loggen."'
    ;;
  lycheeos|pi)
    pi "sudo /usr/local/bin/lycheeos-kies $1"
    ;;
  status)
    pi '/usr/local/bin/lycheeos-kies 2>/dev/null || echo "LycheeOS is nog niet geïnstalleerd."'
    ;;
  *)
    echo "Gebruik: $0 installeer|lycheeos|pi|status" >&2; exit 1 ;;
esac
