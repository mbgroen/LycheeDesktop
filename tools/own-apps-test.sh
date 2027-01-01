#!/usr/bin/env bash
# Tests that our own apps (Music, Photos, Camera Studio, Pi Lab, Pit Crew) are packages of their own: updating
# from 3.26.0, where they were part of lychee-desktop, keeps them all; a removed one goes completely, stays away
# with every way to update, and comes back when asked; Setup removes what you leave out; and an app removed on
# a fresh image comes back from the package repository, which was built apart (image). With the real apt and
# dpkg and empty packages for what they need, in containers on this Mac (Docker must run; no password).
#
#   tools/own-apps-test.sh [case…]     all of them at the same time (half a minute), or only these
#   BEFORE=<commit> tools/own-apps-test.sh      updating from that commit, for example the last beta
set -euo pipefail
. "$(dirname "$0")/lib.sh"
before="${BEFORE:-840f865}"      # 3.26.0
image="lychee-own-apps-$before"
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
docker build -q -t "$image" "$work" >/dev/null || { docker build -t "$image" "$work" 2>&1 | tail -30; exit 1; }
bad=0
# The version: the same commit gives the same one in every checkout (the image is built from the tag, the repository
# from the branch, both shallow), whatever the time zone and the moment; a change gives .modified
copy="$work/copy"; commit() { git -C "$copy" -c user.name=t -c user.email=t@localhost "$@"; }
mkdir -p "$copy"; cp -R "$work/new/packaging" "$copy/"; git -C "$copy" init -q -b main
commit add -A; GIT_COMMITTER_DATE="2027-01-01T00:30:00+0100" commit commit -qm one; commit tag v1
git clone -q --depth 1 "file://$copy" "$work/repository" 2>/dev/null; git clone -q --depth 1 --branch v1 "file://$copy" "$work/image" 2>/dev/null
git -C "$work/image" config core.abbrev 12
one="$(TZ=Asia/Tokyo sh "$work/repository/packaging/version.sh")"; two="$(TZ=America/New_York sh "$work/image/packaging/version.sh")"
expect="$(cat "$REPO_DIR/packaging/VERSION")~202612312330.$(git -C "$copy" rev-parse HEAD | cut -c1-7)"
echo "x" >> "$work/image/packaging/pi.files"; changed="$(sh "$work/image/packaging/version.sh")"
say() { if [ "$1" = 0 ]; then echo "ok    $2"; else echo "FAIL  $2"; bad=1; fi; }
echo "-- version"
[ "$one" = "$expect" ] && [ "$two" = "$expect" ] && say 0 "the same commit gives the same version" || say 1 "another version: $one, $two, not $expect"
case "$changed" in *.modified) say 0 "a change gives .modified" ;; *) say 1 "no .modified: $changed" ;; esac
[ "$(grep -l 'packaging/version.sh' "$REPO_DIR"/.github/workflows/image.yml "$REPO_DIR"/.github/workflows/package-repository.yml "$TOOLS_DIR/package.sh" | wc -l)" -eq 3 ] && say 0 "the image, the repository and package.sh use it" || say 1 "a build has a version of its own"
cases="${*:-market market-one apt-upgrade apt-get-upgrade full-upgrade 32-bit removed-market removed-market-one removed-apt-upgrade removed-full-upgrade remove image setup pictures}"
for one in $cases; do docker run --rm "$image" sh /inside.sh "$one" > "$work/$one.txt" 2>&1 & done
wait
for one in $cases; do
    echo "-- $one"; grep -E "^(ok|FAIL)" "$work/$one.txt" || { echo "FAIL  no result:"; tail -5 "$work/$one.txt"; bad=1; }
    ! grep -q "^FAIL" "$work/$one.txt" || { bad=1; grep -vE "^(ok|FAIL)" "$work/$one.txt" | tail -8; }
done
exit $bad
