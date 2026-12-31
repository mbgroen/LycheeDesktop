#!/usr/bin/env bash
# Builds the packages of Lychee (lychee-desktop, lychee-pi, lychee-apps and our own apps) on the test Pi and puts them in build/.
#
#   tools/package.sh            build
#   tools/package.sh install    build and install it there
#
# The version is packaging/VERSION plus the time (UTC, like the package
# repository) and the commit; ".modified" when there are uncommitted changes.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

base=$(cat "$REPO_DIR/packaging/VERSION")
version="$base~$(date -u +%Y%m%d%H%M).$(git -C "$REPO_DIR" rev-parse --short HEAD)"
[ -z "$(git -C "$REPO_DIR" status --porcelain -- shell session themes branding apps packaging)" ] || version="$version.modified"

pi 'rm -rf ~/lychee-build && mkdir -p ~/lychee-build/src ~/lychee-build/out'
# With tar: a fresh system has no rsync yet
COPYFILE_DISABLE=1 tar -C "$REPO_DIR" --no-xattrs --exclude __pycache__ --exclude .DS_Store -czf - \
    shell session themes branding apps packaging | pi 'tar -C lychee-build/src -xzf -'
deb=$(pi "sh ~/lychee-build/src/packaging/build.sh '$version' ~/lychee-build/out")
mkdir -p "$REPO_DIR/build"
for name in lychee-desktop lychee-pi lychee-apps $(sed -n 's/^Package: //p' "$REPO_DIR"/packaging/app-*.control.in); do
    file="${name}_${deb##*/lychee-desktop_}"
    scp -q "${SSH_OPTS[@]}" "$PI:${deb%/*}/$file" "$REPO_DIR/build/"
    echo "$REPO_DIR/build/$file"
done

if [ "${1:-}" = install ]; then
    pi "sudo -n sh ~/lychee-build/src/packaging/install.sh $deb"
fi
