# The part of tools/screens-test.sh that runs on the computer. Do not run it by itself.
# $part says which of the parts at the end; each has folders of its own, so they run together.
out=$there/out; c=$HOME/.config/lychee; bad=0
mkdir -p $c $there/labwc $there/pam $HOME/.config/kanshi; touch $HOME/.config/kanshi/config
printf 'auth required pam_permit.so\naccount required pam_permit.so\n' > $there/pam/lychee-lock
export LYCHEE_DIR=$code LYCHEE_TEST=1 LYCHEE_SCREENS=1 LYCHEE_COMPUTER=laptop LYCHEE_LOCK_PAM_DIR=$there/pam LYCHEE_LOCK_SECONDS=1
export XDG_SESSION_ID=1 QT_QPA_PLATFORM=wayland
# Keys that plug the pretend screens in and out
bind() { echo "<keybind key=\"$1\" allowWhenLocked=\"yes\"><action name=\"VirtualOutput$2\" output_name=\"$3\"/></keybind>"; }
{ echo "<labwc_config><placement><policy>center</policy></placement><keyboard>"
  bind F1 Add eDP-1; bind F2 Add DP-1; bind F3 Add HDMI-A-1; bind F5 Remove eDP-1; bind F6 Remove DP-1; bind F7 Remove HDMI-A-1
  echo '<keybind key="F8"><action name="MoveToOutput" output="DP-1"/></keybind>'
  echo '<keybind key="F9"><action name="ToggleMaximize"/></keybind>'
  echo "</keyboard></labwc_config>"; } > $there/labwc/rc.xml

ok() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: $2, not $3"; bad=1; fi; }
ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
key() { wtype -k Shift_L; wtype -k $1; }
plug() { case $1 in eDP-1) key F1 ;; DP-1) key F2 ;; HDMI-A-1) key F3 ;; esac; sleep ${2:-2.5}; }
unplug() { case $1 in eDP-1) key F5 ;; DP-1) key F6 ;; HDMI-A-1) key F7 ;; esac; sleep ${2:-2.5}; }
lid() { echo $1 > $out/lid.new; mv $out/lid.new $out/lid; }
now() {      # the screens that are on: name x,y scale
    wlr-randr --json | python3 -c 'import json, sys
print(" | ".join("%s %d,%d %g" % (o["name"], o["position"]["x"], o["position"]["y"], round(o["scale"], 2))
                 for o in sorted(json.load(sys.stdin), key=lambda o: o["name"]) if o["enabled"]) or "nothing")'
}
main() { ipc screens status | sed 's/.*main //'; }
desk() {     # labwc without a screen, then the laptop's own
    WLR_HEADLESS_OUTPUTS=0 WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $there/labwc >$out/labwc.log 2>&1 & labwc=$!
    for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d; sleep 1
    plug eDP-1 1
}
# labwc (wlroots) stops when a screen without modes of its own, as the pretend ones are, is turned
# off and on while kanshi listens; a real monitor has modes. So kanshi stays away in those parts
nokanshi() { mkdir -p $there/bin; printf '#!/bin/sh\n' > $there/bin/kanshi; chmod +x $there/bin/kanshi; export PATH=$there/bin:$PATH; }
start() {
    python3 $tools/logind.py $out 2>> $out/logind.log & logind=$!
    echo '{"blank":0}' > $c/lock.json
    kanshi >$out/kanshi.log 2>&1 &
    qs -p $code/shell >> $out/shell.log 2>&1 & shell=$!; sleep 7
}
finish() {
    kill -0 $labwc 2>/dev/null || { echo "FAIL  labwc stopped"; bad=1; wait $labwc; echo "with $?"; tail -n 6 $out/labwc.log; }
    grep -E "TypeError|ReferenceError|Screens\.qml.*(rror|arning)" $out/shell.log 2>/dev/null | grep -v "No such file" | sort | uniq -c | head -5
    [ -z "${shell:-}" ] || kill $shell; sleep 0.5; kill $labwc ${logind:-} 2>/dev/null
    for p in $(pgrep -u $(id -u) "kanshi|swayidle|qs|python3|gdbus"); do
        grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
    done
    exit $bad
}
seen() {     # seen <screen>: how much of the pretend window is on that screen
    grim -o $1 $out/seen.png 2>/dev/null; QT_QPA_PLATFORM=offscreen python3 $tools/window.py count $out/seen.png
}

