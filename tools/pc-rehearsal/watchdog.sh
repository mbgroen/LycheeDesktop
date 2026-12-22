#!/bin/sh
# Runs inside the Debian installer during the rehearsal (BusyBox sh).
# Its only job: the computer always goes back to the system it came from.
#   - no network or no remote login for NET_SECONDS: restart
#   - after TOTAL_SECONDS in any case: restart
#   - the installer hangs: the hardware watchdog restarts, where there is one
# It also keeps every disk read-only.
(
    trap '' HUP INT TERM
    NET_SECONDS=600
    TOTAL_SECONDS=1800
    [ -f /etc/lychee-rehearsal.conf ] && . /etc/lychee-rehearsal.conf

    # Twice: the modules need each other and are not sorted.
    for pass in 1 2; do
        for m in /usr/lib/lychee-watchdog/*.ko; do insmod "$m"; done
    done
    sleep 2
    hw=
    if [ -c /dev/watchdog ]; then
        exec 3>/dev/watchdog
        hw=yes
    fi
    logger -t lychee "rehearsal: restart after ${TOTAL_SECONDS}s, ${NET_SECONDS}s without network; hardware watchdog: ${hw:-no}"

    # The clock of the kernel, so slow commands do not stretch the times.
    now() { cut -d. -f1 /proc/uptime; }
    start=$(now)
    seen=$start
    while :; do
        [ -n "$hw" ] && echo . >&3
        for d in /dev/sd* /dev/nvme*n* /dev/mmcblk*; do
            [ -b "$d" ] && blockdev --setro "$d"
        done
        gw=$(ip route | sed -n 's/^default via \([^ ]*\).*/\1/p' | head -n1)
        if pidof sshd >/dev/null && [ -n "$gw" ] && ping -c1 -W3 "$gw" >/dev/null; then
            seen=$(now)
        fi
        [ $(($(now) - seen)) -ge "$NET_SECONDS" ] && why="no network" && break
        [ $(($(now) - start)) -ge "$TOTAL_SECONDS" ] && why="time is up" && break
        sleep 5
    done
    logger -t lychee "rehearsal: restarting, $why"
    # From here on the watchdog is not fed: if the restart hangs, it takes over.
    sleep 2
    reboot -f
    sleep 30
    echo b >/proc/sysrq-trigger
) >/dev/null 2>&1 &
