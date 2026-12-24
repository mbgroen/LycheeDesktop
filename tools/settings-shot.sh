#!/usr/bin/env bash
# Takes a screenshot of one Settings page on the test Pi, off-screen: its own
# headless labwc, D-Bus session, HOME and runtime folder, so nothing touches the
# desktop you are using (see docs/testing-on-the-pi.md). Uses ~/lychee on the
# Pi, so run tools/to-pi.sh first.
#
#   tools/settings-shot.sh users         the page --users (any page key of Settings)
#   tools/settings-shot.sh overview      the overview Settings starts with
#   tools/settings-shot.sh printers 15   wait 15 seconds instead of 9 before the picture
#   LYCHEE_COMPUTER=laptop tools/settings-shot.sh input   on a pretend computer
#
# Prints the path of the picture in shots/, and only the errors of Settings.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

page="${1:?usage: tools/settings-shot.sh PAGE [SECONDS]}"
wait="${2:-9}"
mkdir -p "$REPO_DIR/shots"
out="$REPO_DIR/shots/settings-$page-$(date +%Y%m%d-%H%M%S).png"

pi "bash -s" <<EOF
export HOME=\$(mktemp -d) XDG_RUNTIME_DIR=\$(mktemp -d)
# A pretend computer (apps/common/hardware.py)
export LYCHEE_COMPUTER=${LYCHEE_COMPUTER:-}
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
chmod 700 "\$XDG_RUNTIME_DIR"
# The Sound page shows the real speakers: it only reads them
[ "$page" = sound ] && export PULSE_SERVER=unix:/run/user/\$(id -u)/pulse/native
dbus-run-session -- bash -c '
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 &
  for i in \$(seq 30); do d=\$(ls \$XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*\$"); [ -n "\$d" ] && break; sleep 0.2; done
  export WAYLAND_DISPLAY=\$d QT_QPA_PLATFORM=wayland
  wlr-randr --output HEADLESS-1 --custom-mode 1100x760 >/dev/null 2>&1
  python3 /home/$PI_USER/lychee/apps/settings/settings.py --$page >/tmp/lychee-settings-shot-$page.log 2>&1 &
  sleep $wait
  grim /tmp/lychee-settings-shot-$page.png
  kill %2 %1 2>/dev/null; wait 2>/dev/null' >/dev/null 2>&1
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
grep -iE "error|traceback|exception|\.qml:[0-9]+" /tmp/lychee-settings-shot-$page.log | grep -v "xdg-desktop-portal" | head -20 || true
EOF
scp -q "${SSH_OPTS[@]}" "$PI:/tmp/lychee-settings-shot-$page.png" "$out"
echo "$out"
