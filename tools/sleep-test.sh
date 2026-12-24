#!/usr/bin/env bash
# Tests sleep and the lid off-screen, with a pretend logind and UPower (tools/sleep/logind.py):
# every way to sleep, that the lock screen really shows before it sleeps, and the lid with and
# without another screen. The computer itself stays awake. It has its own copy of the code,
# headless labwc, buses, HOME and runtime folder. The parts run at the same time, as many as the
# computer can handle: a minute, two on an old laptop.
#
#   tools/sleep-test.sh             everything
#   tools/sleep-test.sh lid docked  only these: ways idle lid docked never locks
set -euo pipefail
. "$(dirname "$0")/lib.sh"
pi '[ $(command -v wtype grim wlr-randr | wc -l) = 3 ]' || {
    echo "wtype, grim or wlr-randr is missing there (a fresh install?): sudo apt install wtype grim wlr-randr" >&2; exit 1; }
there="$(pi 'mktemp -d /tmp/lychee-sleep.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/sleep/" "$PI:$there/sleep/"
code=0
[ $# -gt 0 ] || set -- ways idle lid docked never locks
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
all=$1; shift
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME
one() (
    export part=$1 code=$all/code tools=$all/sleep there=$all/$1 HOME=$all/$1/home XDG_RUNTIME_DIR=$all/$1/run LANG=en_GB.UTF-8
    mkdir -p $HOME $there/out; mkdir -m 700 $XDG_RUNTIME_DIR
    # the outer bus is the pretend system bus, the inner one that of the session
    timeout -k 5 100 dbus-run-session -- sh -c 'export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS
        exec dbus-run-session -- bash $tools/inner.sh' </dev/null >$there/result 2>$there/errors
    echo $? > $there/code-of-end
)
most=$(( ($(nproc) + 1) / 2 )); [ $most -ge 2 ] || most=2      # at the same time: more is too much for an old laptop
for part in "$@"; do
    while [ "$(jobs -rp | wc -l)" -ge $most ]; do wait -n; done
    one $part &
done; wait
bad=0
for part in "$@"; do
    echo "-- $part"; cat $all/$part/result
    code="$(cat $all/$part/code-of-end)"; [ "$code" = 0 ] || bad=1
    [ "$code" -le 1 ] || { echo "FAIL  stopped with $code"; tail -n 5 $all/$part/errors; }
done
exit $bad
REMOTE
# What it looked like when something went wrong
if [ $code != 0 ]; then
    mkdir -p "$REPO_DIR/shots/sleep"
    rsync -am -e "ssh ${SSH_OPTS[*]}" --include='*/' --include='*.png' --exclude='*' --exclude=code "$PI:$there/" "$REPO_DIR/shots/sleep/" && echo "pictures in shots/sleep"
fi
[ $code = 0 ] && echo "All good." || echo "Something is wrong."
exit $code
