#!/usr/bin/env bash
# Follows real sleep while someone at the computer lets it sleep and wakes it:
# the lock screen, the lid, the screens, Wi-Fi and sound, one line for each change.
#   ON=pc tools/sleep-real.sh start     (again after every restart)
#   ON=pc tools/sleep-real.sh show      what happened since then
#   ON=pc tools/sleep-real.sh alarm     sleeps and wakes by itself after 90 seconds, for when nobody
#                                       is there (sudo: Terminal tab); if waking fails, someone must go there
#   ON=pc tools/sleep-real.sh stop
# The steps are in docs/testing-on-the-pc.md, "Sleep and the lid, by hand".
set -euo pipefail
. "$(dirname "$0")/lib.sh"

case "${1:-show}" in
    start)
        pi 'cat > ~/.cache/lychee-sleep-watch.py' < "$TOOLS_DIR/sleep/watch.py"
        pi 'systemctl --user stop lychee-sleep-watch 2>/dev/null; rm -f ~/.cache/lychee-sleep.log
            wl=$(cd "$XDG_RUNTIME_DIR" && ls -d wayland-? | tail -1)
            systemd-run --user -q --collect --unit lychee-sleep-watch -E WAYLAND_DISPLAY="$wl" \
                sh -c "exec python3 -B ~/.cache/lychee-sleep-watch.py > ~/.cache/lychee-sleep.log 2>&1"
            sleep 2; cat ~/.cache/lychee-sleep.log' ;;
    show)
        pi 'cat ~/.cache/lychee-sleep.log
            cd /sys/power/suspend_stats && echo "slept: $(cat success) times, failed: $(cat fail) $(cat last_failed_dev 2>/dev/null | tr "\n" " ")"
            echo "programs that crashed: $(ls /var/lib/systemd/coredump 2>/dev/null | wc -l)"
            journalctl --user -b --no-pager -o short -g "sleep:|suspend|lock.*(fail|error|stopp)" 2>/dev/null | tail -15 | cut -c1-200' ;;
    alarm)
        pi 'cat > ~/.cache/lychee-sleep-alarm.sh' < "$TOOLS_DIR/sleep/alarm.sh"
        ssh -t "${SSH_OPTS[@]}" "$PI" "sh ~/.cache/lychee-sleep-alarm.sh ${2:-90}" ;;
    stop) pi 'systemctl --user stop lychee-sleep-watch; rm -f ~/.cache/lychee-sleep*' ;;
    *) sed -n '2,10p' "$0"; exit 1 ;;
esac
