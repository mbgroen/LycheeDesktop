#!/usr/bin/env bash
# Switches the colour theme of Lychee Desktop on the test Pi.
#   tools/theme.sh Kiwi
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi "export XDG_RUNTIME_DIR=/run/user/\$(id -u) WAYLAND_DISPLAY=\$(cat ~/.cache/lychee/display)
    qs -p \"\$(cat ~/.cache/lychee/dir)/shell\" ipc call theme set '${1:?Usage: $0 <Lychee|Blueberry|Kiwi|Orange|Plum>}'"
