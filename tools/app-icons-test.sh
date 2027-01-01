#!/usr/bin/env bash
# Installs a pretend app while the shell runs, off-screen on the test Pi (its own
# HOME, D-Bus session and copy of the code): its icon must show at once. Also
# pictures the coloured tiles of apps without an icon, in shots/app-icons.png.
#
#   tools/app-icons-test.sh            a package
#   tools/app-icons-test.sh flathub    the first app from Flathub: only what lychee-session makes is there when the
#                                      shell starts, and the rest comes in steps, as Flatpak does it
#                                      (also ON=docker)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-appicons.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/out"
for dir in shell session themes branding; do
    rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/app-icons/shell.qml" "$PI:$there/code/shell/shell.qml"

pi "there=$there kind=${1:-package} bash -s" <<'REMOTE'
export HOME=$there/home XDG_RUNTIME_DIR=$there/rt XDG_DATA_HOME=$there/home/.local/share
export LYCHEE_DIR=$there/code LYCHEE_OUT=$there/out LYCHEE_INSTALL=$there/install.sh LANG=en_GB.UTF-8
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME
theme=$XDG_DATA_HOME/icons/hicolor
mkdir -p $theme/48x48/apps $XDG_DATA_HOME/applications $XDG_RUNTIME_DIR; chmod 700 $XDG_RUNTIME_DIR
# The icon cache of before the install, as on a real computer
cp /usr/share/icons/hicolor/index.theme $theme/
picture="$(find /usr/share/icons/hicolor/48x48/apps -name '*.png' | head -1)"
cp "$picture" $theme/48x48/apps/lychee-early.png
gtk-update-icon-cache -q $theme
cat > $LYCHEE_INSTALL <<INSTALL
sleep 1
cp "$picture" $theme/48x48/apps/lychee-late.png
gtk-update-icon-cache -q $theme
printf '[Desktop Entry]\nType=Application\nName=Late\nExec=true\nIcon=lychee-late\n' > $XDG_DATA_HOME/applications/late.desktop
INSTALL
if [ $kind = flathub ]; then
    exports=$XDG_DATA_HOME/flatpak/exports/share files=$XDG_DATA_HOME/flatpak/app/late
    eval "$(grep -E '^(flathub=|mkdir -p "\$flathub|export XDG_DATA_DIRS)' $there/code/session/lychee-session)"      # the same as in a session
    cat > $LYCHEE_INSTALL <<INSTALL
mkdir -p $XDG_DATA_HOME/flatpak/repo
sleep 1
mkdir -p $files; sleep 0.3
mkdir -p $exports; sleep 0.3
mkdir -p $exports/icons/hicolor/48x48/apps $exports/applications; sleep 0.3
cp "$picture" $files/icon.png; printf '[Desktop Entry]\nType=Application\nName=Late\nExec=true\nIcon=lychee-late\n' > $files/late.desktop
ln -s $files/icon.png $exports/icons/hicolor/48x48/apps/lychee-late.png
ln -s $files/late.desktop $exports/applications/late.desktop
INSTALL
fi
QT_QPA_PLATFORM=offscreen timeout 30 dbus-run-session -- qs -p $there/code/shell </dev/null >$there/out/log 2>&1
REMOTE

rm -f "$REPO_DIR/shots/app-icons.png"
scp -q "${SSH_OPTS[@]}" "$PI:$there/out/app-icons.png" "$REPO_DIR/shots/"
log="$(pi "cat $there/out/log" | sed 's/\x1b\[[0-9;]*m//g')"
grep ICONTEST <<<"$log" || true
grep -E '\.qml:[0-9]+' <<<"$log" | head -5 || true
grep -q 'ICONTEST after .*shown=\[..*\]' <<<"$log" || { echo "FAILED: the new app has no icon" >&2; exit 1; }
echo "Passed. Picture: shots/app-icons.png"
