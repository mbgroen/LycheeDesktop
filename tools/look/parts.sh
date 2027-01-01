#!/usr/bin/env bash
# One part of tools/look.sh, on the computer itself, in a D-Bus session of its own ($part, $there; $size is the screen).
export PATH=$there/bin:$PATH
code=$there/code; out=$there/out; export LYCHEE_DIR=$code LYCHEE_TEST=1 USER=pi
headless() { rm -f $XDG_RUNTIME_DIR/wayland-*; WAYLAND_DISPLAY= WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc -C "$1" >/dev/null 2>&1 & labwc=$!
  for i in $(seq 30); do d=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done; export WAYLAND_DISPLAY=$d QT_QPA_PLATFORM=wayland; wlr-randr --output HEADLESS-1 --custom-mode ${2:-1600x900}; }
ipc() { timeout 5 qs -p $code/shell ipc call "$@" >/dev/null; }
grab() { grim "$out/$1.png"; }
app() { n=$1; w=$2; shift 2; "$@" > $out/$n.log 2>&1 & p=$!; sleep $w; grab $n; kill $p; wait $p 2>/dev/null; }
stop() { for p in $(pgrep -f "qs -p $code/shell") $(pgrep swayidle); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && kill $p; done; kill $labwc; wait $labwc 2>/dev/null; }
set_() { app $1-$2 6 python3 -B $there/docs-settings.py $code $2; }
mkdir -p "$HOME/Desktop/Holiday photos" $HOME/.config/lychee; echo x > "$HOME/Desktop/Shopping list.txt"
menu=$HOME/.local/share/applications; mkdir -p "$menu"
for e in $code/apps/*/lychee-*.desktop; do a=${e%/*}; sed "/^Icon/s|@DIR@|$a|; s|@DIR@|/usr/share/lychee/apps/${a##*/}|" "$e" > "$menu/${e##*/}"; done
python3 -B $code/session/lychee-labwc
A=$code/apps; W=${size:-1600x900}
start() { headless $code/session/labwc $W; sleep 8; }
quick() { ipc quickpanel open; sleep 3; grab $1; ipc quickpanel close; sleep 1; }
comp() { ipc compass open; sleep 2; grab $1; ipc compass close; sleep 1; }
dark() { start; ipc theme mode dark; sleep 4; }
key() { for k in "$@"; do timeout 2 wtype -k $k; done; }
reading() {   # large letters or high contrast, for the desktop and for the login screen and the first start
  case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size; t=1.5 ;; *) t=1 ;; esac; case $part in *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json; h=true ;; *) h=false ;; esac
  mkdir -p $HOME/.cache/lychee-greeter; echo "{\"text\": \"$t\", \"contrast\": $h}" > $HOME/.cache/lychee-greeter/reading; }
