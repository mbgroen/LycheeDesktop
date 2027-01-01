#!/usr/bin/env bash
# Uses the window of Pit Crew with a pretend mouse, keyboard, model and keyring, off-screen on
# the test Pi: no key, no costs. All at the same time, half a minute. Pictures: shots/assistant-*.png.
#
# start: the program itself, started twice with a file, and which app opens an extension file.
#
#   tools/assistant-window-test.sh [talk|faults|flow|options|extensions|file|start|look-light|look-dark|look-largest|look-<language>…]
set -euo pipefail
. "$(dirname "$0")/lib.sh"
mkdir -p "$REPO_DIR/shots"
there="$(pi 'mktemp -d /tmp/lychee-assistant-window.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/apps" "$REPO_DIR/themes" "$REPO_DIR/shell" "$REPO_DIR/session" "$TOOLS_DIR/assistant" "$REPO_DIR/packaging/goose.json" "$PI:$there/"
rm -f "$REPO_DIR"/shots/assistant-*.png
code=0
pi "bash -s" "$there" "$@" <<'REMOTE' || code=$?
export there=$1 LYCHEE_TEST=1 LANG=en_GB.UTF-8; shift
[ $# -gt 0 ] || set -- talk faults flow options extensions file start look-light look-dark look-largest look-de
unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY
goose=$(bash $there/assistant/goose.sh $there/goose.json) || exit 1; export goose
mkdir $there/out
one() (
    export part=$1 HOME=$there/home-$1 XDG_RUNTIME_DIR=$there/run-$1 LANGUAGE=en
    mkdir -p $HOME/.config/lychee; mkdir -m 700 $XDG_RUNTIME_DIR
    case $part in
        look-dark) echo '{"mode": "dark", "accent": "#D9506A", "dark": "#F4A6B7", "soft": "#46242F", "deep": "#B8304F"}' > $HOME/.config/lychee/colors ;;
        look-largest) echo 1.5 > $HOME/.config/lychee/text-size ;;
        talk|faults|flow|options|extensions|file|start|look-light) ;;
        look-*) LANGUAGE=${part#look-} ;;
    esac
    timeout -k 5 100 dbus-run-session -- bash -c '
      WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
      for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
      export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland
      wlr-randr --output HEADLESS-1 --custom-mode 1040x760 >/dev/null 2>&1
      if [ $part = start ]; then
        say() { if [ "$1" = 0 ]; then echo "ok   $2"; else echo "FAIL $2"; fi; }
        mkdir -p ~/.local/share/mime/packages ~/.local/share/applications
        cp $there/session/lychee-mime.xml ~/.local/share/mime/packages/; cp $there/session/lychee-mimeapps.list ~/.local/share/applications/mimeapps.list
        sed "s|@DIR@|$there/apps/assistant|; /^TryExec/d" $there/apps/assistant/lychee-assistant.desktop > ~/.local/share/applications/lychee-assistant.desktop
        update-mime-database ~/.local/share/mime 2>/dev/null
        (cd $there/assistant; python3 -Bc "import bundles, os; bundles.make(os.path.expanduser(\"~/try.mcpb\"))")
        gio info -a standard::content-type ~/try.mcpb | grep -q application/x-mcpb; say $? "the kind of file is known"
        gio mime application/x-mcpb | grep -m1 -q lychee-assistant.desktop; say $? "and Pit Crew opens it"
        python3 -B $there/apps/assistant/assistant.py ~/try.mcpb 2>$there/$part.log & first=$!
        for i in $(seq 50); do [ -S $XDG_RUNTIME_DIR/lychee-assistant.sock ] && break; sleep 0.1; done; sleep 3
        timeout 10 python3 -B $there/apps/assistant/assistant.py ~/try.mcpb; say $? "a second start gives its file to the first and ends"
        sleep 1; kill -0 $first; say $? "the first goes on"; kill $first; wait $first
        code=0
      else python3 -B $there/assistant/window.py $there $there/out $goose $part 2>$there/$part.log; code=$?; fi
      kill $labwc; exit $code' >$there/$part.txt 2>/dev/null </dev/null || echo "FAIL $part" >>$there/$part.txt
)
for part in "$@"; do one $part & done; wait
cat $there/*.txt | grep -v ^SpiRegistry
cat $there/*.log | grep -E "Traceback|Error|File|\.qml:[0-9]+" | grep -v portal | sort | uniq -c | head -20
left=$(pgrep -fa "$there" | grep -E 'goose|bwrap' || true); [ -z "$left" ] && echo 'ok   nothing is left running' || { echo "FAIL left running: $left" | tee $there/left.txt; }
! grep -q FAIL $there/*.txt
REMOTE
rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/"
exit $code
