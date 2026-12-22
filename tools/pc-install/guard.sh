#!/bin/sh
# Runs inside the Debian installer from its start (BusyBox sh). A computer that
# nobody can reach is no use, so it restarts:
#   - without a network or remote login for NET_SECONDS (three times as long
#     while Debian is being installed: a hiccup must not stop that)
#   - after WAIT_SECONDS without a go-ahead, when the old system is still there
#   - when the installer hangs: the hardware watchdog does it, where there is one
# Until the go-ahead a restart gives the old system. After it, a restart gives
# this installer again, from the EFI partition ("lychee.rescue").
(
    trap '' HUP INT TERM
    . /etc/lychee-install.conf

    # Twice: the modules need each other and are not sorted.
    for pass in 1 2; do
        for m in /usr/lib/lychee/watchdog/*.ko; do
            case $m in
                */iTCO_wdt.ko) insmod "$m" heartbeat=120 ;;
                *) insmod "$m" ;;
            esac
        done
    done
    sleep 2
    hw=
    if [ -c /dev/watchdog ]; then
        exec 3>/dev/watchdog
        hw=yes
    fi
    rescue=
    grep -q lychee.rescue /proc/cmdline && rescue=yes
    logger -t lychee "guard: started; rescue: ${rescue:-no}; hardware watchdog: ${hw:-no}"

    # The clock of the kernel, so slow commands do not stretch the times.
    now() { cut -d. -f1 /proc/uptime; }
    start=$(now)
    seen=$start
    while :; do
        [ -n "$hw" ] && echo . >&3
        gw=$(ip route | sed -n 's/^default via \([^ ]*\).*/\1/p' | head -n1)
        if pidof sshd >/dev/null && [ -n "$gw" ] && ping -c1 -W3 "$gw" >/dev/null; then
            seen=$(now)
        fi
        limit=$NET_SECONDS
        if [ -e /run/lychee-go ]; then
            limit=$((NET_SECONDS * 3))
        elif [ -z "$rescue" ] && [ $(($(now) - start)) -ge "$WAIT_SECONDS" ]; then
            why="no go-ahead" && break
        fi
        [ $(($(now) - seen)) -ge "$limit" ] && why="no network" && break
        sleep 5
    done
    logger -t lychee "guard: restarting, $why"
    # From here on the watchdog is not fed: if the restart hangs, it takes over.
    sync
    sleep 2
    reboot -f
    sleep 30
    echo b >/proc/sysrq-trigger
) >/dev/null 2>&1 &
