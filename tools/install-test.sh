#!/usr/bin/env bash
# Installs the packages from tools/package.sh on the test Pi (or PC, with ON=pc) and removes the copy
# tools/to-pi.sh made, so it runs the package again.
# Asks for the sudo password, so run it in a Terminal tab.
#
#   tools/package.sh && tools/install-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo apt-get install -y -q --allow-downgrades $(ls ~/lychee-build/out/*.deb | grep -v "/lychee-$([ -f /etc/rpi-issue ] && echo pc || echo pi)_") >/dev/null &&
    for f in ~/.local/share/applications/lychee-*.desktop; do grep -q "$HOME/lychee/" "$f" 2>/dev/null && rm "$f"; done
    rm -rf ~/lychee && echo "Installed: $(dpkg-query -W -f "\${Version}" lychee-desktop)"'
