#!/usr/bin/env bash
# Starts or stops the Lychee Desktop test session on the Pi: a second labwc that
# runs as a window inside the normal desktop, with Lychee Shell inside it.
#
#   tools/testvenster.sh start     copy the files and start the test window
#   tools/testvenster.sh stop      close the test window
#   tools/testvenster.sh log       show the latest messages from the shell
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-start}" in
  start)
    "$TOOLS_DIR/naar-pi.sh"
    pi 'pkill -f "^labwc -C /.*/lycheeos/(dev|session)/labwc" || true; sleep 1
        export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0
        nohup env LYCHEE_TEST=1 LYCHEE_DIR="$HOME/lycheeos" dbus-run-session -- labwc -C "$HOME/lycheeos/session/labwc" > "$HOME/lycheeos/labwc.log" 2>&1 < /dev/null &
        sleep 3; echo "Testvenster gestart op $(cat ~/.cache/lychee/display 2>/dev/null)"'
    ;;
  stop)
    pi 'pkill -f "^labwc -C /.*/lycheeos/(dev|session)/labwc" && echo "Testvenster gesloten." || echo "Er draaide geen testvenster."'
    ;;
  log)
    pi 'tail -n 40 ~/.cache/lychee/shell.log'
    ;;
  *)
    echo "Gebruik: $0 start|stop|log" >&2; exit 1 ;;
esac
