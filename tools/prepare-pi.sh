#!/usr/bin/env bash
# Prepares a Raspberry Pi running Raspberry Pi OS (trixie) for Lychee Desktop testing:
# adds trixie-backports and installs Quickshell, grim, wtype and notify-send (for tests)
# and the Inter font.
# Safe to run more than once. Nothing from backports is installed unless asked.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi 'set -e
if [ ! -f /etc/apt/sources.list.d/debian-backports.sources ]; then
  sudo tee /etc/apt/sources.list.d/debian-backports.sources >/dev/null <<EOF
Types: deb
URIs: http://deb.debian.org/debian/
Suites: trixie-backports
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF
fi
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq -t trixie-backports quickshell
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq grim wtype libnotify-bin fonts-inter rsync qrencode
qs --version'
