#!/usr/bin/env bash
# Switches the colour theme in the test window.
#   tools/thema.sh Kiwi
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi "export XDG_RUNTIME_DIR=/run/user/\$(id -u) WAYLAND_DISPLAY=\$(cat ~/.cache/lychee/display)
    qs -p ~/lycheeos/shell ipc call theme set '${1:?Gebruik: $0 <Lychee|Blueberry|Kiwi>}'"