case $part in
plug)        # a screen comes and goes
    desk; start
    ok "alone" "$(now)" "eDP-1 0,0 1"
    plug DP-1; ok "plugged in: to the right" "$(now)" "DP-1 1920,0 1 | eDP-1 0,0 1"
    ok "the bars stay on the laptop" "$(main)" eDP-1
    grim $out/two.png
    unplug DP-1; ok "unplugged" "$(now)" "eDP-1 0,0 1"
    plug HDMI-A-1; ok "another one" "$(now)" "HDMI-A-1 1920,0 1 | eDP-1 0,0 1"; unplug HDMI-A-1
    # Arranged by hand, as Settings does it
    plug DP-1; python3 -B $tools/settings.py $code arrange 2>>$out/settings.log
    ok "arranged by hand" "$(now)" "DP-1 0,0 1.25 | eDP-1 1536,100 1"; ok "the main screen is chosen" "$(main)" DP-1
    unplug DP-1; ok "unplugged: the laptop at the start" "$(now)" "eDP-1 0,0 1"; ok "with the bars" "$(main)" eDP-1
    plug DP-1 0.4; ok "back at once (kanshi)" "$(now)" "DP-1 0,0 1.25 | eDP-1 1536,100 1"
    sleep 2; ok "and it stays" "$(now)" "DP-1 0,0 1.25 | eDP-1 1536,100 1"; ok "with the bars" "$(main)" DP-1
    plug HDMI-A-1; ok "a third" "$(now)" "DP-1 1920,0 1.25 | HDMI-A-1 3456,0 1 | eDP-1 0,0 1"
    unplug HDMI-A-1; ok "and without it as before" "$(now)" "DP-1 0,0 1.25 | eDP-1 1536,100 1"
    unplug DP-1 0.1; plug DP-1 0.1; unplug DP-1 0.1; plug DP-1 3
    ok "a cable that does not sit well" "$(now)" "DP-1 0,0 1.25 | eDP-1 1536,100 1"
    finish ;;
windows)     # windows of a screen that is gone
    desk; start; plug DP-1
    python3 -B $tools/window.py show 2>$out/window.log & sleep 3; grim $out/window.png; key F8; sleep 1
    ok "the window is on the other screen" "$([ $(seen DP-1) -gt 1000 ] && echo yes) $(seen eDP-1)" "yes 0"
    n=$(seen DP-1); unplug DP-1
    ok "unplugged: the whole window is on the laptop" "$(seen eDP-1)" $n
    plug DP-1; ok "plugged in again: it is in sight" "$([ $(( $(seen DP-1) + $(seen eDP-1) )) -ge $n ] && echo yes)" yes
    key F8; sleep 0.5; key F9; sleep 1; unplug DP-1; grim $out/maximized.png
    ok "a maximized window too" "$([ $(seen eDP-1) -gt $n ] && echo yes)" yes
    finish ;;
