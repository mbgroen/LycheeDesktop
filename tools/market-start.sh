#!/usr/bin/env bash
# How long does Market take to start? Its window and its apps, off-screen on the Pi: first without the kept list of
# apps, then three times with it.
#
#   tools/market-start.sh [commit]     the code here; with a commit (develop) also that one (half a minute)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-start.XXXXXX')"; old="$(mktemp -d)"; trap 'rm -rf "$old"; pi "rm -rf $there"' EXIT
names=new
pi "mkdir -p $there/new"
for d in apps themes branding shell; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/new/$d/"; done
if [ $# -gt 0 ]; then
    git -C "$REPO_DIR" archive "$1" apps themes branding shell | tar x -C "$old"
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$old/" "$PI:$there/old/"; names="old new"
fi
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/market-safe" "$PI:$there/"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/market-start.py" "$PI:$there/"
for n in $names; do
    echo "== $n"
    pi "export there=$there n=$n HOME=$there/home-$n XDG_RUNTIME_DIR=$there/rt-$n LYCHEE_TEST=1 PATH=$there/market-safe/bin:\$PATH LANG=en_GB.UTF-8 LANGUAGE=en
        mkdir -p \$HOME \$XDG_RUNTIME_DIR; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
        timeout 150 dbus-run-session -- bash -c '
            WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 labwc >/dev/null 2>&1 & labwc=\$!
            for i in \$(seq 30); do d=\$(ls \$XDG_RUNTIME_DIR | grep -m1 \"^wayland-[0-9]*\$\"); [ -n \"\$d\" ] && break; sleep 0.2; done
            export WAYLAND_DISPLAY=\$d QT_QPA_PLATFORM=wayland
            for i in 1 2 3 4; do PYTHONPATH=\$there/market-safe timeout 30 python3 -B \$there/market-start.py \$there/\$n 2>&1 | grep -E \"^window|Error|qml:\" | head -8; done
            kill \$labwc' </dev/null 2>/dev/null"
done
