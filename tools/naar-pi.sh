#!/usr/bin/env bash
# Copies the shell and session settings to ~/lycheeos on the test Pi.
# Quickshell notices the change and reloads by itself.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi 'mkdir -p ~/lycheeos'
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/shell/" "$PI:lycheeos/shell/"
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/session/" "$PI:lycheeos/session/"
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/branding/" "$PI:lycheeos/branding/"
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/themes/" "$PI:lycheeos/themes/"
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps/" "$PI:lycheeos/apps/"
# Our own apps show up in the shelf and Kompas through their desktop file
pi 'mkdir -p ~/.local/share/applications && for f in ~/lycheeos/apps/*/lychee-*.desktop; do
      sed "s|@DIR@|$(dirname "$f")|g" "$f" > ~/.local/share/applications/$(basename "$f"); done
    # Safety net for the Raspberry Pi desktop: its own app theme back at login
    mkdir -p ~/.config/autostart
    sed "s|/usr/share/lychee|$HOME/lycheeos|g" ~/lycheeos/session/lychee-pi-thema.desktop > ~/.config/autostart/lychee-pi-thema.desktop'
pi 'rm -rf ~/lycheeos/dev'   # old location, before the login session existed
echo "Bijgewerkt op $PI_HOST."
