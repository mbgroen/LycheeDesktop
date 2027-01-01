#!/usr/bin/env bash
# Tests which app opens a text and an RTF file (session/lychee-mimeapps.list and openFile() in shell/Apps.qml), with and
# without LibreOffice, and that a choice of your own wins. With pretend apps that only note what they get, in a HOME
# and folders of their own; then it asks the same of the apps that are really installed, without starting one.
#
#   tools/open-with-test.sh      a few seconds; also ON=docker (only the pretend apps there)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-open.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
scp -q "${SSH_OPTS[@]}" "$REPO_DIR/session/lychee-mimeapps.list" "$REPO_DIR/shell/Apps.qml" "$PI:$there/"
pi "bash -s" "$there" <<'REMOTE'
there=$1; bad=0
unset XDG_DATA_HOME XDG_CONFIG_HOME DISPLAY DBUS_SESSION_BUS_ADDRESS
export HOME=$there/home XDG_CURRENT_DESKTOP=Lychee:labwc:wlroots WAYLAND_DISPLAY=none LC_ALL=C.UTF-8 BROWSER=false
real=${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
apps=$there/data/applications; mkdir -p $HOME/.config $apps; ln -s /usr/share/mime $there/data/mime
cp $there/lychee-mimeapps.list $apps/
export XDG_DATA_DIRS=$there/data
check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: $2, should be $3"; bad=1; fi; }
app() { printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s/pretend-%s %%f\nMimeType=%s\n' "$1" $there "$1" "$2" > $apps/$1.desktop
        printf '#!/bin/sh\n[ -e "$1" ] && echo %s >> %s/opened\n' "$1" $there > $there/pretend-$1; chmod +x $there/pretend-$1
        update-desktop-database $apps 2>/dev/null || { echo "[MIME Cache]"; for m in $(cat $apps/*.desktop | sed -n 's/^MimeType=//p' | tr ';' '\n' | sort -u); do
            echo "$m=$(grep -l "^MimeType=.*$m;" $apps/*.desktop | xargs -n1 basename | tr '\n' ';')"; done; } > $apps/mimeinfo.cache; }
# The line that the shell uses itself
line=$(sed -n "s/^ *return \[\"sh\", \"-c\", '\(.*\)', \"sh\", path\];/\1/p" $there/Apps.qml)
[ -n "$line" ] || { echo "FAIL  openFile() is not in shell/Apps.qml"; exit 1; }
opens() {    # opens <file> [xdg-open]: the pretend app that got it
    rm -f $there/opened
    if [ "${2:-}" = xdg-open ]; then timeout 10 xdg-open "$1"; else timeout 10 sh -c "$line" sh "$1"; fi >/dev/null 2>&1 </dev/null
    for _ in $(seq 20); do [ -s $there/opened ] && break; sleep 0.1; done
    cat $there/opened 2>/dev/null || echo nothing
}
cd $there; printf '{\\rtf1\\ansi Hello}' > "a letter & more.rtf"; cp a*.rtf no-name; echo hi > a.txt; echo '# hi' > a.md; echo hi > README; echo 'print(1)' > a.py; : > empty.txt; echo '{}' > a.json
# Without mimetype, which every Lychee has, xdg-open asks "file", and that calls RTF by its other name
ways="gio xdg-open"; command -v mimetype >/dev/null || { ways=gio; echo "note  no mimetype here: xdg-open is not tested"; }
letter="a letter & more.rtf"
app geany 'text/plain;text/x-python;application/xml;'
app org.xfce.mousepad 'text/plain;application/x-zerosize;'
for with in $ways; do
    check "without LibreOffice RTF opens in the text editor ($with)" "$(opens "$letter" $with)" org.xfce.mousepad
    check "a text opens in the text editor ($with)" "$(opens a.txt $with)" org.xfce.mousepad
done
for f in a.md README empty.txt a.json; do check "$f opens in the text editor" "$(opens $f)" org.xfce.mousepad; done
check "Python still opens in the code editor" "$(opens a.py)" geany
app libreoffice-writer 'application/rtf;text/rtf;application/msword;application/x-extension-txt;text/plain;'
for with in $ways; do
    check "LibreOffice installed later: RTF opens in Writer at once ($with)" "$(opens "$letter" $with)" libreoffice-writer
    check "… and a text still in the text editor ($with)" "$(opens a.txt $with)" org.xfce.mousepad
done
check "RTF without .rtf in its name too" "$(opens no-name)" libreoffice-writer
printf '[Default Applications]\ntext/plain=geany.desktop\napplication/rtf=geany.desktop\n' > $HOME/.config/mimeapps.list
for with in $ways; do
    check "your own choice for RTF wins ($with)" "$(opens "$letter" $with)" geany
    check "your own choice for texts wins ($with)" "$(opens a.txt $with)" geany
done
check "… also for a .md" "$(opens a.md)" geany
rm $HOME/.config/mimeapps.list; rm $apps/libreoffice-writer.desktop; app geany 'text/plain;text/x-python;application/xml;'
check "LibreOffice removed again: the text editor" "$(opens "$letter")" org.xfce.mousepad
rm $apps/org.xfce.mousepad.desktop; app geany 'text/plain;text/x-python;application/xml;'
check "without the text editor too: what is left" "$(opens "$letter")" geany
# The apps of this computer, only asked
export XDG_DATA_DIRS=$there/list:$real; mkdir -p $there/list/applications; cp $there/lychee-mimeapps.list $there/list/applications/
here() { [ -e /usr/share/applications/$1 ]; }
if here org.xfce.mousepad.desktop && here geany.desktop; then
    check "really here: texts" "$(xdg-mime query default text/plain)" org.xfce.mousepad.desktop
    check "really here: texts, for Files" "$(gio mime text/plain | head -1 | sed 's/.*: //')" org.xfce.mousepad.desktop
    here libreoffice-writer.desktop && want=libreoffice-writer.desktop || want=org.xfce.mousepad.desktop
    check "really here: RTF" "$(xdg-mime query default application/rtf)" $want
    check "really here: RTF, for Files" "$(gio mime application/rtf | head -1 | sed 's/.*: //')" $want
else echo "note  Mousepad and Geany are not both installed here: only the pretend apps were tested"; fi
exit $bad
REMOTE
