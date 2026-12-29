# One part of tools/accessibility-test.sh, in an off-screen session of its own
part=$1; cd /tmp/lychee-a11y; code=$PWD/code; out=$PWD/out
export PATH=$PATH:$PWD/root/usr/bin LYCHEE_DIR=$code LYCHEE_TEST=1 USER=pi LANG=en_GB.UTF-8 LANGUAGE=en
export GI_TYPELIB_PATH=$(echo $PWD/root/usr/lib/*/girepository-1.0)
c=$HOME/.config/lychee; mkdir -p $c
choose() { echo "$1" > $c/accessibility.json; }
ipc() { timeout 5 qs -p $code/shell ipc call "$@"; }
settings() { python3 -B $code/apps/settings/settings.py --accessibility > $out/settings-$part.log 2>&1 & app=$!; sleep 6; }

mkdir $HOME/bin; printf '#!/bin/sh\necho "$@" >> $HOME/spoken\n' > $HOME/bin/spd-say; printf '#!/bin/sh\nexec sleep 60\n' > $HOME/bin/orca; chmod +x $HOME/bin/*; PATH=$HOME/bin:$PATH
case $part in      # the choices the shell starts with
    contrast) choose '{"highContrast": true, "keyboard": true}' ;;
    dark) choose '{"highContrast": true}'; echo dark > $c/mode ;;
    largest) echo 1.5 > $c/text-size ;;
    lock) choose '{"keyboard": true}' ;;
    touch) choose '{"keyboardTouch": true}'; export LYCHEE_COMPUTER=pi5-display ;;     # a pretend touch screen
esac
python3 -B $code/session/lychee-labwc
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C $c/labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
wlr-randr --output HEADLESS-1 --custom-mode 1600x900
sleep 8                                             # labwc's autostart starts the shell

case $part in
    page) settings; grim $out/a11y-page.png ;;
    contrast)
        settings; echo "contrast: $(ipc accessibility status)"; grim $out/a11y-contrast.png
        choose '{}'; sleep 3; echo "switched off: $(ipc accessibility status)"
        ipc accessibility toggle keyboard; sleep 3; echo "by shortcut: $(ipc accessibility status) $(tr -d ' \n' < $c/accessibility.json)" ;;
    dark) settings; ipc quickpanel open; sleep 3; grim $out/a11y-dark.png ;;
    largest) settings; ipc quickpanel open; sleep 3; grim $out/a11y-largest.png ;;
    reader)     # what a screen reader gets
        busctl --user set-property org.a11y.Bus /org/a11y/bus org.a11y.Status IsEnabled b true
        settings; ipc quickpanel open; sleep 2; timeout 20 python3 -B test/tree.py ;;
    touch)      # the on-screen keyboard comes by itself with a touch screen
        echo "touch screen: $(ipc accessibility status)"; settings; grim $out/a11y-touch.png
        echo "the shortcut hides it: $(ipc accessibility toggle keyboard) $(tr -d ' \n' < $c/accessibility.json)"
        choose '{}'; sleep 3; echo "switched off: $(ipc accessibility status)" ;;
    drives)     # the same for the app Drives, with pretend disks
        busctl --user set-property org.a11y.Bus /org/a11y/bus org.a11y.Status IsEnabled b true
        python3 -B test/pretend.py $code > $out/drives.log 2>&1 & sleep 6; timeout 20 python3 -B test/tree.py; kill $! ;;
    speech)     # what the shell says itself, written down by a pretend spd-say
        ipc accessibility toggle screenReader; sleep 1
        ipc compass open; sleep 2; notify-send -a Mail "New message" "From Anna"; sleep 1; ipc compass close
        echo "with orca: $(ipc accessibility status)"
        ipc lock lock; sleep 5; echo "spoken:"; sed 's/^/    /' $HOME/spoken
        ipc accessibility toggle screenReader; rm $HOME/bin/orca
        ipc accessibility toggle screenReader; sleep 6; echo "without orca: $(ipc accessibility status)" ;;
    motion)     # Less motion: the shell, an open app and GNOME's setting follow at once
        cat > $HOME/app.py <<'APP'
import sys; sys.path.insert(0, sys.argv[1] + "/apps/common")
from PySide6.QtCore import QTimer
from PySide6.QtGui import QGuiApplication
import lychee_app
app = QGuiApplication([]); theme = lychee_app.Theme(); times = [theme.fast]
theme.changed.connect(lambda: times.append(theme.fast))
QTimer.singleShot(9000, app.quit); app.exec(); print("an open app:", " -> ".join(map(str, dict.fromkeys(times))), "ms,", "then", times[-1])
APP
        now() { echo "$(ipc accessibility status | grep -o 'lessMotion.*'), GNOME animations $(gsettings get org.gnome.desktop.interface enable-animations)"; }
        python3 -B $HOME/app.py $code 2>$out/motion.log & app=$!; sleep 2; echo "at first: $(now)"
        choose '{"lessMotion": true}'; sleep 2; echo "less motion: $(now)"
        ipc accessibility toggle lessMotion >/dev/null; sleep 2; echo "back: $(now)"; wait $app ;;
    lock) ipc lock lock; sleep 6; grim $out/a11y-lock.png ;;
    login) python3 -B $code/apps/greeter/greeter.py --demo --keys > $out/login.log 2>&1 & sleep 6; grim $out/a11y-login.png ;;
esac
cp $HOME/.cache/lychee/shell.log $out/shell-$part.log
kill $labwc; sleep 1
