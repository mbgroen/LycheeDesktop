#!/usr/bin/env bash
# Tests Files (Nemo) in Lychee: that folders open in it, that our defaults only count in a
# session called Lychee and give way to someone's own choice, the terminal it opens, packing
# and unpacking, and that open windows follow the theme and the clock. Off-screen, with its
# own copy of the code, headless labwc, D-Bus session, HOME and runtime folder.
# Pictures go to shots/files-*.png; look at them.
#
#   tools/files-test.sh          (half a minute; ON=docker or ON=pc for another computer)
#
# Where Nemo is not installed yet, it is unpacked in a folder of its own (no password).
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-files.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code"
for dir in shell session branding themes apps; do rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"; done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/files/walk.py" "$TOOLS_DIR/files/files-env.sh" "$PI:$there/"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=$?
export there=$1 LYCHEE_DIR=$1/code LYCHEE_TEST=1 LANG=en_GB.UTF-8 LANGUAGE=en
export HOME=$there/home XDG_RUNTIME_DIR=$there/run XDG_CURRENT_DESKTOP=Lychee:labwc:wlroots
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME AT_SPI_BUS_ADDRESS
mkdir -p $there/out $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
. $there/files-env.sh || exit 1
python3 -B $LYCHEE_DIR/session/lychee-labwc    # as at login: also the icons of the title bars
timeout -k 5 110 dbus-run-session -- bash -c '
    WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $HOME/.config/lychee/labwc >/dev/null 2>&1 & labwc=$!
    for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland GDK_BACKEND=wayland
    dbus-update-activation-environment --all
    wlr-randr --output HEADLESS-1 --custom-mode 1600x900
    gsettings set org.gnome.desktop.interface toolkit-accessibility true
    python3 -B $there/walk.py; code=$?
    kill $labwc; wait $labwc 2>/dev/null; exit $code' < /dev/null 2>$there/out/log
code=$?
for p in $(pgrep -u "$(id -u)" .); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p; done 2>/dev/null
exit $code
REMOTE
rm -f "$REPO_DIR"/shots/files-*.png
scp -q "${SSH_OPTS[@]}" "$PI:$there/out/*.png" "$REPO_DIR/shots/" || true
[ "$code" = 0 ] || pi "grep -v 'dbus-daemon\|Gtk-WARNING' $there/out/log | tail -15"
exit "$code"
