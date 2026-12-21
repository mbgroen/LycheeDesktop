#!/usr/bin/env bash
# Takes the pictures of Settings for the documentation (docs/screenshots) on the
# test Pi, off-screen, in English, in the full Lychee look and with pretend
# devices (tools/docs-settings.py). Uses ~/lychee on the Pi, so run tools/to-pi.sh first.
#
#   tools/docs-shots.sh                    all of them (settings.png, settings-drives.png, …)
#   tools/docs-shots.sh drives             only the page Drives
set -euo pipefail
. "$(dirname "$0")/lib.sh"
[ $# -gt 0 ] || set -- appearance power notifications sound bluetooth drives backup

there="$(pi 'mktemp -d /tmp/lychee-docs.XXXXXX')"
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/docs-settings.py" "$PI:$there/"
pi "bash -s" <<OUTER
export there=$there pages="$*" LYCHEE_DIR=/home/$PI_USER/lychee LYCHEE_TEST=1
export HOME=\$(mktemp -d) XDG_RUNTIME_DIR=\$(mktemp -d) LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
chmod 700 "\$XDG_RUNTIME_DIR"
cat > \$there/inner.sh <<'INNER'
# The autostart of the Lychee session starts the shell, as in the test window
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C "\$LYCHEE_DIR/session/labwc" &
labwc=\$!
for i in \$(seq 30); do d=\$(ls \$XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*\$"); [ -n "\$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=\$d QT_QPA_PLATFORM=wayland
wlr-randr --output HEADLESS-1 --custom-mode 1600x900
sleep 7
for page in \$pages; do
    python3 -B \$there/docs-settings.py "\$LYCHEE_DIR" \$page > \$there/\$page.log 2>&1 &
    app=\$!; sleep 6; grim \$there/\$page.png; kill \$app; wait \$app
done
kill \$labwc
INNER
timeout 100 dbus-run-session -- bash \$there/inner.sh >/dev/null 2>&1
grep -hiE "traceback|error|\.qml:[0-9]+" \$there/*.log | grep -v xdg-desktop-portal | head
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
OUTER
for page in "$@"; do
    name="settings-$page.png"; [ "$page" = appearance ] && name=settings.png
    scp -q "${SSH_OPTS[@]}" "$PI:$there/$page.png" "$REPO_DIR/docs/screenshots/$name"
    echo "docs/screenshots/$name"
done
pi "rm -rf $there"
