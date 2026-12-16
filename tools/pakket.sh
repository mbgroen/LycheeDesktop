#!/usr/bin/env bash
# Builds the lychee-desktop package on the test Pi and puts it in dist/.
#
#   tools/pakket.sh               build
#   tools/pakket.sh installeer    build and install it on the Pi
#
# The version is packaging/VERSION, plus the date and commit for test builds.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

basis=$(cat "$REPO_DIR/packaging/VERSION")
versie="$basis~$(date -u +%Y%m%d%H%M).$(git -C "$REPO_DIR" rev-parse --short HEAD)"
[ -z "$(git -C "$REPO_DIR" status --porcelain -- shell session themes branding apps packaging)" ] || versie="$versie.gewijzigd"

pi 'rm -rf ~/lychee-bouw && mkdir -p ~/lychee-bouw/bron ~/lychee-bouw/uit'
rsync -az -e "ssh ${SSH_OPTS[*]}" --exclude __pycache__ \
    "$REPO_DIR/shell" "$REPO_DIR/session" "$REPO_DIR/themes" "$REPO_DIR/branding" \
    "$REPO_DIR/apps" "$REPO_DIR/packaging" "$PI:lychee-bouw/bron/"
deb=$(pi "sh ~/lychee-bouw/bron/packaging/bouw.sh '$versie' ~/lychee-bouw/uit")
mkdir -p "$REPO_DIR/build"
scp -q "${SSH_OPTS[@]}" "$PI:$deb" "$REPO_DIR/build/"
echo "$REPO_DIR/build/$(basename "$deb")"

if [ "${1:-}" = installeer ]; then
    pi "sudo -n sh ~/lychee-bouw/bron/packaging/installeer.sh $deb"
fi
