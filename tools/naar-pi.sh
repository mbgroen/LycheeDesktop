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
pi 'rm -rf ~/lycheeos/dev'   # old location, before the login session existed
echo "Bijgewerkt op $PI_HOST."
