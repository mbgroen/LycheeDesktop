#!/usr/bin/env bash
# Tests the engine of the assistant (apps/assistant) on the test Pi with the real goose and a
# pretend model, so it costs nothing and needs no key (under half a minute, no password):
#
#   tools/assistant-test.sh [chat|escape|folders|network|keys…]
#
#   chat      questions and commands with both providers, permission, going on after a restart
#   escape    the pretend model tries to get out of the fence and to find the key
#   folders   which folders it may not work in
#   network   an extension outside the fence reaches the network, the assistant itself does not
#   keys      the keyring, with a session bus, keyring and HOME of its own
#
# Where lychee-goose is not installed, goose is fetched once into ~/.cache/lychee-test (packaging/goose.json).
set -euo pipefail
. "$(dirname "$0")/lib.sh"
parts="${*:-chat escape folders network keys}"
there="$(pi 'mktemp -d /tmp/lychee-assistant.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -a --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps/assistant" "$PI:$there/app/"
rsync -a --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/assistant" "$REPO_DIR/packaging/goose.json" "$PI:$there/"
pi "there=$there parts='$parts' bash -s" <<'OUTER'
set -u
export PYTHONDONTWRITEBYTECODE=1
goose=/usr/lib/lychee-goose/goose
if [ ! -x $goose ]; then
    value() { python3 -c "import json,sys; print(json.load(open('$there/goose.json'))['$1'])"; }
    cache=~/.cache/lychee-test/goose-$(value version); goose=$cache/goose
    if [ ! -x $goose ]; then
        mkdir -p $cache
        curl -fsSL -o $cache/goose.tar.bz2 "$(value url)" && echo "$(value sha256)  $cache/goose.tar.bz2" | sha256sum -c --quiet \
            && tar xjf $cache/goose.tar.bz2 -C $cache goose && rm $cache/goose.tar.bz2 || { echo "goose could not be fetched"; exit 1; }
    fi
fi
bad=0
alone() {   # a session bus, HOME and runtime folder of its own
    mkdir -p $there/$1/home $there/$1/run; chmod 700 $there/$1/run
    env -i PATH="$PATH" LANG="${LANG:-C.UTF-8}" PYTHONDONTWRITEBYTECODE=1 HOME=$there/$1/home XDG_RUNTIME_DIR=$there/$1/run KEYRING=$1 \
        dbus-run-session --config-file=${3:-/usr/share/dbus-1/session.conf} -- bash -c "$2 python3 $there/assistant/test.py $there/app/assistant x keys" 2>&1 | grep -v '^\*\*\|gnome-keyring-daemon'
    return ${PIPESTATUS[0]}
}
# All at once: each has a goose, folder, model and fence of its own
part() {
    if [ $1 != keys ]; then timeout 100 python3 $there/assistant/test.py $there/app/assistant $goose $1 2>&1; return; fi
    alone some "printf test | gnome-keyring-daemon --unlock --components=secrets >/dev/null 2>&1; sleep 1;" || return 1
    printf '%s\n' '<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen><policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>' > $there/empty.conf
    alone none "" $there/empty.conf
}
declare -A running
for name in $parts; do part $name > $there/$name.log & running[$name]=$!; done
for name in $parts; do wait ${running[$name]} || bad=1; echo "== $name"; cat $there/$name.log; done
[ $bad = 0 ] && echo "all good" || { echo "something is wrong"; exit 1; }
OUTER
