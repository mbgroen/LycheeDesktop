#!/bin/bash
# The session of tools/accounts-test.sh in the container: a keyring, labwc without a screen, and one part of the test.
part="$1"
export HOME=/home/tester XDG_RUNTIME_DIR=/tmp/run LANG=C.UTF-8 LYCHEE_DIR=/src LYCHEE_TEST=1 LYCHEE_COMPUTER=pi5 PYTHONDONTWRITEBYTECODE=1
export ADW_DISABLE_PORTAL=1 GSK_RENDERER=cairo LIBGL_ALWAYS_SOFTWARE=1 WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS=1
# The defaults of Lychee for Mail, as when the package is installed
mkdir -p /tmp/schemas; cp /usr/share/glib-2.0/schemas/* /tmp/schemas/ 2>/dev/null; cp /src/session/lychee-mail.gschema.override /tmp/schemas/zz_lychee.gschema.override
glib-compile-schemas --strict /tmp/schemas || exit 1
export GSETTINGS_SCHEMA_DIR=/tmp/schemas XDG_CURRENT_DESKTOP=Lychee:labwc:wlroots
mkdir -pm 700 $XDG_RUNTIME_DIR; mkdir -p $HOME/.config/lychee
exec dbus-run-session -- bash -c '
    printf test | gnome-keyring-daemon --unlock --components=secrets >/dev/null 2>&1
    WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C /src/session/labwc >/dev/null 2>&1 &
    for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
    export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
    [ -z "$SHOT" ] || wlr-randr --output HEADLESS-1 --custom-mode $([ "$1" = look ] && echo 1500x900 || echo 1100x760)
    dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM
    case "$1" in
        page) python3 /src/tools/accounts/page.py 2>/tmp/errors; code=$? ;;
        apps) python3 /src/tools/accounts/page.py keep 2>/tmp/errors | grep FAIL && exit 1; python3 /src/tools/accounts/apps.py 2>>/tmp/errors; code=$? ;;
        look) python3 /src/tools/accounts/page.py keep 2>/tmp/errors | grep FAIL && exit 1; python3 /src/tools/accounts/look.py 2>>/tmp/errors; code=$? ;;
        google) bash /src/tools/accounts/google.sh 2>/tmp/errors; code=$? ;;
        shell) sleep 600 ;;
    esac
    # Settings must not complain, whatever else the pretend session lacks
    if grep -E "\.qml:[0-9]+|Traceback|Error" /tmp/errors | grep -vE "portal|dbind"; then echo "FAIL errors, see above"; code=1; fi
    exit $code' bash "$part"
