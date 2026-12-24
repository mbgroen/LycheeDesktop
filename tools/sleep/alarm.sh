#!/bin/sh
# On the computer itself: sets its alarm clock and lets Lychee put it to sleep (see tools/sleep-real.sh).
seconds="${1:-90}"
alarm=/sys/class/rtc/rtc0/wakealarm
kernel="$HOME/.cache/lychee-sleep-kernel.log"
shell="$HOME/lychee/shell"; [ -d "$shell" ] || shell=/usr/share/lychee/shell
WAYLAND_DISPLAY="$(cd "$XDG_RUNTIME_DIR" && ls -d wayland-? | tail -1)"; export WAYLAND_DISPLAY
status="$(qs -p "$shell" ipc call power status)"
case "$status" in *can=true*lid=open*) ;; *) echo "Not now: $status" >&2; exit 1 ;; esac
sudo -v || exit 1
sudo sh -c "echo 0 > $alarm; echo +$seconds > $alarm"
# Without the alarm nobody can wake it from a distance
[ -n "$(cat $alarm)" ] || { echo "The alarm was not set, so it stays awake." >&2; exit 1; }
: > "$kernel"; chmod 600 "$kernel"
# sleep stands still while the computer sleeps, so this reads the log after waking
sudo -b sh -c "sleep 45; journalctl -b --no-pager -o short --since '-15min' -t kernel -t systemd-sleep -t systemd-logind -t NetworkManager -t wpa_supplicant >> '$kernel'; echo 0 > $alarm" > /dev/null 2>&1 < /dev/null
echo "Alarm at $(date -d "@$(cat $alarm)" +%H:%M:%S). Going to sleep now."
qs -p "$shell" ipc call power sleep
