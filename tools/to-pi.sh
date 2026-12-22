#!/usr/bin/env bash
# Copies the shell, session settings and apps to ~/lychee on the test Pi.
# While that folder exists, Lychee Desktop uses it instead of the installed
# package, and Quickshell notices the change and reloads by itself.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi 'mkdir -p ~/lychee'
# New files of the shell first: it reloads at the first file that changes, and does not find
# a file that arrives after that until the next login
rsync -az --ignore-existing -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/shell/" "$PI:lychee/shell/"
for dir in themes apps session branding shell; do   # the shell last: it reloads by itself, and reads the others
    rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:lychee/$dir/"
done
# Our own apps show up in the shelf and Compass through their desktop file
pi 'mkdir -p ~/.local/share/applications && for f in ~/lychee/apps/*/lychee-*.desktop; do
      sed "s|@DIR@|$(dirname "$f")|g" "$f" > ~/.local/share/applications/$(basename "$f"); done
    rm -f ~/.config/autostart/lychee-pi-thema.desktop ~/.config/autostart/lychee-pi-theme.desktop   # no Pi desktop any more'
echo "Updated on $PI_HOST."
