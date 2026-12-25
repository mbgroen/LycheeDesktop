#!/usr/bin/env bash
# One round of tools/measure.sh, on the Pi itself, in a D-Bus session of its own ($n: old or new, $code, $there).
python3 -B $code/session/lychee-labwc; cp -r $code/session/labwc $HOME/lw; rm -f $HOME/lw/autostart
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128 labwc -C $HOME/lw >/dev/null 2>&1 & l=$!; sleep 1.5
export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$") QT_QPA_PLATFORM=wayland; wlr-randr --output HEADLESS-1 --custom-mode 1920x1080@60
export QT_LOGGING_RULES="qt.scenegraph.time.renderloop.debug=true"
cpu() { awk '{print $14+$15}' /proc/$1/stat; }
memory() { awk '/^Pss:/{print int($2/1024)}' /proc/$1/smaps_rollup; }
frames() {      # frames <name> <log> <first line>
    tail -n +$(($3 + 1)) $2 | grep -oE "frame rendered in [0-9]+ms" | grep -oE "[0-9]+" | sort -n \
        | awk -v n="$1" '{v[NR]=$1; if ($1 > 17) late++} END {printf "%s: %d frames, 95%% within %d ms, over 17 ms: %d, longest %d ms\n", n, NR, v[int(NR*.95)], late, v[NR]}'; }

qs -p $code/shell > $there/shell-$n.log 2>&1 & s=$!; sleep 7
a=$(cpu $s); sleep 8; b=$(cpu $s)
echo "$n shell: $(echo "scale=2; ($b-$a)/8" | bc)% of a core at rest, $(memory $s) MB"
k=$(wc -l < $there/shell-$n.log)
for panel in compass quickpanel; do for i in 1 2 3 4; do timeout 5 qs -p $code/shell ipc call $panel toggle >/dev/null 2>&1; sleep 0.6; done; done
frames "$n Compass and quick panel" $there/shell-$n.log $k
kill $s; sleep 1

python3 -B $there/window.py $code > $there/window-$n.log 2>&1 & s=$!; sleep 4
k=$(wc -l < $there/window-$n.log); a=$(cpu $l); sleep 8; b=$(cpu $l)
frames "$n moving window, labwc $(echo "scale=1; ($b-$a)/8" | bc)% of a core" $there/window-$n.log $k
kill $s; sleep 0.5
for app in settings drives; do
    python3 -B $code/apps/$app/$app.py >/dev/null 2>&1 & p=$!; sleep 5; echo "$n $app: $(memory $p) MB"; kill $p; sleep 0.5
done
kill $l
