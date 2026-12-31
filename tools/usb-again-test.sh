#!/usr/bin/env bash
# Tries on the real Pi whether an ejected USB drive comes back without pulling its plug, with
# session/lychee-usb of this folder. Asks for the sudo password: run it in a Terminal tab.
# Eject the drive in Drives first and leave it in the Pi. (tools/usb-test.py: without a Pi.)
#
#   tools/usb-again-test.sh <port>      for example usb3-port1; without one it lists the empty ports
set -euo pipefail
. "$(dirname "$0")/lib.sh"
port=${1:-}
if [ -z "$port" ]; then
    pi 'for p in /sys/bus/usb/devices/*/*-port*; do [ "$(cat "$p/state")" != "not attached" ] || basename "$p"; done | sort -u; journalctl -b -k --no-pager | grep "USB disconnect" | tail -3'
    exit
fi
[[ $port =~ ^[a-z0-9.-]+$ ]] || { echo "Not a port: $port"; exit 2; }
there="$(pi 'mktemp -d')"
trap 'pi "rm -rf $there"' EXIT
scp -q "${SSH_OPTS[@]}" "$REPO_DIR/session/lychee-usb" "$PI:$there/"
ssh -t "${SSH_OPTS[@]}" "$PI" "sudo /usr/bin/python3 -I $there/lychee-usb again $port && echo 'Something came back.'; sleep 5; lsblk -dno NAME,TRAN,SIZE,MODEL | grep usb"
