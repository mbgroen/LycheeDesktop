#!/usr/bin/env bash
# Takes a screenshot of the Lychee Desktop test window and saves it in shots/.
#   tools/schermafbeelding.sh            the test window
#   tools/schermafbeelding.sh heel       the whole Pi screen
set -euo pipefail
. "$(dirname "$0")/lib.sh"

mkdir -p "$REPO_DIR/shots"
out="$REPO_DIR/shots/$(date +%Y%m%d-%H%M%S).png"
if [ "${1:-}" = "heel" ]; then display='wayland-0'; else display='$(cat ~/.cache/lychee/display)'; fi

pi "XDG_RUNTIME_DIR=/run/user/\$(id -u) WAYLAND_DISPLAY=$display grim /tmp/lychee-shot.png"
scp -q "${SSH_OPTS[@]}" "$PI:/tmp/lychee-shot.png" "$out"
echo "$out"
