#!/usr/bin/env bash
# Tests that our own apps (Music, Photos, Camera Studio, Pi Lab, Pit Crew) are packages of their own: updating
# from 3.26.0, where they were part of lychee-desktop, keeps them all; a removed one goes completely, stays away
# with every way to update, and comes back when asked; and Setup removes what you leave out. With the real apt and
# dpkg and empty packages for what they need, in containers on this Mac (Docker must run; no password).
#
#   tools/own-apps-test.sh [case…]     all of them at the same time (half a minute), or only these
set -euo pipefail
. "$(dirname "$0")/lib.sh"
before=840f865      # 3.26.0
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir -p "$work/old" "$work/new"
git -C "$REPO_DIR" archive "$before" shell session themes branding apps packaging | tar -x -C "$work/old"
COPYFILE_DISABLE=1 tar -C "$REPO_DIR" --no-xattrs --exclude __pycache__ --exclude .DS_Store -cf - shell session themes branding apps packaging | tar -x -C "$work/new"
cp "$TOOLS_DIR/own-apps-test-inside.sh" "$work/inside.sh"
cat > "$work/Dockerfile" <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 sudo dpkg-dev libglib2.0-bin >/dev/null
COPY old /src/old
COPY new /src/new
COPY inside.sh /inside.sh
RUN sh /inside.sh prepare
DOCKER
docker build -q -t lychee-own-apps "$work" >/dev/null || { docker build -t lychee-own-apps "$work" 2>&1 | tail -30; exit 1; }
bad=0
cases="${*:-market market-one apt-upgrade apt-get-upgrade full-upgrade 32-bit removed-market removed-market-one removed-apt-upgrade removed-full-upgrade remove setup pictures}"
for one in $cases; do docker run --rm lychee-own-apps sh /inside.sh "$one" > "$work/$one.txt" 2>&1 & done
wait
for one in $cases; do
    echo "-- $one"; grep -E "^(ok|FAIL)" "$work/$one.txt" || { echo "FAIL  no result:"; tail -5 "$work/$one.txt"; bad=1; }
    ! grep -q "^FAIL" "$work/$one.txt" || { bad=1; grep -vE "^(ok|FAIL)" "$work/$one.txt" | tail -8; }
done
exit $bad
