#!/bin/sh
# Runs on the PC, with sudo; put there by tools/pc-settings-test.sh.
set -u
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
H=/usr/libexec/lychee
export PYTHONDONTWRITEBYTECODE=1    # or the folder of this test cannot be removed afterwards
failed=0
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; failed=1; : > "$here/failed"; }     # the file: also from a part that runs beside the others
is() { what="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$what"; else no "$what"; fi; }
get() { "$H/lychee-config" "get_$1"; }
sys() { "$H/lychee-system" "$@" || no "lychee-system $*"; }
[ -x "$H/lychee-config" ] || { echo "Install the packages first." >&2; exit 1; }

# What the trials of PC1 left behind, a VNC service and a login of their own, moves aside
old=/var/backups/lychee-trial
if [ -f /etc/systemd/system/wayvnc.service ] && [ ! -L /etc/systemd/system/wayvnc.service ]; then
    systemctl disable --now wayvnc.service 2>/dev/null
    mkdir -p $old && mv /etc/systemd/system/wayvnc.service $old/
    systemctl daemon-reload
    echo "      (the VNC service of the trial is now in $old)"
fi
trial=/etc/lightdm/lightdm.conf.d/50-lychee-trial.conf
[ ! -f $trial ] || { mkdir -p $old && mv $trial $old/; }

name="$(get hostname)"; layout="$(sed -n 's/^XKBLAYOUT="\(.*\)"/\1/p' /etc/default/keyboard)"
lang="$(sed -n 's/^LANG="\{0,1\}\([^"]*\).*/\1/p' /etc/default/locale)"; country="$(get wifi_country)"
splash="$(get boot_splash)"

sys hostname lychee-test
is "name" [ "$(hostname)" = lychee-test ]
is "the computer finds its own new name" getent hosts lychee-test
sys hostname "$name"
is "name back" [ "$(hostname)" = "$name" ]

# These do not touch each other, so they run at the same time as the rest
part_language() {
    sys language nl_NL.UTF-8
    is "language" grep -q '^LANG="\{0,1\}nl_NL.UTF-8' /etc/default/locale
    is "the language is made" sh -c 'locale -a | grep -qi nl_NL.utf8'
    sys language "$lang"
}
part_keyboard() {
    sys keyboard de
    is "keyboard" grep -qx 'XKBLAYOUT="de"' /etc/default/keyboard
    is "keyboard of the text console" sh -c 'zcat -f /etc/console-setup/cached_UTF-8_del.kmap.gz | grep -qi "adiaeresis\|U+00e4\|+\?0x0*e4"'
    sys keyboard "$layout"
    is "keyboard back" grep -qx "XKBLAYOUT=\"$layout\"" /etc/default/keyboard

    sys wifi-country DE
    is "Wi-Fi country" [ "$(get wifi_country)" = DE ]
    [ -z "$country" ] || sys wifi-country "$country"
}
part_splash() {
    sys splash on
    is "picture while starting" grep -q '^[[:space:]]*linux.* splash' /boot/grub/grub.cfg
    sys splash off
    is "no picture while starting" sh -c '! grep -q "^[[:space:]]*linux.* splash" /boot/grub/grub.cfg'
    [ "$splash" = 1 ] || sys splash on
}
part_ssh() {
    "$H/lychee-access" ssh off
    is "SSH off (this connection stays)" [ "$(systemctl is-active ssh)" != active ]
    "$H/lychee-access" ssh on
    is "SSH on" [ "$(systemctl is-active ssh)$(systemctl is-enabled ssh)" = activeenabled ]
}
pids=""
for part in language keyboard splash ssh; do
    "part_$part" > "$here/$part.log" 2>&1 & pids="$pids $!"
done

sys start console
is "starts to the console" [ "$(systemctl get-default)" = multi-user.target ]
sys start desktop
is "starts to the desktop" [ "$(systemctl get-default)" = graphical.target ]

# ---- VNC: from the desktop to the login screen and back, as a VNC app does it: with a password
# (of a person made for this test) and with a second connection that is still logging in
"$H/lychee-access" vnc on || no "VNC cannot be turned on"
person=lychee-vnc-test
VNC_PASSWORD="$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"; export VNC_PASSWORD
useradd --no-create-home --shell /bin/bash "$person" && echo "$person:$VNC_PASSWORD" | chpasswd || no "the test person"
trap 'userdel "$person" 2>/dev/null' EXIT
viewer() { python3 "$here/viewer.py" "$1" "$person"; }
since="$(date '+%Y-%m-%d %H:%M:%S')"
shows() {   # waits until the service says that it shows this
    for _ in $(seq 40); do
        # (only of the service as it runs now: after a restart the old one said the same a moment ago)
        journalctl -q "_SYSTEMD_INVOCATION_ID=$(systemctl show -p InvocationID --value lychee-vnc)" -o cat | grep Shows | tail -n 1 | grep -q "$1" && return 0
        sleep 1
    done
    return 1
}
systemctl restart lychee-vnc
is "Lychee sees that VNC is on" [ "$(systemctl is-active wayvnc)" = active ]
is "VNC shows the desktop" shows "desktop of"
is "wayvnc runs as the user vnc" sh -c 'ps -o user= -C wayvnc | grep -qx vnc'
is "the desktop is not for another person" viewer refused
sys login password
systemctl restart lightdm
is "after logging out: the login screen" shows "login screen"
sleep 5
is "with a password: a picture of the login screen" viewer picture
is "not with a wrong password" env VNC_PASSWORD=wrong python3 "$here/viewer.py" refused "$person"
# From one login screen to the next, next to an app that looks around and hangs up: who may see both stays
python3 "$here/viewer.py" through "$person" 25 > "$here/through" 2>&1 & through=$!
sleep 3
for _ in 1 2 3; do python3 -c 'import socket; s = socket.create_connection(("127.0.0.1", 5900)); s.recv(12)'; done
systemctl restart lightdm
wait "$through"; is "who may see the next screen stays connected" grep -q stayed "$here/through"
viewer stay > "$here/stay" 2>&1 & viewer=$!
sleep 3
is "a second viewer next to it" viewer picture
sys login automatic
systemctl restart lightdm
is "after logging in: the desktop" shows "desktop of"
wait "$viewer"; is "who may not see it is sent away" grep -q "sent away" "$here/stay"
is "wayvnc went on all the time" [ "$(systemctl show -p NRestarts --value lychee-vnc)" = 0 ]
"$H/lychee-access" vnc off
is "VNC off" sh -c '[ "$(systemctl is-active wayvnc)" != active ] && ! ss -Hltn sport = :5900 | grep -q .'
"$H/lychee-access" vnc on
is "VNC on again" sh -c 'sleep 2 && [ "$(systemctl is-active wayvnc)" = active ]'
# shellcheck disable=SC2086
wait $pids
for part in language keyboard splash ssh; do cat "$here/$part.log"; done
[ ! -f "$here/failed" ] && echo "All good. VNC and automatic login are on." || { journalctl -q -u lychee-vnc --since "$since" -o cat | tail -n 15; exit 1; }
