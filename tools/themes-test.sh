#!/usr/bin/env bash
# Tests your own themes on the Pi: what a theme file may hold, saving, adding and removing
# one in Settings with the real file window, and that the shell, the apps and the login
# screen follow. Off-screen, with its own copy of the code, headless labwc, D-Bus session,
# HOME and runtime folder and a pretend sudo. Pictures go to shots/themes-*.png.
#
#   tools/themes-test.sh          half a minute
#   tools/themes-test.sh files    only the theme files, on this computer
set -euo pipefail
. "$(dirname "$0")/lib.sh"
python3 -B "$TOOLS_DIR/themes/files.py" "$REPO_DIR"
[ "${1:-}" != files ] || exit 0
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-themes.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
for dir in themes apps session branding shell; do rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/$dir/"; done
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/themes/walk.py" "$PI:$there/"
scp -q "${SSH_OPTS[@]}" "$REPO_DIR/docs/themes.md" "$PI:$there/docs-themes.md"
code=0
pi "bash -s" "$there" <<'REMOTE' || code=$?
export there=$1 LYCHEE_DIR=$1 LYCHEE_TEST=sudo LANG=en_GB.UTF-8 LANGUAGE=en PATH=$1/bin:$PATH
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME AT_SPI_BUS_ADDRESS
mkdir -p $there/out $there/bin
cat > $there/bin/sudo <<'SUDO'
#!/bin/sh
case "$*" in *greeter-theme*) ;; *) exit 1 ;; esac
case "$*" in *"greeter-theme - "*) cat > "$HOME/sudo-stdin" ;; esac
echo "$*" > "$HOME/sudo-args"
SUDO
chmod +x $there/bin/sudo
# The AT-SPI bindings, which press the buttons of the file window, unpacked here when the computer does not have them
if ! ls /usr/lib/*/girepository-1.0/Atspi-2.0.typelib >/dev/null 2>&1; then
    mkdir $there/debs && (cd $there/debs && apt-get download gir1.2-atspi-2.0 gir1.2-freedesktop >/dev/null 2>&1; for d in *.deb; do dpkg -x "$d" $there/root; done)
    export GI_TYPELIB_PATH=$(echo $there/root/usr/lib/*/girepository-1.0)
fi
one() (          # one <part>: a screen, a HOME and a D-Bus of its own
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    timeout -k 5 80 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland XDG_CURRENT_DESKTOP=Lychee GDK_BACKEND=wayland
      dbus-update-activation-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP GDK_BACKEND
      wlr-randr --output HEADLESS-1 --custom-mode 1500x900
      [ $part = window ] && gsettings set org.gnome.desktop.interface toolkit-accessibility true
      qs -p $there/shell >$there/$part-shell.log 2>&1 & shell=$!
      sleep 5
      python3 -u -B $there/walk.py $there $there/out $part >$there/$part.txt 2>$there/$part.log
      kill $shell $labwc' >/dev/null 2>&1 </dev/null || { [ $? = 124 ] && echo "FAIL $part: not finished in 80 s" >>$there/$part.txt; }
)
for part in walk window; do one $part & done; wait
cat $there/*.txt | grep -E "^(ok|FAIL)"
cat $there/*.log | grep -E "Traceback|Error|theme:|\.qml:[0-9]+|WARN|ERROR" | grep -vE "portal|of null|pipewire|File does not exist" | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-220 | sort | uniq -c | head -20
! cat $there/*.txt | grep -q FAIL
REMOTE
rm -f "$REPO_DIR"/shots/themes-*.png
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
ls "$REPO_DIR"/shots/themes-*.png
exit $code
