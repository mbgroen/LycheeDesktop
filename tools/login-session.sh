#!/usr/bin/env bash
# Installs Lychee Desktop on the test Pi (Raspberry Pi OS Lite).
#
#   tools/login-session.sh install    build and install the package, copy the dev files
#   tools/login-session.sh status     show the installed version and the login session
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-status}" in
  install)
    # The package puts the session, commands, helpers and sudo rules in place;
    # the copy in ~/lychee (to-pi.sh) is used instead of it while developing.
    "$TOOLS_DIR/package.sh" install
    "$TOOLS_DIR/to-pi.sh"
    echo "Lychee Desktop is installed; it starts at the next login."
    ;;
  status)
    pi 'dpkg-query -W -f "lychee-desktop \${Version}\n" lychee-desktop 2>/dev/null || echo "Lychee Desktop is not installed yet."
        grep -h "^user-session\|^autologin" /etc/lightdm/lightdm.conf /etc/lightdm/lightdm.conf.d/*.conf 2>/dev/null || true'
    ;;
  *)
    echo "Usage: $0 install|status" >&2; exit 1 ;;
esac
