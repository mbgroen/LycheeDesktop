#!/usr/bin/env bash
# VNC to the screen of the test PC (tools/pc.env), until the switch in Settings works on a
# PC (backlog PC3). Asks for the sudo password of the PC: run it in a Terminal tab.
#
#   tools/pc-vnc.sh
set -euo pipefail
ON=pc
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-pc-vnc.XXXXXX')"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR"/pc-vnc/* "$PI:$there/"
ssh -t "${SSH_OPTS[@]}" "$PI" "sudo sh $there/on-pc.sh $PI_USER"
