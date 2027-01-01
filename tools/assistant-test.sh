#!/usr/bin/env bash
# Tests the engine of the assistant (apps/assistant) on the test Pi with the real goose and a
# pretend model, so it costs nothing and needs no key (half a minute, no password):
#
#   tools/assistant-test.sh [chat|escape|folders|words|addon|address|file|files|options|network|keys…]
#   ON=docker tools/assistant-test.sh    the parts about extensions in a container on this Mac, with the network
#
#   chat      questions and commands with both providers, permission, going on after a restart
#   escape    the pretend model tries to get out of the fence and to find the key
#   folders   which folders it may not work in
#   words     what someone pastes to add an extension
#   addon     an extension: its fence, folders and key, and what the assistant cannot do with it
#   address   an extension with a web address
#   file      extension files (.mcpb): reading, unpacking, settings, Node (only docker), parts from the internet (only docker)
#   terminal  the terminal version (pitcrew): its keys, permission, keyring, together with the window, over a broken connection
#   network   an extension reaches the internet but not the Pi itself, and the assistant neither (needs passt)
#   files     files and pictures that are added to a question: only those, read-only
#   options   what counts for one conversation: thinking, and the internet off, for the extensions only, or on (that needs passt)
#   own       real files start here, without the network and with pretend settings: OWN="a.mcpb b.mcpb"
#   keys      the keyring, with a session bus, keyring and HOME of its own
#
# Where lychee-goose is not installed, goose is fetched once into ~/.cache/lychee-test (packaging/goose.json).
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ "${ON:-pi}" = docker ]; then      # a container of its own: with pasta, and a neighbour for the home network
    [ $# -gt 0 ] || set -- words addon address file files options terminal network
    docker build -q -t lychee-assistant-test - >/dev/null <<'FILE'
FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-gi bubblewrap passt nodejs python3-textual tmux locales python3-venv ca-certificates curl bzip2 procps rsync hostname && useradd -m michiel
FILE
    box="lychee-assistant-$$"; there=/tmp/lychee-assistant.docker
    trap 'docker rm -f "$box" "$box-next" >/dev/null 2>&1' EXIT
    docker run -d --name "$box-next" --init lychee-assistant-test python3 -m http.server 8000 >/dev/null
    docker run -d --name "$box" --init --security-opt seccomp=unconfined --security-opt apparmor=unconfined --security-opt systempaths=unconfined \
        --device /dev/net/tun -v lychee-assistant-goose:/home/michiel/.cache lychee-assistant-test sleep 1000 >/dev/null
    next="$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$box-next")"
    docker exec "$box" sh -c "chown michiel /home/michiel/.cache; mkdir -p $there/app"
    docker cp -q "$REPO_DIR/apps/assistant" "$box:$there/app/"; docker cp -q "$REPO_DIR/apps/common" "$box:$there/app/"; docker cp -q "$REPO_DIR/themes" "$box:$there/"; docker cp -q "$TOOLS_DIR/assistant" "$box:$there/"; docker cp -q "$REPO_DIR/packaging/goose.json" "$box:$there/"
    docker exec "$box" mkdir "$there/own"; for file in ${OWN:-}; do docker cp -q "$file" "$box:$there/own/"; done
    docker exec "$box" chown -R michiel "$there"
    pi() { docker exec -i -u michiel -e NEIGHBOUR="$next" -e OWN_FILES="$there/own" "$box" bash -c "$1"; }
    parts="$*"
else
parts="${*:-chat escape folders words addon address file files options terminal network keys}"
there="$(pi 'mktemp -d /tmp/lychee-assistant.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -a --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps/assistant" "$REPO_DIR/apps/common" "$PI:$there/app/"
rsync -a --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/assistant" "$REPO_DIR/themes" "$REPO_DIR/packaging/goose.json" "$PI:$there/"
[ -z "${OWN:-}" ] || rsync -a -e "ssh ${SSH_OPTS[*]}" $OWN "$PI:$there/own/"
fi
pi "OWN_FILES=$there/own there=$there parts='$parts' bash -s" <<'OUTER'
set -u
export PYTHONDONTWRITEBYTECODE=1 OWN_FILES
goose=$(bash $there/assistant/goose.sh $there/goose.json) || exit 1
bad=0
# Debian's own Textual, unpacked beside goose where it is not installed
textual=$HOME/.cache/lychee-test/textual/usr/lib/python3/dist-packages
if case " $parts " in *" terminal "*) ! python3 -c "import textual" 2>/dev/null ;; *) false ;; esac && [ ! -d $textual ]; then
    (mkdir -p $there/debs && cd $there/debs && apt-get download python3-textual python3-platformdirs python3-typing-extensions >/dev/null 2>&1
     for deb in *.deb; do dpkg -x $deb $HOME/.cache/lychee-test/textual; done)
fi
alone() {   # a session bus, HOME and runtime folder of its own
    mkdir -p $there/$1/home $there/$1/run; chmod 700 $there/$1/run
    env -i PATH="$PATH" LANG="${LANG:-C.UTF-8}" PYTHONDONTWRITEBYTECODE=1 HOME=$there/$1/home XDG_RUNTIME_DIR=$there/$1/run KEYRING=$1 \
        dbus-run-session --config-file=${3:-/usr/share/dbus-1/session.conf} -- bash -c "$2 python3 $there/assistant/test.py $there/app/assistant x keys" 2>&1 | grep -v '^\*\*\|gnome-keyring-daemon'
    return ${PIPESTATUS[0]}
}
# All at once: each has a goose, folder, model and fence of its own
part() {
    if [ $1 = terminal ]; then PYTHONPATH=$textual timeout 170 python3 $there/assistant/terminal_test.py $there/app/assistant $goose ${PICTURES:+$there/pictures} 2>&1; return; fi
    if [ $1 != keys ]; then timeout 170 python3 $there/assistant/test.py $there/app/assistant $goose $1 2>&1; return; fi
    alone some "printf test | gnome-keyring-daemon --unlock --components=secrets >/dev/null 2>&1; sleep 1;" || return 1
    printf '%s\n' '<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen><policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>' > $there/empty.conf
    alone none "" $there/empty.conf
}
declare -A running
for name in $parts; do part $name > $there/$name.log & running[$name]=$!; done
for name in $parts; do wait ${running[$name]} || bad=1; echo "== $name"; cat $there/$name.log; done
[ $bad = 0 ] && echo "all good" || { echo "something is wrong"; exit 1; }
OUTER
