#!/usr/bin/env bash
# Takes the pictures of the documentation (docs/screenshots) on the test Pi:
# off-screen, in English, with its own copy of the code, D-Bus session, HOME and
# runtime folder, so the desktop you are using is not touched. Settings shows
# pretend devices (tools/docs-settings.py); the person on the login and lock
# screen is "pi". Look at every new picture for private things before you commit it.
#
#   tools/docs-shots.sh                        all of them
#   tools/docs-shots.sh desktop settings-users only these (two or three runs with different names can go at the same time)
#
# A name help-<app>-<picture> takes a picture for the help of an app: the window alone,
# in English and in Dutch, into apps/<app>/help/images. "help-pictures" takes all of them.
#
# To check a translation, the same screens in another language go to shots/<language>/
# (not for the documentation):  DOCS_LANGUAGE=de_DE tools/docs-shots.sh settings setup
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ALL="desktop desktop-icons files terminal compass compass-search calendar quick-panel quick-computer quick-power settings-input keys themes dark high-contrast lock-screen login setup setup-apps
     market market-updates market-file market-sources market-queue market-flathub pi-lab pi-lab-projects music backup backup-system drives drives-format drives-check drives-encrypt drives-image drives-partitions drives-ejected camera photos photos-editor pit-crew pit-crew-options pit-crew-setup pit-crew-extensions pit-crew-extension pit-crew-file pit-crew-terminal
     settings settings-appearance settings-screens settings-theme-editor settings-power settings-notifications settings-sound settings-bluetooth settings-accessibility
     settings-region settings-defaults settings-boot settings-performance settings-advanced settings-network settings-wifi settings-vpn settings-accounts settings-firewall settings-access settings-printers settings-users
     help help-pictures"
HELP="help-settings-overview help-settings-appearance help-settings-theme-editor help-settings-sound help-settings-access
      help-market-recommended help-market-updates help-music-stations help-pilab-pins help-pilab-projects"
