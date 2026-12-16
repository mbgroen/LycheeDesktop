#!/usr/bin/env bash
# Starts or stops the Lychee Desktop test session on the Pi: a second labwc that
# runs as a window inside the normal desktop, with Lychee Shell inside it.
#
#   tools/test-window.sh start     copy the files and start the test window
#   tools/test-window.sh stop      close the test window
#   tools/test-window.sh log       show the latest messages from the shell
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-start}" in
  start)
    "$TOOLS_DIR/to-pi.sh"
    pi 'pkill -f "^labwc -C /.*/lychee/session/labwc" || true; sleep 1
        export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0
        nohup env LYCHEE_TEST=1 LYCHEE_DIR="$HOME/lychee" dbus-run-session -- labwc -C "$HOME/lychee/session/labwc" > "$HOME/.cache/lychee/labwc.log" 2>&1 < /dev/null &
        sleep 3; echo "Test window started on $(cat ~/.cache/lychee/display 2>/dev/null)"'
    ;;
  stop)
    pi 'pkill -f "^labwc -C /.*/lychee/session/labwc" && echo "Test window closed." || echo "No test window was running."'
    ;;
  log)
    pi 'tail -n 40 ~/.cache/lychee/shell.log'
    ;;
  *)
    echo "Usage: $0 start|stop|log" >&2; exit 1 ;;
esac
