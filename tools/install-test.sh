#!/usr/bin/env bash
# Installs the packages from tools/package.sh on the test Pi and removes the copy
# tools/to-pi.sh made, so the Pi runs the package again.
# Asks for the sudo password, so run it in a Terminal tab.
#
#   tools/package.sh && tools/install-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ssh -t "${SSH_OPTS[@]}" "$PI" 'sudo apt-get install -y -q --allow-downgrades ~/lychee-build/out/*.deb >/dev/null &&
    for f in ~/.local/share/applications/lychee-*.desktop; do grep -q "$HOME/lychee/" "$f" 2>/dev/null && rm "$f"; done
    rm -rf ~/lychee && echo "Installed: $(dpkg-query -W -f "\${Version}" lychee-desktop)"'