[ $# -gt 0 ] || set -- $ALL
shots="$(echo $(for name in "$@"; do if [ "$name" = help-pictures ]; then echo $HELP; else echo "$name"; fi; done))"

there="$(pi 'mktemp -d /tmp/lychee-docs.XXXXXX')"
pi "mkdir -p $there/code $there/out"
for dir in shell session branding themes apps; do
    rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$dir/" "$PI:$there/code/$dir/"
done
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/docs-settings.py" "$TOOLS_DIR/docs-market.py" "$TOOLS_DIR/docs-backup.py" "$TOOLS_DIR/drives-pages/pretend.py" "$TOOLS_DIR/files/files-env.sh" "$PI:$there/"
rsync -az -e "ssh ${SSH_OPTS[*]}" "$TOOLS_DIR/camera" "$TOOLS_DIR/assistant" "$TOOLS_DIR/photos" "$PI:$there/"
# Names from your own network never go in a picture: in this copy the quick panel
# shows a made-up Wi-Fi network, name and volume, and Music finds no media servers.
# It stops when the code this changes has moved.
pi "grep -q 'subtitle: Wifi.summary' $there/code/shell/QuickPanel.qml &&
    sed -i 's/subtitle: Wifi.summary/subtitle: \"Home\"/' $there/code/shell/QuickPanel.qml &&
    grep -q 'property string firstName: \"\"' $there/code/shell/QuickPanel.qml &&
    sed -i 's/property string firstName: \"\"/property string firstName: \"Anna\"/' $there/code/shell/QuickPanel.qml &&
    sed -i -E 's/(property bool ready:).*/\1 true/; s/(property real volume:).*/\1 0.55/; s/(property bool muted:).*/\1 false/' $there/code/shell/Audio.qml &&
    grep -q '^def discover(wait=3.0):' $there/code/apps/music/dlna.py &&
    sed -i '/^def discover(wait=3.0):/a\    return []' $there/code/apps/music/dlna.py"

pi "cat > $there/inner.sh" <<'INNER'
code=$there/code; out=$there/out
export LYCHEE_DIR=$code LYCHEE_TEST=1 USER=pi
headless() {     # headless <labwc settings>: a screen of its own of 1600 x 900
    rm -f $XDG_RUNTIME_DIR/wayland-*
    WAYLAND_DISPLAY= WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C "$1" >/dev/null 2>&1 &
    labwc=$!
    for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
    wlr-randr --output HEADLESS-1 --custom-mode 1600x900
}
ipc() { timeout 5 qs -p $code/shell ipc call "$@" >/dev/null; }
wanted() { case " $shots " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
grab() { grim "$out/$1.png"; }
app() {          # app <picture> <seconds> <command…>
    name=$1; wait=$2; shift 2
    wanted $name || return 0
    "$@" > $out/$name.log 2>&1 &
    pid=$!; sleep $wait; grab $name; kill $pid; wait $pid 2>/dev/null
}

# A few things on the desktop, to show that icons work
desk=$HOME/Desktop; mkdir -p "$desk/Holiday photos"; echo "Buy milk" > "$desk/Shopping list.txt"
echo "Old" > "$desk/Old list.txt"; gio trash "$desk/Old list.txt"    # so the Wastebasket shows it is full

# The apps of this code in the menu, also when the Lychee that is installed there does not have them yet
menu=$HOME/.local/share/applications; mkdir -p "$menu"
for entry in $code/apps/*/lychee-*.desktop; do app=${entry%/*}; sed "/^Icon/s|@DIR@|$app|; s|@DIR@|/usr/share/lychee/apps/${app##*/}|" "$entry" > "$menu/${entry##*/}"; done
update-desktop-database "$menu"          # which files they open, as after a real installation

python3 -B $code/session/lychee-labwc    # the icons of the title bars
# The lock screen with the button Switch person: two people, and a seat, only for the lock screen. Before the
# shell starts: it does not always notice a change afterwards
printf 'pi:x:1000:1000:Anna:/:/bin/bash\nbob:x:1001:1001:Bob:/:/bin/bash\n' > $there/people
sed -i 's|"qs", "-p", Quickshell.shellDir|"LYCHEE_PASSWD='$there'/people", "XDG_SEAT_PATH=/pretend", "XDG_SESSION_ID=pretend", &|' $code/shell/LockScreen.qml
# The autostart of the Lychee session starts the shell
headless $code/session/labwc
sleep 8
for page in overview appearance screens theme-editor power notifications sound bluetooth accessibility region defaults boot performance advanced network wifi vpn accounts firewall access printers users; do
    name=settings-$page; [ $page = overview ] && name=settings
    app $name 6 python3 -B $there/docs-settings.py $code $page
done
app market 14 python3 -B $there/docs-market.py $code picks
app market-updates 14 python3 -B $there/docs-market.py $code
app market-file 14 python3 -B $there/docs-market.py $code file
app market-sources 14 python3 -B $there/docs-market.py $code sources
app market-queue 14 python3 -B $there/docs-market.py $code queue
app market-flathub 14 python3 -B $there/docs-market.py $code flathub
app pi-lab 6 python3 -B $code/apps/pilab/pilab.py
app pi-lab-projects 6 python3 -B $code/apps/pilab/pilab.py --projects
app music 14 python3 -B $code/apps/music/music.py
app backup 6 python3 -B $there/docs-backup.py $code home
app backup-system 6 python3 -B $there/docs-backup.py $code system
app drives 6 python3 -B $there/pretend.py $code
app drives-format 6 python3 -B $there/pretend.py $code /dev/sda format
app drives-check 6 python3 -B $there/pretend.py $code /dev/sdb check
app drives-encrypt 6 python3 -B $there/pretend.py $code /dev/sda encrypt
app drives-image 6 python3 -B $there/pretend.py $code /dev/sda image
app drives-partitions 6 python3 -B $there/pretend.py $code /dev/sdb resize
app drives-ejected 6 python3 -B $there/pretend.py $code /dev/sda ejected
wanted camera && . $there/camera/env.sh
app camera 7 python3 -B $there/camera/pretend.py $code photo
if wanted photos || wanted photos-editor; then
    (. $there/photos/env.sh; app photos 12 python3 -B $there/photos/pretend.py $code all; app photos-editor 12 python3 -B $there/photos/pretend.py $code editor)
fi
app pit-crew 7 python3 -B $there/assistant/pretend.py $code ask
app pit-crew-options 6 python3 -B $there/assistant/pretend.py $code options
app pit-crew-setup 6 python3 -B $there/assistant/pretend.py $code setup
app pit-crew-extensions 6 python3 -B $there/assistant/pretend.py $code extensions
app pit-crew-extension 6 python3 -B $there/assistant/pretend.py $code extension
app pit-crew-file 6 python3 -B $there/assistant/pretend.py $code file
GDK_BACKEND=wayland app pit-crew-terminal 8 lxterminal --no-remote -t "Pit Crew" --geometry=100x32 -e python3 -B $there/assistant/pretend_terminal.py $code ask
app help 9 python3 -B $there/docs-settings.py $code help

if wanted files; then            # not the real drives of this computer
    for folder in Documents/School Documents/Recipes Downloads Music Pictures/Holiday Pictures/Birthday Videos; do mkdir -p "$HOME/$folder"; done
    echo "Dear all" > "$HOME/Documents/Letter.txt"; echo "Milk" > "$HOME/Shopping list.txt"
    export GIO_USE_VOLUME_MONITOR=unix GDK_BACKEND=wayland
    dbus-update-activation-environment WAYLAND_DISPLAY GDK_BACKEND GIO_USE_VOLUME_MONITOR XDG_CURRENT_DESKTOP
    gsettings set org.nemo.preferences start-with-dual-pane true
    # A drive in the test computer would show with its real name: Files gets a system without /media
    see=(); for d in /*; do
        if [ -L "$d" ]; then see+=(--symlink "$(readlink "$d")" "$d"); elif [ "$d" != /media ]; then see+=(--dev-bind "$d" "$d"); fi
    done
    app files 6 env GVFS_REMOTE_VOLUME_MONITOR_IGNORE=1 bwrap "${see[@]}" nemo "$HOME/Documents"
    nemo -q 2>/dev/null; sleep 1    # Nemo stays running otherwise, in the next pictures too
    unset GIO_USE_VOLUME_MONITOR GDK_BACKEND
fi

if wanted terminal; then          # a made-up name and folder, never those of this computer
    cat > $there/terminal-show.sh <<'SHOW'
g='\033[1;32m'; b='\033[1;34m'; n='\033[0m'
prompt() { printf "${g}anna@pi${n}:${b}~/Documents${n}\$ "; }
prompt; echo ls; printf "${b}Recipes${n}  ${b}School${n}  Letter.txt  \033[32mbackup.sh${n}\n"
prompt; echo "df -h ~"; printf "Filesystem      Size  Used Avail Use%% Mounted on\n/dev/mmcblk0p2   59G   12G   45G  21%% /\n"
prompt; sleep 30
SHOW
    GDK_BACKEND=wayland app terminal 5 lxterminal --no-remote -e bash $there/terminal-show.sh
fi

wanted desktop && grab desktop
if wanted desktop-icons; then    # the icons dragged to places of their own
    places=$HOME/.config/lychee/desktop-icons.json; mkdir -p "${places%/*}"
    cat > "$places" <<'JSON'
{ "/trash": { "x": 60, "y": 40, "r": true, "b": true },
  "Holiday photos": { "x": 330, "y": 80, "r": false, "b": false },
  "Shopping list.txt": { "x": 190, "y": 270, "r": false, "b": false } }
JSON
    sleep 3; grab desktop-icons; rm "$places"; sleep 3
fi
if wanted compass; then ipc compass open; sleep 2; grab compass; ipc compass close; sleep 1; fi
if wanted compass-search; then      # an app, pages of Settings and pretend files with one word
    mkdir -p "$HOME/Documents/Backpacking"; echo "Tent" > "$HOME/Documents/Backpack list.txt"
    ipc compass search back; sleep 3; grab compass-search; ipc compass close; sleep 1; rm -r "$HOME/Documents/Backpack list.txt" "$HOME/Documents/Backpacking"
fi
if wanted calendar; then ipc calendar toggle; sleep 2; grab calendar; ipc calendar toggle; sleep 1; fi
if wanted quick-panel; then
    notify-send -a Market -i $code/apps/market/market.svg "Updates are ready" "5 apps can be updated."
    ipc quickpanel open; sleep 3; grab quick-panel; ipc quickpanel close; sleep 1
fi
for page in computer power; do
    if wanted quick-$page; then ipc quickpanel open; ipc quickpanel page $page; sleep 3; grab quick-$page; ipc quickpanel close; sleep 1; fi
done
if wanted themes; then
    for theme in Lychee Blueberry Kiwi; do ipc theme set $theme; sleep 4; grab theme-$theme; done
    ipc theme set Lychee; sleep 3
    QT_QPA_PLATFORM=offscreen python3 - $out <<'PY'
import sys
from PySide6.QtGui import QImage, QPainter, QColor
from PySide6.QtCore import Qt
out = sys.argv[1]
w, h, gap = 640, 360, 16
whole = QImage(3 * w + 2 * gap, h, QImage.Format_ARGB32)
whole.fill(QColor(0, 0, 0, 0))
painter = QPainter(whole)
for i, theme in enumerate(("Lychee", "Blueberry", "Kiwi")):
    picture = QImage(f"{out}/theme-{theme}.png").scaled(w, h, Qt.IgnoreAspectRatio, Qt.SmoothTransformation)
    painter.drawImage(i * (w + gap), 0, picture)
painter.end()
whole.save(f"{out}/themes.png")
PY
    rm -f $out/theme-*.png
fi
if wanted dark; then ipc theme mode dark; sleep 5; grab dark; ipc theme mode light; sleep 3; fi
if wanted high-contrast; then
    choices=$HOME/.config/lychee/accessibility.json; mkdir -p "${choices%/*}"
    echo '{"highContrast": true}' > $choices; ipc quickpanel open; sleep 5; grab high-contrast; ipc quickpanel close
    echo '{"highContrast": false}' > $choices; sleep 3
fi
if wanted lock-screen; then ipc lock lock; sleep 5; grab lock-screen; fi
pkill_test() {
    for p in $(pgrep -f "$1"); do
        grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p
    done
}
pkill_test "qs -p $code/shell"; pkill_test swayidle
kill $labwc; wait $labwc 2>/dev/null

# The media keys, and the touchpad in Mouse and keyboard
if wanted settings-input || wanted keys; then
    (
        export LYCHEE_COMPUTER=pi5-display LYCHEE_BACKLIGHT_DIR=$there/backlight
        mkdir -p $there/backlight/screen; echo 100 > $there/backlight/screen/max_brightness; echo 65 > $there/backlight/screen/brightness
        headless $code/session/labwc
        sleep 8
        app settings-input 6 python3 -B $there/docs-settings.py $code input
        if wanted keys; then ipc keys brightnessUp; sleep 0.6; grab keys; fi
        pkill_test "qs -p $code/shell"; pkill_test swayidle
        kill $labwc; wait $labwc 2>/dev/null
    )
fi

# The pictures of the help: the window of an app at its own size, without a frame
mkdir -p $there/window
cat > $there/window/rc.xml <<'XML'
<?xml version="1.0"?>
<labwc_config><windowRules><windowRule identifier="*" serverDecoration="no"><action name="ToggleFullscreen"/></windowRule></windowRules></labwc_config>
XML
window() {       # window <picture> <width> <height> <seconds> <command…>
    picture=$1; size=$2x$3; wait=$4; shift 4
    wanted help-$picture || return 0
    for lang in en nl; do
        headless $there/window; wlr-randr --output HEADLESS-1 --custom-mode $size; sleep 1
        name=help-$picture; [ $lang = en ] || name=$name-$lang
        LANGUAGE=$lang "$@" > $out/$name.log 2>&1 &
        pid=$!; sleep $wait; grab $name; kill $pid; wait $pid 2>/dev/null
        kill $labwc; wait $labwc 2>/dev/null
    done
}
window settings-overview 980 640 6 python3 -B $there/docs-settings.py $code overview
window settings-appearance 980 640 6 python3 -B $there/docs-settings.py $code appearance
window settings-theme-editor 980 640 6 python3 -B $there/docs-settings.py $code theme-editor
window settings-sound 980 640 6 python3 -B $there/docs-settings.py $code sound
window settings-access 980 640 6 python3 -B $there/docs-settings.py $code access
window market-recommended 1060 700 14 python3 -B $there/docs-market.py $code picks
window market-updates 1060 700 14 python3 -B $there/docs-market.py $code
window music-stations 1100 720 14 python3 -B $code/apps/music/music.py
window pilab-pins 960 560 6 python3 -B $code/apps/pilab/pilab.py
window pilab-projects 960 560 6 python3 -B $code/apps/pilab/pilab.py --projects

# The login screen and Setup: each in its own labwc, as on a real Pi
for part in login setup setup-apps; do
    wanted $part || continue
    settings=$code/session/$([ $part = login ] && echo greeter || echo setup)
    mkdir -p $there/$part; cp $settings/* $there/$part/; rm -f $there/$part/autostart
    # --demo gives a window: show it on the whole screen, as the real one is
    sed -i 's|</openbox_config>|<windowRules><windowRule identifier="*" serverDecoration="no"><action name="ToggleFullscreen"/></windowRule></windowRules></openbox_config>|' $there/$part/rc.xml
    headless $there/$part
    if [ $part = login ]; then
        # the language of the pictures, whatever the test Pi itself has
        echo "LANG=$LANG" > $there/no-locale
        sed -i "s|/etc/default/locale|$there/no-locale|" $code/apps/greeter/greeter.py
        # not the theme the test Pi itself has now, and a made-up name on the network
        sed -i "s|/var/lib/lychee/greeter\"|$there/no-theme\"|" $code/apps/common/themes.py
        sed -i 's|^def network_name():|&\n    return "raspberrypi.lan"|' $code/apps/common/netname.py
        LYCHEE_GREETER_PEOPLE="Anna,Bob,Carla" LYCHEE_GREETER_HERE="Anna" python3 -B $code/apps/greeter/greeter.py --demo > $out/$part.log 2>&1 &
    else
        python3 -B $code/apps/setup/setup.py --demo --step $([ $part = setup ] && echo 3 || echo 4) > $out/$part.log 2>&1 &
    fi
    pid=$!; sleep 8; grab $part; kill $pid; wait $pid 2>/dev/null
    kill $labwc; wait $labwc 2>/dev/null
done
INNER

pi "bash -s" <<REMOTE
export there=$there shots="$shots"
mkdir $there/pi      # Files shows the name of the home folder
export HOME=$there/pi XDG_RUNTIME_DIR=\$(mktemp -d) LANG=${DOCS_LANGUAGE:-en_GB}.UTF-8 LANGUAGE=${DOCS_LANGUAGE:-en}
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
chmod 700 "\$XDG_RUNTIME_DIR"
case " $shots " in *" files "*) export LYCHEE_DIR=$there/code XDG_CURRENT_DESKTOP=Lychee:labwc:wlroots; . $there/files-env.sh ;; esac
timeout 900 dbus-run-session -- bash $there/inner.sh < /dev/null > $there/run.log 2>/dev/null
grep -hiE "traceback|^\w*error|\.qml:[0-9]+" $there/out/*.log 2>/dev/null | grep -v xdg-desktop-portal | sort | uniq -c | head
rm -rf "\$HOME" "\$XDG_RUNTIME_DIR" 2>/dev/null || true
REMOTE

for name in $shots; do
    if [ -n "${DOCS_LANGUAGE:-}" ]; then
        case $name in help-*) continue ;; esac
        mkdir -p "$REPO_DIR/shots/$DOCS_LANGUAGE"
        scp -q "${SSH_OPTS[@]}" "$PI:$there/out/$name.png" "$REPO_DIR/shots/$DOCS_LANGUAGE/" && echo "shots/$DOCS_LANGUAGE/$name.png"
        continue
    fi
    case $name in
    help-*) rest=${name#help-}; to=apps/${rest%%-*}/help/images; picture=${rest#*-}
            for suffix in "" -nl; do
                scp -q "${SSH_OPTS[@]}" "$PI:$there/out/$name$suffix.png" "$REPO_DIR/$to/$picture$suffix.png" && echo "$to/$picture$suffix.png"
            done ;;
    *)      scp -q "${SSH_OPTS[@]}" "$PI:$there/out/$name.png" "$REPO_DIR/docs/screenshots/" && echo "docs/screenshots/$name.png" ;;
    esac
done
pi "rm -rf $there"
