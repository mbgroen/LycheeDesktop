#!/usr/bin/env bash
# Tests on the test Pi that lychee-desktop, lychee-pi (what only a Raspberry Pi needs)
# and lychee-apps (the basic apps) install and upgrade correctly, with every way to update.
#
#   tools/apps-test.sh          dry runs with apt on a copy of the Pi's state:
#                               nothing on the Pi changes, no password
#   tools/apps-test.sh real     really updates the Pi the way Market does it
#                               (asks for the sudo password: run in a Terminal tab)
set -euo pipefail
. "$(dirname "$0")/lib.sh"

"$TOOLS_DIR/package.sh" >/dev/null
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/apps-test-pi.sh" "$PI:lychee-build/"
if [ "${1:-}" = real ]; then
    ssh -t -i "$PI_KEY" "$PI" 'sh ~/lychee-build/apps-test-pi.sh real'
else
    pi 'sh ~/lychee-build/apps-test-pi.sh'
fi
