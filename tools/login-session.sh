#!/usr/bin/env bash
# Installs Lychee Desktop on the test Pi, and chooses which desktop the Pi
# starts (also when logging in automatically).
#
#   tools/login-session.sh install    build and install the package, copy the dev files
#   tools/login-session.sh lycheeos   start in Lychee Desktop from the next login
#   tools/login-session.sh pi         start in the normal Raspberry Pi desktop again
#   tools/login-session.sh status     show which desktop is chosen
#
# On the Pi itself: the switch buttons, or  lychee-switch lycheeos|pi
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-status}" in
  install)
    # The package puts the session, commands, helpers and sudo rules in place;
    # the copy in ~/lychee (to-pi.sh) is used instead of it while developing.
    "$TOOLS_DIR/package.sh" install
    "$TOOLS_DIR/to-pi.sh"
    echo "Lychee Desktop is one of the desktops on the login screen now."
    ;;
  lycheeos|pi)
    pi "lychee-switch --choose-only $1"
    ;;
  status)
    pi 'lychee-switch 2>/dev/null || echo "Lychee Desktop is not installed yet."'
    ;;
  *)
    echo "Usage: $0 install|lycheeos|pi|status" >&2; exit 1 ;;
esac