own() { mkdir -p $HOME/s; cp $code/session/$1/* $HOME/s/; rm -f $HOME/s/autostart   # the login screen or Setup, over the whole screen
  sed -i 's|</openbox_config>|<windowRules><windowRule identifier="*" serverDecoration="no"><action name="ToggleFullscreen"/></windowRule></windowRules></openbox_config>|' $HOME/s/rc.xml; headless $HOME/s $W; }
case $part in
dark1) dark; for p in overview appearance network wifi users sound; do set_ dark $p; done; ipc theme set Kiwi; sleep 4; set_ kiwidark overview; stop ;;
dark2) dark; app dark-market 14 python3 -B $A/market/market.py; app dark-music 12 python3 -B $A/music/music.py; app dark-pilab 6 python3 -B $A/pilab/pilab.py; stop ;;
dark3) dark; app dark-drives 6 python3 -B $there/pretend.py $code; app dark-backup 6 python3 -B $there/docs-backup.py $code home; . $there/camera/env.sh; app dark-camera 7 python3 -B $there/camera/pretend.py $code video
  mkdir -p $HOME/Documents/School $HOME/Music $HOME/Pictures; GDK_BACKEND=wayland app dark-files 7 nemo $HOME; comp dark-compass; quick dark-quick; ipc calendar toggle; sleep 2; grab dark-calendar; stop ;;
pc|pc-dark|pc-hc|pc-big|de-pc|pc-small|pc-ph|ph-dark|ph-hc|ph-big|de-ph|ph-small|ph-small-big) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Photos
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac; . $there/photos/env.sh; for p in all viewer editor light import; do app $part-$p 12 python3 -B $there/photos/pretend.py $code $p; done; stop ;;
small-big) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Pit Crew
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac; for p in chat ask setup key; do app $part-$p 6 python3 -B $there/assistant/pretend.py $code $p; done; stop ;;
small-big) echo 1.5 > $HOME/.config/lychee/text-size; start; for p in network wifi; do set_ smallbig $p; done; stop ;;
st1) start; for p in shortcuts system about; do set_ st $p; done; ipc power button; sleep 2; grab st-power; key Escape; sleep 1
  notify-send -a Market "Updates are ready" "5 apps can be updated."; notify-send -u critical -a Drives "Take the drive out safely" "HOLIDAY is still busy."; sleep 2; grab st-notify; quick st-notiflist; stop ;;
st2) start; ipc quickpanel open; sleep 2; for w in wifi bluetooth sound computer remote power; do ipc quickpanel page $w; sleep 2; grab st-quick-$w; done; ipc quickpanel close; sleep 1
  for t in zzzz printer; do ipc compass search $t; sleep 2; grab st-compass-$t; ipc compass close; sleep 1; done; app st-backup-none 6 python3 -B $A/backup/backup.py; stop ;;
st3) start; python3 -B $A/market/market.py >/dev/null 2>&1 & p=$!; sleep 22; timeout 3 wtype qwxyz; sleep 3; grab st-market-none; key BackSpace BackSpace BackSpace BackSpace BackSpace; timeout 3 wtype audacity; sleep 3; grab st-market-search; key Tab Return; sleep 3; grab st-market-details; kill $p; sleep 1; app st-music-lib 9 python3 -B $A/music/music.py --library; stop ;;
st4) start; app st-pilab-if 6 python3 -B $A/pilab/pilab.py --interfaces; app st-chromium 16 chromium --ozone-platform=wayland --no-first-run --disable-gpu --user-data-dir=$HOME/chr about:blank; app st-terminal 5 lxterminal; stop ;;
big) echo 1.5 > $HOME/.config/lychee/text-size; start; for p in overview network wifi appearance; do set_ big $p; done; app big-market 14 python3 -B $A/market/market.py; quick big-quick; comp big-compass; stop ;;
hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json; start; for p in overview network wifi; do set_ hc $p; done; ipc theme mode dark; sleep 4; set_ hcdark network; set_ hcdark wifi; quick hcdark-quick; stop ;;
de1) start; for p in overview network wifi appearance boot power input access; do set_ de $p; done; stop ;;
de2) start; app de-market 14 python3 -B $there/docs-market.py $code; app de-backup 6 python3 -B $there/docs-backup.py $code home; quick de-quick; comp de-compass; stop ;;
small) start; grab small-desktop; for p in overview network wifi; do set_ small $p; done; app small-market 14 python3 -B $A/market/market.py; quick small-quick; comp small-compass; stop ;;
set|de-set|small-set|small-set-big|set-hc|set-dark) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Settings: the joined pages
  start; case $part in *hc|*dark) ipc theme mode dark; sleep 4 ;; esac; for p in overview about shortcuts access firewall users boot performance; do set_ $part $p; done; for t in firewall startup; do ipc compass search $t; sleep 2; grab $part-compass-$t; ipc compass close; sleep 1; done; stop ;;
bd|bd-dark|bd-hc|bd-big|de-bd|bd-small|bd-small-big) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Backup and Drives
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac
  for p in home choose none system; do rm -f $HOME/.config/lychee/backup.json; app $part-backup-$p 6 python3 -B $there/docs-backup.py $code $p; done
  app $part-drives 6 python3 -B $there/pretend.py $code /dev/sdb; app $part-drives-one 6 python3 -B $there/pretend.py $code /dev/sda
  app $part-drives-details 6 python3 -B $there/pretend.py $code /dev/nvme0n1 details; app $part-drives-format 6 python3 -B $there/pretend.py $code /dev/sda format; stop ;;
mk|mk-dark|mk-hc|mk-big|de-mk|mk-small|mk-small-big) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Market
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac
  for p in picks installed; do app $part-market-$p 16 python3 -B $A/market/market.py --$p; done; app $part-market-updates 9 python3 -B $there/docs-market.py $code; stop ;;
mm|mm-dark|mm-hc|mm-big|de-mm|mm-small|mm-small-big) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Music, Calendar, Pi Lab, help
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac; ipc calendar toggle; sleep 2; grab $part-calendar; ipc calendar toggle; sleep 1
  app $part-music 12 python3 -B $A/music/music.py; app $part-music-lib 9 python3 -B $A/music/music.py --library; app $part-pilab 6 python3 -B $A/pilab/pilab.py
  app $part-pilab-projects 6 python3 -B $A/pilab/pilab.py --projects; app $part-pilab-if 6 python3 -B $A/pilab/pilab.py --interfaces
 stop ;;
fc|fc-dark|fc-hc|fc-big|de-fc|fc-small|fc-small-big) case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac      # Files, Chromium, Terminal
  export XDG_CURRENT_DESKTOP=Lychee:labwc:wlroots; . $there/files-env.sh
  mkdir -p $HOME/Documents/School $HOME/Music $HOME/Pictures $HOME/Downloads; echo x > "$HOME/Documents/Letter.txt"
  start; dbus-update-activation-environment --all; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac
  GDK_BACKEND=wayland app $part-files 7 nemo $HOME/Documents; app $part-terminal 5 lxterminal --working-directory=$HOME/Documents
  app $part-chromium 16 chromium --ozone-platform=wayland --password-store=basic --disable-gpu chrome://newtab; stop ;;
comp) mkdir -p $HOME/Documents/School $HOME/Pictures; touch "$HOME/Documents/Printer guide.pdf" $HOME/Pictures/Printed.png; start
  for t in Kiwi Blueberry Orange; do ipc theme set $t; sleep 3; comp c-$t; done; ipc theme set Lychee; for t in print theme "12*7" zzzz; do ipc compass search "$t"; sleep 2; grab "c-${t%%[*]*}"; ipc compass close; sleep 1; done
  ipc compass open; sleep 2; key Right; sleep 1; key Right; sleep 1; key Menu; sleep 1; grab c-more; ipc compass close; ipc theme mode dark; sleep 4; ipc compass search print; sleep 2; grab c-dark-print; ipc compass close; for t in Kiwi Blueberry; do ipc theme set $t; sleep 3; comp c-dark-$t; done; stop ;;
comp-big) echo 1.5 > $HOME/.config/lychee/text-size; start; key Shift_L; comp cb; ipc compass search set; sleep 2; grab cb-search; ipc compass close; sleep 1; ipc compass open; sleep 2; key Right; sleep 1; key Right; sleep 1; key Menu; sleep 1; grab cb-more; stop ;;
comp-small-big) echo 1.5 > $HOME/.config/lychee/text-size; start; key Shift_L; comp csb; ipc compass search set; sleep 2; grab csb-search; ipc compass close; sleep 1; ipc compass open; sleep 2; key Right; sleep 1; key Right; sleep 1; key Menu; sleep 1; grab csb-more; stop ;;
comp-hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json; start; comp chc; ipc compass search set; sleep 2; grab chc-search; ipc compass close; ipc theme mode dark; sleep 4; comp chc-dark; stop ;;
de-comp) start; comp cde; ipc compass search ein; sleep 2; grab cde-search; stop ;;
q1) start; for t in Kiwi Blueberry; do ipc theme set $t; sleep 3; quick q-$t; done; ipc theme mode dark; sleep 3; quick q-Blueberry-dark; ipc theme set Orange; sleep 3; quick q-Orange-dark; stop ;;
q2) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json; echo 1.5 > $HOME/.config/lychee/text-size; start; quick q-hc-big; for w in computer remote power; do ipc quickpanel open; ipc quickpanel page $w; sleep 2; grab q-hc-big-$w; ipc quickpanel close; done; stop ;;
l1) start; for p in overview appearance screens power notifications sound bluetooth; do set_ l $p; done; stop ;;
l2) start; for p in accessibility region defaults boot performance network wifi vpn; do set_ l $p; done; stop ;;
l3) start; for p in firewall access printers users theme-editor input; do set_ l $p; done; stop ;;
l4) start; app l-market 14 python3 -B $there/docs-market.py $code; app l-music 11 python3 -B $A/music/music.py; app l-pilab 6 python3 -B $A/pilab/pilab.py; app l-pilab-projects 6 python3 -B $A/pilab/pilab.py --projects; stop ;;
l5) start; grab l-desktop; quick l-quick; comp l-compass; ipc calendar toggle; sleep 2; grab l-calendar; ipc calendar toggle; app l-backup 6 python3 -B $there/docs-backup.py $code home; app l-backup-system 6 python3 -B $there/docs-backup.py $code system; app l-drives 6 python3 -B $there/pretend.py $code; stop ;;
w1) start; app w-chromium 14 chromium --ozone-platform=wayland --no-first-run --disable-gpu --user-data-dir=$HOME/chr about:blank; mkdir -p $HOME/Documents/School $HOME/Music $HOME/Pictures; GDK_BACKEND=wayland app w-files 7 nemo $HOME; app w-terminal 5 lxterminal; app w-help 6 python3 -B $A/drives/drives.py --help; stop ;;
w3) start; python3 -B $A/drives/drives.py >/dev/null 2>&1 & a=$!; sleep 6; key F1; sleep 4; grab w-help; key Escape; kill $a; stop ;;
w2) start; python3 -B $A/pilab/pilab.py >/dev/null 2>&1 & a=$!; sleep 5; python3 -B $there/docs-settings.py $code overview >/dev/null 2>&1 & b=$!; sleep 6; grab w-two; timeout 3 wtype -M logo -k Left -m logo; sleep 2; grab w-half; timeout 3 wtype -M logo -k Down -m logo; sleep 2; grab w-quarter; timeout 3 wtype -M logo -k Up -m logo; timeout 3 wtype -M logo -k Up -m logo; sleep 2; grab w-max; timeout 3 wtype -M logo -k f -m logo; sleep 1; kill $a $b; stop ;;
setup|setup-small|setup-big|setup-hc|de-setup|de-setup-small|de-setup-small-big) reading; own setup; for i in 0 1 2 3 4 5; do app $part-$i 5 python3 -B $A/setup/setup.py --demo --step $i; done; kill $labwc ;;
login|login-small|login-big|login-hc|de-login|de-login-small|de-login-small-big) reading; own greeter; export LYCHEE_GREETER_PEOPLE="Anna"; app $part-one 5 python3 -B $A/greeter/greeter.py --demo; app $part-one-keys 5 python3 -B $A/greeter/greeter.py --demo --keys
  LYCHEE_GREETER_PEOPLE="Anna,Bob Jansen,Carla" app $part-three 5 python3 -B $A/greeter/greeter.py --demo; LYCHEE_GREETER_PEOPLE="Anna,Bob,Carla,Daan,Eva,Fatima,Gijs" app $part-many 5 python3 -B $A/greeter/greeter.py --demo; kill $labwc ;;
remove|de-remove|de-remove-small-big) reading; start; set_ $part users-remove; stop ;;      # removing someone: every button in sight
others|others-dark|others-hc|de-others-small-big)     # someone else is still logged in: the warnings before turning off
  reading; export LYCHEE_OTHERS="Bob Jansen"; case $part in *dark) echo dark > $HOME/.config/lychee/mode ;; esac; start; ipc power button; sleep 2; grab $part-window; key Escape; sleep 1
  sed -i 's|property string confirm: ""|property string confirm: "poweroff"|' $code/shell/QuickPower.qml; sleep 4; ipc quickpanel open; sleep 2; ipc quickpanel page power; sleep 2; grab $part-quick; stop ;;
installing|installing-dark|installing-hc|de-installing-small-big)     # Market is installing software: the warnings before turning off
  reading; case $part in *dark) echo dark > $HOME/.config/lychee/mode ;; esac; python3 -B $there/installing.py $code & i=$!; start; ipc power button; sleep 3; grab $part-window; key Escape; sleep 1
  sed -i 's|property string confirm: ""|property string confirm: "poweroff"|' $code/shell/QuickPower.qml; sleep 4; ipc quickpanel open; sleep 2; ipc quickpanel page power; sleep 3; grab $part-quick; kill $i; stop ;;
lock|lock-dark|lock-small|lock-big|lock-hc|de-lock|de-lock-small|de-lock-small-big) reading; echo '{"blank":0}' > $HOME/.config/lychee/lock.json; echo '{"lockScreen":true}' > $HOME/.config/lychee/notifications.json
  case $part in *dark) echo dark > $HOME/.config/lychee/mode ;; esac
  # with the button Switch person, but not in the dark one: there is only one person there
  printf 'pi:x:1000:1000:Anna:/:/bin/bash\n' > $HOME/people; [ $part = lock-dark ] || printf 'bob:x:1001:1001:Bob:/:/bin/bash\n' >> $HOME/people
  export LYCHEE_PASSWD=$HOME/people XDG_SEAT_PATH=/pretend XDG_SESSION_ID=pretend; start; ipc lock lock; sleep 5; grab $part; notify-send -a Market "Updates are ready" x; notify-send -a Drives "HOLIDAY is full" x; sleep 2; grab $part-notes
  ipc accessibility toggle keyboard; for p in $(pgrep -f "qs -p $code/shell/lock.qml"); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ && kill $p; done; sleep 6; grab $part-keys; stop ;;
all|all-dark|all-hc|all-big|all-small|all-small-big|de-all|de-all-small-big)      # every page of Settings; all2 is the second half
  case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac
  for p in overview appearance screens network vpn access firewall sound bluetooth printers users notifications; do set_ $part $p; done; stop ;;
all2|all2-dark|all2-hc|all2-big|all2-small|all2-small-big|de-all2|de-all2-small-big)
  case $part in *big) echo 1.5 > $HOME/.config/lychee/text-size ;; *hc) echo '{"highContrast": true}' > $HOME/.config/lychee/accessibility.json ;; esac
  start; case $part in *dark) ipc theme mode dark; sleep 4 ;; esac
  for p in input shortcuts accessibility region defaults power boot performance system about theme-editor; do set_ $part $p; done; stop ;;
esac
