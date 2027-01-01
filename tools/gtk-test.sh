#!/usr/bin/env bash
# Measures whether texts can be read in GTK 3 apps (Mail, Files, Text Editor) in every theme, light and dark, also with high
# contrast: bars with messages, the list of Mail, buttons, quiet lines. Off-screen on the Pi, with the real app theme
# (session/lychee-theme, themes/lychee/gtk-3.0) and the real style of Mail, in a HOME of its own. The limit is that of
# tools/design-test.py, which checks the colours themselves.
#
#   tools/gtk-test.sh            what is too low (half a minute; also ON=docker)
#   tools/gtk-test.sh all        also prints the lowest contrast of every text
#   CODE=<folder> …              another copy of the code, to compare
#
# Pictures go to shots/gtk/.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
code="${CODE:-$REPO_DIR}"
there="$(pi 'mktemp -d /tmp/lychee-gtk.XXXXXX')"
trap 'pi "rm -rf $there"' EXIT
pi "mkdir -p $there/apps"
for dir in themes session apps/common; do rsync -a -e "ssh ${SSH_OPTS[*]}" "$code/$dir/" "$PI:$there/$dir/"; done
scp -q "${SSH_OPTS[@]}" "$TOOLS_DIR/gtk/contrast.py" "$PI:$there/"
pi "bash -s" "$there" <<'REMOTE' > "${TMPDIR:-/tmp}/gtk-test.$$"
export there=$1 LYCHEE_DIR=$1 LYCHEE_TEST=1 LANG=C.UTF-8 GSETTINGS_BACKEND=keyfile NO_AT_BRIDGE=1 PYTHONDONTWRITEBYTECODE=1
unset WAYLAND_DISPLAY DISPLAY XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS
export XDG_RUNTIME_DIR=$there/run; mkdir -m 700 $there/run; mkdir $there/out
cat > $there/one.sh <<'ONE'
IFS='|' read -r name accent dark soft mode high <<< "$1"
export HOME="$there/home-$name-$mode-$high"; mkdir -p "$HOME/.config/lychee" "$HOME/.config/gtk-3.0"
[ -z "$high" ] || echo '{"highContrast": true}' > "$HOME/.config/lychee/accessibility.json"
sh $there/session/lychee-theme "$name" "$accent" "$dark" "$soft" "$mode" >/dev/null 2>"$HOME/errors" || { echo "LOW	0	$name $mode$high	the theme was not made	$(tail -1 "$HOME/errors")"; exit; }
GTK_THEME=Lychee timeout 60 python3 $there/contrast.py "$name $mode$high" $there/out 2>"$HOME/errors" || echo "LOW	0	$name $mode$high	not measured	$(tail -1 "$HOME/errors")"
[ -z "$high" ] || {   # Mail takes the theme of GNOME then, with themes/lychee/mail-high-contrast.css
    [ "$mode" = dark ] && own=HighContrastInverse || own=HighContrast
    GTK_THEME=$own timeout 60 python3 $there/contrast.py "$name $mode$high in Mail" $there/out mail 2>>"$HOME/errors" || echo "LOW	0	$name $mode$high	Mail is not measured	$(tail -1 "$HOME/errors")"; }
[ "$mode" = light ] || [ -s "$HOME/.local/share/themes/Lychee/gtk-3.0/gtk-dark.css" ] || echo "LOW	0	$name $mode$high	Mail: no gtk-dark.css, so it is not in the theme	"
grep -hiE "gtk.css|parsing" "$HOME/errors" | head -3 | sed "s/^/LOW	0	$name $mode$high	style	/"
ONE
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 & labwc=$!
for i in $(seq 50); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 '^wayland-[0-9]*$'); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d GDK_BACKEND=wayland
python3 - <<'LIST' | xargs -d '\n' -P 4 -n 1 bash $there/one.sh
import os, sys
sys.path.insert(0, os.environ["there"] + "/apps/common")
import themes
for name, t in themes.THEMES.items():
    for mode in ("light", "dark"):
        for high in ("", " high"):
            print("|".join([name, t["accent"], t["dark"], t["soft"], mode, high]))
LIST
kill $labwc
REMOTE
result="${TMPDIR:-/tmp}/gtk-test.$$"
mkdir -p "$REPO_DIR/shots/gtk"; rsync -a -e "ssh ${SSH_OPTS[*]}" "$PI:$there/out/" "$REPO_DIR/shots/gtk/"
python3 - "$result" "${1:-}" <<'SHOW'
import sys
lines = [l.rstrip("\n").split("\t") for l in open(sys.argv[1])]
lowest = {}
for state, ratio, theme, what, how in lines:
    if state != "note" and float(ratio) < lowest.get(what, (99,))[0]:
        lowest[what] = (float(ratio), theme, how)
for note in sorted({l[3] for l in lines if l[0] == "note"}):
    print("note ", note)
bad = {w for s, _r, _t, w, _h in lines if s == "LOW"}
for what, (ratio, theme, how) in sorted(lowest.items(), key=lambda x: x[1]):
    if what in bad or sys.argv[2] == "all":
        print(f"{'FAIL' if what in bad else 'ok  '} {ratio:5.2f}  {what}: {how} ({theme})")
themes = {l[2] for l in lines}
print(f"{sum(l[0] != 'note' for l in lines)} texts in {len(themes)} themes: " + (f"{sum(l[0] == 'LOW' for l in lines)} hard to read" if bad else "all can be read"))
sys.exit(bool(bad) or len(themes) != 30)
SHOW
rm -f "$result"