key)         # the key for screens
    nokanshi; desk; start; plug DP-1
    wlr-randr --output eDP-1 --custom-mode 1366x768; python3 -Bc 'import sys; sys.path.insert(0, sys.argv[1]); import screens; screens.keep(screens.look())' $code/apps/common; sleep 1; ipc screens next; sleep 1.2; grim -o eDP-1 $out/key.png; sleep 1.5
    ok "the same picture: one place" "$(now)" "DP-1 0,0 1.4 | eDP-1 0,0 1"; grim -o DP-1 $out/mirror-other.png; grim -o eDP-1 $out/mirror-own.png
    ipc screens next; sleep 2.5; ok "only the other" "$(now)" "DP-1 0,0 1"; ok "with the bars" "$(main)" DP-1
    unplug DP-1; ok "unplugged: not without a screen" "$(now)" "eDP-1 0,0 1"
    plug DP-1; ok "back to only the other" "$(now)" "DP-1 0,0 1"
    ipc screens next; sleep 2.5; ok "only the laptop" "$(now)" "eDP-1 0,0 1"; ok "with the bars" "$(main)" eDP-1
    ipc screens next; sleep 2.5; ok "side by side" "$(now | sed 's/[0-9]*,/x,/g')" "DP-1 x,0 1 | eDP-1 x,0 1"
    unplug DP-1; ipc screens next; sleep 2; ok "one screen: nothing happens" "$(now)" "eDP-1 0,0 1"; grim $out/key-one.png
    finish ;;
lid)         # closing the lid with another screen
    nokanshi; desk; start; plug DP-1
    lid closed; sleep 4; ok "lid closed: only the other" "$(now)" "DP-1 1920,0 1"; ok "with the bars" "$(main)" DP-1
    ok "awake" "$(wc -l < $out/sleeps)" 0
    plug HDMI-A-1 6; ok "a second one while closed: the laptop stays off" "$(now)" "DP-1 1920,0 1 | HDMI-A-1 3840,0 1"
    unplug HDMI-A-1 5; ok "and gone again" "$(now)" "DP-1 1920,0 1"
    lid open; sleep 4; ok "open: as it was" "$(now)" "DP-1 1920,0 1 | eDP-1 0,0 1"; ok "with the bars" "$(main)" eDP-1
    lid closed; sleep 3; unplug DP-1; ok "closed and unplugged: the laptop is on" "$(now)" "eDP-1 0,0 1"
    lid open; sleep 1; ok "open" "$(now)" "eDP-1 0,0 1"
    finish ;;
locked)      # while the lock screen shows
    desk; start; grim $out/desktop.png; ipc lock lock; sleep 4; ok "locked" "$(ipc lock isLocked)" true
    plug DP-1 4; ok "plugged in" "$(now)" "DP-1 1920,0 1 | eDP-1 0,0 1"; grim -o DP-1 $out/locked-other.png; grim -o eDP-1 $out/locked-own.png
    ok "the new screen is locked too" "$(QT_QPA_PLATFORM=offscreen python3 $tools/window.py same $out/locked-other.png $out/locked-own.png)" same
    unplug DP-1; ok "still locked" "$(ipc lock isLocked)" true
    for i in 1 2 3; do wtype -k Shift_L; wtype -d 50 xx -k Return; sleep 2; [ "$(ipc lock isLocked)" = true ] || break; done
    ok "and it takes the password" "$(ipc lock isLocked)" false
    finish ;;
settings)    # trying, keeping and going back
    nokanshi; desk; start; plug DP-1
    python3 -B $tools/settings.py $code trial $out 2>>$out/settings.log
    plug DP-1 0.1; ok "after Settings stopped in the middle: as it was" "$(now)" "DP-1 1920,0 1 | eDP-1 0,0 1"
    grep -E "Error|\.qml:[0-9]+" $out/settings.log | grep -v portal | head -5
    finish ;;
login)       # the login screen
    desk; plug DP-1 1
    python3 -B $code/apps/common/screens.py login; ok "login: side by side" "$(now)" "DP-1 1920,0 1 | eDP-1 0,0 1"
    python3 $tools/logind.py $out 2>> $out/logind.log & logind=$!; sleep 1; lid closed; sleep 0.5
    python3 -B $code/apps/common/screens.py login; ok "with the lid closed: only the other" "$(now)" "DP-1 0,0 1"
    unplug DP-1 0.5; python3 -B $code/apps/common/screens.py login; ok "and unplugged" "$(now)" "eDP-1 0,0 1"
    ok "nothing is kept" "$(ls $c)" ""
    finish ;;
esac
