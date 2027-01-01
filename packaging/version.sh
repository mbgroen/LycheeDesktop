#!/bin/sh
# Prints the version of the packages built from this checkout: packaging/VERSION, the time of the
# commit (UTC) and the commit, for example 3.36.1~202701011830.1234567. Not the time of building: the
# image and the package repository are built apart from the same commit, and our own apps only go
# with exactly their own lychee-desktop, so the same commit must give the same version everywhere.
#
#   packaging/version.sh
#
# With uncommitted changes it is the time of now, and ".modified" at the end: each such build is a
# newer one. Needs git; a shallow checkout (GitHub Actions) is enough.
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
base="$(cat "$repo/packaging/VERSION")"
commit="$(git -C "$repo" rev-parse HEAD | cut -c1-7)"     # --short is longer in some checkouts
if [ -z "$(git -C "$repo" status --porcelain -- shell session themes branding apps packaging)" ]; then
    echo "$base~$(TZ=UTC git -C "$repo" log -1 --format=%cd --date=format-local:%Y%m%d%H%M).$commit"
else
    echo "$base~$(date -u +%Y%m%d%H%M).$commit.modified"
fi
