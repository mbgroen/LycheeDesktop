#!/usr/bin/env bash
# Tests the login screen with one, three and many people, light and dark, and the first
# start (Setup): pretend keys and clicks, small screens, large letters, who logged in
# last, who is still logged in, and what a screen reader gets. On the test
# Pi, off-screen: its own copy of the code, headless labwc, D-Bus session, HOME
# and runtime folder; nobody logs in. Pictures go to shots/; look at them.
#
#   tools/login-test.sh
#   tools/login-test.sh setup     only Setup
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"

there="$(pi 'mktemp -d /tmp/lychee-login.XXXXXX')"
pi "mkdir -p $there/code $there/out"
for dir in shell session branding themes apps tools/login; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$(basename $dir)/"
done

pi "cat > $there/inner.sh" <<'INNER'
code=$there/code; out=$there/out; status=0
export LYCHEE_DIR=$code LYCHEE_TEST=1
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
wlr-randr --output HEADLESS-1 --custom-mode 1600x900
echo "LANG=en_GB.UTF-8" > $there/locale; sed -i "s|/etc/default/locale|$there/locale|" $code/apps/greeter/greeter.py
sed -i "s|/var/lib/lychee/greeter\"|$there/theme\"|" $code/apps/common/themes.py
many="Anna,Bob Jansen,Carla,Daan,Alexandra Wilhelmina van den Broek-Verhoeven,Eva,Fatima,Gijs,Hanna,Iris,Joris,Kim"
# A labwc of its own for every one, so they do not take the keyboard from each other
own() {   # own NAME COMMAND…
    export XDG_RUNTIME_DIR=$(mktemp -d) HOME=$HOME/$1; name=$1; shift; mkdir -p $HOME
    WAYLAND_DISPLAY= WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $code/session/labwc >/dev/null 2>&1 & local mine=$!
    for i in $(seq 50); do WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$WAYLAND_DISPLAY" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY; wlr-randr --output HEADLESS-1 --custom-mode 1600x900
    timeout 110 python3 -X faulthandler -uB "$@" 2>$out/$name.log || echo "FAIL stopped with code $?"
    kill $mine; rm -rf "$XDG_RUNTIME_DIR"
}
if [ "$ONLY" = setup ]; then
    mkdir -p $out/setup
    (own setup $code/login/setup.py $code $out/setup) > $out/setup.txt 2>&1
    cat $out/setup.txt; ! grep -q ^FAIL $out/setup.txt || status=1
    grep -hiE "traceback|^\w*error|\.qml:[0-9]+" $out/setup.log | grep -v "of null\$" | sort | uniq -c | head
    echo $status > $out/status; kill $labwc; wait $labwc 2>/dev/null
    exit 0
fi
# All at the same time; each reads the theme of its own copy of the code
for case in "one:Anna" "three:Anna,Bob Jansen,Carla" "many:$many"; do
    name=${case%%:*}
    for mode in light dark; do
        mkdir -p $out/$name-$mode $there/$name-$mode; cp -r $code/apps $there/$name-$mode/
        for d in shell themes branding session; do ln -s $code/$d $there/$name-$mode/$d; done
        echo "Lychee $mode" > $there/$name-$mode/theme
        sed -i "s|$there/theme\"|$there/$name-$mode/theme\"|" $there/$name-$mode/apps/common/themes.py
        (export LYCHEE_GREETER_PEOPLE="${case#*:}"; own $name-$mode $code/login/drive.py $there/$name-$mode $out/$name-$mode) > $out/$name-$mode.txt 2>&1 &
        jobs_="${jobs_:-} $!"
    done
done
mkdir -p $out/setup
(own setup $code/login/setup.py $code $out/setup) > $out/setup.txt 2>&1 &
wait $jobs_ $!
for name in one-light one-dark three-light three-dark many-light many-dark setup; do echo "-- $name"; cat $out/$name.txt; ! grep -q ^FAIL $out/$name.txt || status=1; done
echo "-- after Switch person: Anna is still logged in"
mkdir -p $out/here
timeout 60 python3 -X faulthandler -uB $code/login/here.py $code $out/here 2>$out/here.log || status=1
echo "-- again: who logged in last is chosen"
mkdir -p $out/again $HOME/.cache/lychee-greeter; echo Carla > $HOME/.cache/lychee-greeter/last-user
LYCHEE_GREETER_PEOPLE="Anna,Bob Jansen,Carla" timeout 90 python3 -X faulthandler -uB $code/login/drive.py $code $out/again 2>$out/again.log || status=1

echo "-- what a screen reader gets"
busctl --user set-property org.a11y.Bus /org/a11y/bus org.a11y.Status IsEnabled b true
LYCHEE_GREETER_PEOPLE="Anna,Bob Jansen,Carla" python3 -B $code/apps/greeter/greeter.py --demo >$out/reader.log 2>&1 &
pid=$!; sleep 6
timeout 20 python3 $code/login/tree.py 2>&1 || status=1
kill $pid; wait $pid 2>/dev/null
grep -hiE "traceback|^\w*error|\.qml:[0-9]+" $out/*.log | grep -v "of null\$" | sort | uniq -c | head     # "of null": the window closing
echo $status > $out/status
kill $labwc; wait $labwc 2>/dev/null
INNER

pi "bash -s" <<REMOTE
export there=$there ONLY=${1:-}
export HOME=\$(mktemp -d) XDG_RUNTIME_DIR=\$(mktemp -d) LANG=en_GB.UTF-8 LANGUAGE=en
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_CACHE_HOME XDG_CONFIG_HOME XDG_DATA_HOME
chmod 700 "\$XDG_RUNTIME_DIR"
timeout 600 dbus-run-session -- bash $there/inner.sh < /dev/null 2>/dev/null
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
REMOTE

rm -rf "$REPO_DIR/shots/login"
rsync -az -e "ssh ${SSH_OPTS[*]}" --include='*/' --include='*.png' --include='*.log' --exclude='*' "$PI:$there/out/" "$REPO_DIR/shots/login/"
status="$(pi "cat $there/out/status" || echo 1)"
pi "rm -rf $there"
echo "Pictures: shots/login/"
exit "$status"
