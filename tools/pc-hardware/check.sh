# The part of tools/pc-hardware-test.sh that runs on the PC. Do not run it by itself.
# It prints no names or addresses of networks and devices, only kinds and numbers.
export LC_ALL=C
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
failed=0
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; failed=1; }
note() { echo "      $*"; }

# ---- firmware packages ----
missing=""
for p in $(dpkg-query -W -f '${Recommends}' lychee-pc 2>/dev/null | tr -d ' ' | tr ',' ' '); do
    dpkg-query -W -f '${db:Status-Status}' "$p" 2>/dev/null | grep -qx installed || missing="$missing $p"
done
dpkg-query -W -f '${Recommends}' lychee-pc 2>/dev/null | grep -q firmware || missing=" (lychee-pc is older than 1.11.0)"
[ -z "$missing" ] && ok "all recommended firmware is installed" || no "firmware not installed:$missing"

# ---- every graphics, network and sound chip has a driver ----
for d in /sys/bus/pci/devices/*; do
    case "$(cat "$d/class")" in
        0x03*) kind=graphics ;; 0x02*) kind=network ;; 0x0401*|0x0403*) kind=sound ;; *) continue ;;
    esac
    id="$(cut -c3- "$d/vendor"):$(cut -c3- "$d/device")"
    if [ -e "$d/driver" ]; then ok "$kind $id: $(basename "$(readlink "$d/driver")")"
    else no "$kind $id has no driver"; fi
done

# ---- graphics ----
if command -v eglinfo >/dev/null; then
    renderer="$(eglinfo -B -p gbm 2>/dev/null | sed -n 's/^OpenGL ES profile renderer: //p' | head -n 1)"
    case "$renderer" in ""|*llvmpipe*|*softpipe*) no "no 3D from the graphics chip (${renderer:-nothing})" ;; *) ok "3D: $renderer" ;; esac
else note "3D not checked: sudo apt install mesa-utils"; fi
desktop="$(pgrep -u "$(id -u)" -x labwc | head -n 1)"
if [ -z "$desktop" ]; then note "nobody is logged in to the desktop"
elif tr '\0' '\n' < "/proc/$desktop/environ" | grep -qx WLR_RENDERER=pixman; then no "the desktop runs without the graphics chip"
else ok "the desktop uses the graphics chip"; fi

# ---- the desktop starts too when the chip does not work ----
T="$(mktemp -d)"
mkdir "$T/conf"
# start <name> <seconds> [VARIABLE=value]: labwc off-screen, through lychee-graphics
start() {
    name="$1" seconds="$2"; shift 2
    mkdir -m 700 "$T/$name"
    rm -f "$T/renderer"
    echo "echo \"\${WLR_RENDERER:-chip}\" > '$T/renderer'" > "$T/conf/autostart"
    env -u DISPLAY -u WAYLAND_DISPLAY -u WLR_RENDERER XDG_RUNTIME_DIR="$T/$name" WLR_BACKENDS=headless "$@" \
        dbus-run-session timeout "$seconds" /tmp/lychee-graphics-test -C "$T/conf" > "$T/log" 2>&1
    code=$?
    sleep 1    # what labwc still had to clean up
}
ended() {   # no labwc left behind, and its folder cleaned up
    ! pgrep -u "$(id -u)" -f "labwc.*$T/conf" >/dev/null && [ -z "$(ls -d "$T/$1"/lychee-graphics.* 2>/dev/null)" ]
}
start normal 4
[ "$(cat "$T/renderer" 2>/dev/null)" = chip ] && ok "starts with the graphics chip" || no "does not start with the chip: $(tail -n 2 "$T/log")"
ended normal && ok "ends when it is told to" || no "labwc or its folder stays behind"
start broken 6 LIBGL_ALWAYS_SOFTWARE=1
[ "$(cat "$T/renderer" 2>/dev/null)" = pixman ] && ok "a chip that does not work: starts without it" || no "a chip that does not work: $(tail -n 2 "$T/log")"
ended broken && ok "ends when it is told to" || no "labwc or its folder stays behind"
grep -q "trying again without" "$T/log" && ok "and says so" || no "says nothing in the log"
start chosen 4 WLR_RENDERER=pixman
[ "$(cat "$T/renderer" 2>/dev/null)" = pixman ] && ! grep -q "trying again" "$T/log" && ok "your own WLR_RENDERER stays" || no "your own WLR_RENDERER"
# A normal end (logging out) is no reason to start again
mkdir -m 700 "$T/out"
printf 'echo x >> "%s/starts"\nsleep 1\nlabwc --exit\n' "$T" > "$T/conf/autostart"
env -u DISPLAY -u WAYLAND_DISPLAY XDG_RUNTIME_DIR="$T/out" WLR_BACKENDS=headless \
    dbus-run-session timeout 8 /tmp/lychee-graphics-test -C "$T/conf" > "$T/log" 2>&1
code=$?
[ "$code" = 0 ] && [ "$(wc -l < "$T/starts")" -eq 1 ] && ok "logging out does not start it again" || no "logging out: exit code $code, $(wc -l < "$T/starts") starts"
rm -rf "$T" /tmp/lychee-graphics-test

# ---- Wi-Fi ----
wifi="$(nmcli -t -f DEVICE,TYPE,STATE device 2>/dev/null | grep ':wifi:' | head -n 1)"
if [ -z "$wifi" ]; then note "no Wi-Fi in this computer, or NetworkManager does not see it"
else
    seen="$(nmcli -t -f BSSID device wifi list 2>/dev/null | wc -l)"
    [ "$seen" -gt 0 ] && ok "Wi-Fi: ${wifi##*:}, $seen access points in sight" || no "Wi-Fi: ${wifi##*:}, sees nothing"
fi

# ---- Bluetooth ----
if [ -z "$(ls /sys/class/bluetooth 2>/dev/null)" ]; then note "no Bluetooth in this computer"
elif bluetoothctl show | grep -q "Powered: yes"; then
    found="$(timeout 15 bluetoothctl --timeout 10 scan on 2>/dev/null | grep -c "NEW.*Device")"
    [ "$found" -gt 0 ] && ok "Bluetooth: on, $found new devices in sight" || note "Bluetooth: on, but no new devices in sight (put one in pairing mode)"
else note "Bluetooth is there, but off: turn it on and run this again"; fi

# ---- sound ----
sink="$(pactl get-default-sink 2>/dev/null)"
case "$sink" in
    ""|auto_null) no "no sound output" ;;
    *)  head -c 700000 /dev/zero > /tmp/lychee-silence.raw
        paplay --raw --format=s16le --rate=48000 --channels=2 /tmp/lychee-silence.raw &
        sleep 1.5
        grep -qs RUNNING /proc/asound/card*/pcm*p/sub*/status && ok "sound: the output plays (silence)" || no "sound: the output does not start"
        wait; rm -f /tmp/lychee-silence.raw ;;
esac
pactl list short sources 2>/dev/null | grep -qv '\.monitor' && ok "sound: a microphone or line in" || note "no microphone"
exit "$failed"
