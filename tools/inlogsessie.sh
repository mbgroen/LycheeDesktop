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
    # The package puts the session, commands, helpers and sudo rules in place;
    # the copy in ~/lycheeos (naar-pi.sh) is used instead of it while developing.
    "$TOOLS_DIR/pakket.sh" installeer
    "$TOOLS_DIR/naar-pi.sh"
    # Left over from before the package
    pi 'sudo -n rm -f /usr/local/bin/lycheeos-session /usr/local/bin/lycheeos-wissel /usr/local/bin/lycheeos-kies \
          /usr/local/sbin/lycheeos-inlogkeuze /usr/local/sbin/lycheeos-toegang /usr/local/sbin/lycheeos-tijd /usr/local/sbin/lycheeos-aansluiting \
          /etc/sudoers.d/lycheeos-inlogkeuze /etc/sudoers.d/lycheeos-toegang /etc/sudoers.d/lycheeos-tijd /etc/sudoers.d/lycheeos-aansluiting
        echo "Lychee Desktop staat nu tussen de bureaubladen om in te loggen."'
    ;;
  lycheeos|pi)
    pi "lycheeos-wissel --alleen-kiezen $1"
    ;;
  status)
    pi 'lycheeos-wissel 2>/dev/null || echo "Lychee Desktop is nog niet geïnstalleerd."'
    ;;
  *)
    echo "Gebruik: $0 installeer|lycheeos|pi|status" >&2; exit 1 ;;
esac
