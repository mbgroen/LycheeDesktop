#!/usr/bin/env bash
# Pictures of (almost) every screen of the code here, off-screen on the Pi, to look at a change: light, dark, large
# letters, German, a small screen. Real drives and radio stations are in them: only to look at, never for the documentation.
#
#   tools/look.sh l1 l4 dark2       these parts, at most six at the same time (a minute); see tools/look/parts.sh
#   tools/look.sh                   what the parts are
#   SMALL=800x480 tools/look.sh login-small      another small screen
#
# Pictures and one sheet with all of them (when Python has PIL): shots/look. Prints the warnings of QML.
# The Pi has no wtype (typing): it is borrowed from the container of tools/docker.sh, if that runs.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
[ $# -gt 0 ] || { grep -oE '^[a-z0-9|-]+\) .{0,150}' "$TOOLS_DIR/look/parts.sh"; exit 0; }
out="$REPO_DIR/shots/look"; rm -rf "$out"; mkdir -p "$out"
there="$(pi 'mktemp -d /tmp/lychee-look.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/code $there/out $there/bin"
for d in shell session branding themes apps; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/code/$d/" & done; wait
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR"/docs-{settings,market,backup}.py "$TOOLS_DIR/drives-pages/pretend.py" "$TOOLS_DIR/look/parts.sh" "$TOOLS_DIR/look/installing.py" "$TOOLS_DIR/files/files-env.sh" "$PI:$there/"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/camera" "$TOOLS_DIR/assistant" "$TOOLS_DIR/photos" "$PI:$there/"
if ! pi 'command -v wtype >/dev/null'; then
    docker exec "lychee-test${DOCKER_PORT:+-$DOCKER_PORT}" cat /usr/bin/wtype 2>/dev/null | pi "cat > $there/bin/wtype; chmod +x $there/bin/wtype; [ -s $there/bin/wtype ] || rm $there/bin/wtype" || true     # without Docker: no typing
fi
# No name of a real Wi-Fi network, and no looking for media servers
pi "sed -i 's/subtitle: Wifi.summary/subtitle: \"Home\"/' $there/code/shell/QuickPanel.qml; sed -i '/^def discover(wait=3.0):/a\    return []' $there/code/apps/music/dlna.py"
one() {
    local size=1600x900 lang=en_GB.UTF-8
    case $1 in de*) lang=de_DE.UTF-8 ;; esac; case $1 in *small*) size=${SMALL:-1024x600} ;; esac
    pi "export there=$there part=$1 size=$size LANG=$lang LANGUAGE=${lang%%_*} HOME=$there/home-$1/pi XDG_RUNTIME_DIR=$there/rt-$1
        mkdir -p \$HOME \$XDG_RUNTIME_DIR; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY; export LYCHEE_TEST=1
        timeout 200 dbus-run-session -- bash $there/parts.sh </dev/null >$there/run-$1.log 2>&1" || true
}
n=0; for part in "$@"; do one "$part" & n=$((n + 1)); [ $((n % 6)) != 0 ] || wait; done; wait
rsync -a -e "ssh ${SSH_OPTS[*]}" --include='*.png' --exclude='*' "$PI:$there/out/" "$out/"
pi "cat $there/run-*.log $there/out/*.log 2>/dev/null" | sed 's/\x1b\[[0-9;]*m//g' | grep -E '\.qml:[0-9]+|Traceback|Error:' | grep -vE 'portal|pipewire|of null|Cover\.qml' \
    | sed -E 's/^.*(shell|apps)\//\1\//' | cut -c1-200 | sort | uniq -c | sort -rn | head -30 || true
python3 "$TOOLS_DIR/look/sheet.py" "$out/sheet.png" 3 850 "$out"/*.png 2>/dev/null && echo "$out/sheet.png" || ls "$out"
