#!/usr/bin/env bash
# Proves that no test of Market can change the computer it runs on (tools/market-safe/guard.py): started where the
# real commands are found first, each one stops before it starts anything. In a container on this Mac, where sudo
# and apt only note that they were called (Docker must run; seconds, no password).
#
#   tools/market-guard-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"
docker build -q -t lychee-market-file - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 sudo >/dev/null
DOCKER
exec docker run --rm -i -v "$TOOLS_DIR:/tools:ro" -v "$REPO_DIR/apps:/code/apps:ro" lychee-market-file bash -s <<'INSIDE'
bad=0
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; bad=1; }
for name in sudo su pkexec apt-get apt dpkg flatpak; do        # the "real" ones of this computer
    printf '#!/bin/sh\necho "%s $*" >> /tmp/real\n' $name > /usr/bin/$name.new; chmod 755 /usr/bin/$name.new; mv /usr/bin/$name.new /usr/bin/$name
done
mv /.dockerenv /was                                    # not a container any more
export PYTHONPATH=/tools/market-safe T=/tmp LYCHEE_TEST=1
real=$PATH safe=/tools/market-safe/bin:$PATH
stops() {    # stops <what> <command…>
    what=$1; shift; out="$("$@" 2>&1)"; code=$?
    [ $code = 3 ] && [ "$(echo "$out" | wc -l)" = 1 ] && [ "${out#FAIL  stopped before}" != "$out" ] && ok "$what: stops" || no "$what: does not stop ($code): $(echo "$out" | tail -2)"
}
for test in /tools/market*.py /tools/market-queue/*.py /tools/flathub/*.py /tools/update-test.py; do
    stops "${test#/tools/}, with the real commands" env PATH=$real python3 -B $test /code en
done
stops "own-apps-test, not in a container" sh -c 'sh /tools/own-apps-test-inside.sh remove | sed "s/.*not a container/FAIL  stopped before/"; exit 3'
# Each command by itself: all the others are the pretend ones
for name in sudo su pkexec apt-get apt dpkg flatpak; do
    cp -r /tools/market-safe/bin /tmp/without; rm /tmp/without/$name
    stops "only $name is the real one" env PATH=/tmp/without:$real python3 -B -c 'import guard; guard.only_pretend()'
    rm -r /tmp/without
done
stops "without LYCHEE_TEST" env -u LYCHEE_TEST PATH=$safe python3 -B -c 'import guard; guard.only_pretend()'
env PATH=$safe python3 -B -c 'import guard; guard.only_pretend()' && ok "the pretend commands are fine" || no "stops with the pretend commands"
# The program of the queue itself, should a test start it without all this
queue() { env PATH=$real PYTHONPATH=/code/apps/market:/code/apps/common "$@" python3 -B -c 'import jobs; print(jobs.helper(["lychee-packages", "remove", "x"], print))'; }
queue | grep -q "a test never changes" && ok "the queue refuses the real sudo" || no "the queue uses the real sudo"
flat="$(env PATH=$real HOME=/tmp/flat python3 -B /code/apps/market/flathub.py install org.example.App 2>&1)" && no "flathub.py installs in a test" || { echo "$flat" | grep -q "a test never uses" && ok "Flathub refuses the real Flatpak in a test" || no "flathub.py: $flat"; }
[ ! -e /tmp/real ] && ok "no real command was called" || no "called: $(cat /tmp/real)"
queue env -u LYCHEE_TEST >/dev/null; grep -q "^sudo -n .*lychee-packages remove x" /tmp/real && ok "(the check can fail: outside a test it does call sudo)" || no "the check proves nothing"
exit $bad
INSIDE
