#!/usr/bin/env bash
# Copies the shell, session settings and apps to ~/lychee on the test Pi.
# While that folder exists, Lychee Desktop uses it instead of the installed
# package, and Quickshell notices the change and reloads by itself.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi 'mkdir -p ~/lychee'
for dir in shell session branding themes apps; do
    rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:lychee/$dir/"
done
# Our own apps show up in the shelf and Compass through their desktop file
pi 'mkdir -p ~/.local/share/applications && for f in ~/lychee/apps/*/lychee-*.desktop; do
      sed "s|@DIR@|$(dirname "$f")|g" "$f" > ~/.local/share/applications/$(basename "$f"); done
    # Safety net for the Raspberry Pi desktop: its own app theme back at login
    mkdir -p ~/.config/autostart
    rm -f ~/.config/autostart/lychee-pi-thema.desktop   # older name
    sed "s|/usr/share/lychee|$HOME/lychee|g" ~/lychee/session/lychee-pi-theme.desktop > ~/.config/autostart/lychee-pi-theme.desktop'
echo "Updated on $PI_HOST."
