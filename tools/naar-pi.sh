#!/usr/bin/env bash
# Copies the shell and test-session settings to ~/lycheeos on the test Pi.
# Quickshell notices the change and reloads by itself.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

pi 'mkdir -p ~/lycheeos'
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/shell/" "$PI:lycheeos/shell/"
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/dev/" "$PI:lycheeos/dev/"
echo "Bijgewerkt op $PI_HOST."
