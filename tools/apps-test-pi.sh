#!/bin/sh
# The part of tools/apps-test.sh that runs on the Pi, with the packages in
# ~/lychee-build/out. Do not run it by itself.
set -eu
export LC_ALL=C
out="$HOME/lychee-build/out"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
chmod 755 "$W"
mkdir -p "$W/repo" "$W/lists/partial" "$W/cache/archives/partial" "$W/sources.d"
cp "$out"/*.deb "$W/repo/"
desktop="$(ls "$out"/lychee-desktop_*.deb)"
pi="$(ls "$out"/lychee-pi_*.deb)"
apps="$(ls "$out"/lychee-apps_*.deb)"
# Our own apps, each a package of its own since 3.27.0 (tools/own-apps-test.sh tests removing them)
OWN="lychee-music lychee-photos lychee-camera lychee-pilab lychee-assistant"
own="$(for p in $OWN; do ls "$out/${p}"_*.deb; done)"
# A little package source with the new packages
for deb in "$W"/repo/*.deb; do
    dpkg-deb -f "$deb"
    echo "Filename: ./$(basename "$deb")"
    echo "Size: $(stat -c %s "$deb")"
    echo "SHA256: $(sha256sum "$deb" | cut -d' ' -f1)"
    echo
done > "$W/repo/Packages"
BASIC="chromium rpi-chromium-mods mousepad vlc geany"
# What lychee-desktop brought itself before lychee-pi (1.6.0) was there
PI="rpd-common pixtrix-theme pixtrix-icons rpd-wallpaper rpd-wallpaper-trixie bluez-firmware raspi-config-core raspi-utils-core python3-lgpio rpi-connect pi-bluetooth rpicam-apps-core pciutils python3-smbus2 python3-gpiozero"
failed=0
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; failed=1; }

if [ "${1:-}" = real ]; then
    list=/etc/apt/sources.list.d/zz-lychee-test.list
    trap 'sudo rm -f "$list"; sudo apt-get update -qq || true; rm -rf "$W"' EXIT
    echo "deb [trusted=yes] file:$W/repo ./" | sudo tee "$list" >/dev/null
    sudo apt-get update -qq
    # Market's "update" of one package
    sudo /usr/libexec/lychee/lychee-packages update lychee-desktop >/dev/null
    for p in lychee-desktop lychee-pi lychee-apps $OWN $BASIC $PI; do
        state="$(dpkg-query -W -f '${db:Status-Status}' "$p" 2>/dev/null || true)"
        [ "$state" = installed ] && ok "$p installed $(dpkg-query -W -f '${Version}' "$p")" || no "$p is not installed"
    done
    gone="$(apt-get -s autoremove | grep '^Remv' || true)"
    for p in lychee-pi $BASIC $PI; do
        echo "$gone" | grep -q "^Remv $p " && no "autoremove would remove $p" || ok "autoremove keeps $p"
    done
    sim="$(apt-get -s remove vlc)"
    echo "$sim" | grep -q "^Remv lychee-apps " && no "removing VLC takes lychee-apps along" || ok "removing VLC keeps lychee-apps"
    for h in lychee-boot lychee-bootconfig lychee-copy lychee-interface lychee-backup; do
        [ -x "/usr/libexec/lychee/$h" ] && ok "$h is there" || no "$h is gone"
    done
    # A sudo rule of each package, with a value the helper itself refuses (-k: as if
    # no password was given just now)
    for rule in "lychee-bootconfig overlay nothing on" "lychee-backup drive /dev/nothing"; do
        # shellcheck disable=SC2086   # a command with its arguments
        answer="$(sudo -k -n /usr/libexec/lychee/$rule 2>&1 || true)"
        case "$answer" in ""|*password*|*"not found"*) no "$rule: $answer" ;; *) ok "no password for ${rule%% *}" ;; esac
    done
    exit "$failed"
fi

# Dry runs: apt with its own lists, and a copy of what is installed. Every part has
# its own folder with a state ($S), so the parts run at the same time.
cp /etc/apt/sources.list.d/*.sources /etc/apt/sources.list.d/*.list "$W/sources.d/" 2>/dev/null || true
echo "deb [trusted=yes] file:$W/repo ./" > "$W/sources.d/zz-lychee-test.list"
S="$W/now"
state() {   # state <name>: a new folder with what the Pi has now
    S="$W/$1"
    mkdir -p "$S/cache/archives/partial"
    cp /var/lib/dpkg/status "$S/status"
    cp /var/lib/apt/extended_states "$S/extended"
}
sim() {   # sim <apt|apt-get> <arguments>
    tool="$1"; shift
    "$tool" -o Dir::State::Lists="$W/lists" -o Dir::State::status="$S/status" \
        -o Dir::State::extended_states="$S/extended" -o Dir::Cache="$S/cache" \
        -o Dir::Etc::sourcelist=/dev/null -o Dir::Etc::sourceparts="$W/sources.d" \
        -o Debug::NoLocking=1 -o APT::Sandbox::User="$(id -un)" "$@" 2>/dev/null
}
state now
sim apt-get update -qq
# The newest version people can have now (from a source: the Pi itself may have a newer one),
# and the newest one from before lychee-pi, as long as the source still has it
versions="$(sim apt-cache madison lychee-desktop | awk -F'|' '/Packages/ { gsub(/ /, "", $2); print $2 }' | grep -vxF "$(dpkg-deb -f "$desktop" Version)" | sort -V)"
published="$(echo "$versions" | tail -1)"
before="$(for v in $versions; do dpkg --compare-versions "$v" lt 1.6.0~~ && echo "$v"; done | tail -1)"
download() { (cd "$W" && sim apt-get download "$1=$2" >/dev/null && ls "$W/$1"_"$2"_*.deb); }
old="$(download lychee-desktop "$published")"
oldpi="$(download lychee-pi "$published")" || oldpi=""
oldown="$(for p in $OWN; do download "$p" "$published" || true; done)"    # packages of their own since 3.27.0
[ -z "$before" ] || beforedeb="$(download lychee-desktop "$before")"

# Changes the state: put <with> in place of the Lychee packages that are there
packages() {   # packages <deb…>; NOSUGGESTS=1 leaves out Suggests
    python3 - "$S" "$@" <<'PY'
import os, re, subprocess, sys
state, debs = sys.argv[1], sys.argv[2:]
entries = [e for e in open(state + "/status").read().strip().split("\n\n")
           if not re.match(r"Package: lychee-(desktop|pi|apps|music|photos|camera|pilab|assistant)\n", e)]
marks = [e for e in open(state + "/extended").read().strip().split("\n\n")
         if not re.match(r"Package: lychee-(desktop|pi|apps|music|photos|camera|pilab|assistant)\n", e)]
for deb in debs:
    control = subprocess.check_output(["dpkg-deb", "-f", deb], text=True).strip()
    if os.environ.get("NOSUGGESTS"):
        control = re.sub(r"\nSuggests:.*(\n .*)*", "", control)
        # another version (everywhere), or apt takes the Suggests from the test source again
        version = re.search(r"\nVersion: (.*)", control).group(1)
        control = control.replace(version, version + ".none")
    entries.append(control.replace("\n", "\nStatus: install ok installed\n", 1))
    name = re.match(r"Package: (\S+)", control).group(1)
    if name != "lychee-desktop":
        marks.append(f"Package: {name}\nArchitecture: arm64\nAuto-Installed: 1")
open(state + "/status", "w").write("\n\n".join(entries) + "\n\n")
open(state + "/extended", "w").write("\n\n".join(marks) + "\n\n")
PY
}

# What a new Lychee Desktop needs and is not there yet (Nemo, before 2.0.0-rc.8) comes into the
# state too, as after a real update
bring() {   # bring [package…]: what these need, otherwise the new Lychee Desktop with all our own apps
    [ $# -gt 0 ] || set -- lychee-desktop lychee-pi $OWN
    new="$(sim apt-get -s install "$@" | awk '$1 == "Inst" && $3 !~ /^\[/ && $2 !~ /^lychee-/ { print $2 }')"
    : > "$S/marks"    # nothing to bring where Nemo is installed
    for p in $new; do
        sim apt-cache show --no-all-versions "$p" | sed '/^Package:/a Status: install ok installed'; echo
        printf 'Package: %s\nArchitecture: arm64\nAuto-Installed: 1\n\n' "${p%%:*}" >> "$S/marks"
    done > "$S/brought"
    cat "$S/brought" >> "$S/status"; cat "$S/marks" >> "$S/extended"
}

# Our own apps that an update has to bring: the ones that are there, since one that someone removed
# stays away; all of them when none is there yet (an update from before 3.27.0)
expected() {
    there="$(for p in $OWN; do grep -A2 "^Package: $p$" "$S/status" | grep -q "^Status: install ok installed" && echo "$p"; done)"
    echo ${there:-$OWN}
}
# Every way to update brings lychee-pi and removes nothing
way() {   # way <from> <what> <apt command…>
    from="$1"; what="$2"; shift 2
    plan="$(sim "$@")" || { no "$from, $what: apt fails"; return; }
    if ! echo "$plan" | grep -q "^Inst lychee-desktop "; then no "$from, $what: does not update Lychee Desktop"
    elif ! echo "$plan" | grep -q "^Inst lychee-pi "; then no "$from, $what: does not bring lychee-pi"
    elif ! dpkg-query -W nemo >/dev/null 2>&1 && ! echo "$plan" | grep -q "^Inst nemo "; then no "$from, $what: does not bring Files (Nemo)"
    elif ! dpkg-query -W gnome-disk-utility >/dev/null 2>&1 && echo "$plan" | grep -q "^Inst gnome-disk-utility "; then no "$from, $what: brings GNOME Disks along"
    elif [ -n "$(for p in $(expected); do echo "$plan" | grep -q "^Inst $p " || echo "$p"; done)" ]; then no "$from, $what: does not bring all our own apps"
    elif echo "$plan" | grep -q "^Remv "; then no "$from, $what: removes $(echo "$plan" | sed -n 's/^Remv \([^ ]*\).*/\1/p' | tr '\n' ' ')"
    else ok "$from, $what: brings lychee-pi, Files and our own apps, removes nothing"; fi
}
updates() {   # updates <from>
    way "$1" "apt upgrade" apt -s upgrade
    way "$1" "apt full-upgrade" apt -s full-upgrade
    way "$1" "Market, everything, and automatic updates" apt-get -s upgrade --with-new-pkgs
    way "$1" "Market, only Lychee Desktop" apt-get -s install --only-upgrade lychee-desktop
    way "$1" "apt-get dist-upgrade" apt-get -s dist-upgrade
    # This one never installs a new package, so Lychee Desktop has to wait as a whole
    plan="$(sim apt-get -s upgrade)"
    if echo "$plan" | grep -q "^Remv "; then no "$1, apt-get upgrade: something removed"
    elif echo "$plan" | grep -q "^Inst lychee-desktop "; then
        echo "$plan" | grep -q "^Inst lychee-pi " && ok "$1, apt-get upgrade: updates both, nothing is lost" || no "$1, apt-get upgrade: Lychee Desktop without lychee-pi"
    else ok "$1, apt-get upgrade: Lychee Desktop waits, nothing is lost"; fi
}
from_now() { state from-now; updates "this Pi"; }
from_published() {
    state from-published
    # what its own apps need, also when one of them is not on this Pi
    [ -z "$oldown" ] || bring $(for p in lychee-desktop lychee-pi $OWN; do echo "$p=$published"; done)
    packages "$old" ${oldpi:+"$oldpi"} $oldown
    updates "$(echo "$published" | cut -d~ -f1)"
}
from_before() {
    [ -n "$before" ] || { ok "(no version from before lychee-pi in the source any more: not tested)"; return; }
    state from-before; packages "$beforedeb"; updates "$(echo "$before" | cut -d~ -f1)"
}

# After the upgrade: with lychee-apps, and without it (someone removed it)
removed() {
    plan="$(sim apt-get -s autoremove)" || { echo apt-failed; return; }
    echo "$plan" | sed -n 's/^Remv \([^ ]*\).*/\1/p'
}
after() {
    for how in with without; do
        state "after-$how"; bring
        if [ $how = with ]; then packages "$desktop" "$pi" "$apps" $own; else packages "$desktop" "$pi" $own; fi
        gone="$(removed)"
        lost=""
        for p in apt-failed lychee-pi nemo nemo-fileroller cinnamon-l10n $OWN $BASIC $PI; do echo "$gone" | grep -qx "$p" && lost="$lost $p"; done
        [ -z "$lost" ] && ok "autoremove keeps the basic apps and the Pi's packages, $how lychee-apps" \
            || no "autoremove $how lychee-apps removes:$lost"
    done
    state after-remove; bring
    packages "$desktop" "$pi" "$apps" $own
    takes() { plan="$(sim apt-get -s remove "$1")" && echo "$plan" | grep -q "^Remv $1 " && echo "$plan" | grep -q "^Remv $2"; }
    keeps() { plan="$(sim apt-get -s remove "$1")" && echo "$plan" | grep -q "^Remv $1 " && ! echo "$plan" | grep -q "^Remv $2"; }
    keeps vlc lychee- && ok "removing VLC keeps Lychee" || no "removing VLC takes Lychee along, or fails"
    keeps rpi-connect lychee- && ok "removing Raspberry Pi Connect keeps Lychee" || no "removing Raspberry Pi Connect takes Lychee along, or fails"
    plan="$(sim apt-get -s install gnome-disk-utility)" && echo "$plan" | grep -q "^Inst gnome-disk-utility " && ! echo "$plan" | grep -q "^Remv" \
        && ok "GNOME Disks can still be installed by name" || no "GNOME Disks cannot be installed by name"
    # Market refuses what would take lychee-desktop along
    takes lychee-pi "lychee-desktop " && ok "Lychee Desktop does not stay behind without lychee-pi" || no "lychee-pi can go alone"
}
checks_can_fail() {
    state none; bring
    NOSUGGESTS=1 packages "$desktop" "$pi"
    gone="$(removed)"
    echo "$gone" | grep -qx mousepad && ok "(the check can fail: without Suggests, Mousepad would go)" \
        || no "without Suggests nothing is removed: the check of autoremove proves nothing"
}

# A new Pi: nothing installed yet
fresh() {
    state fresh
    : > "$S/status"; : > "$S/extended"
    new="$(sim apt-get -s install lychee-desktop | sed -n 's/^Inst \([^ ]*\).*/\1/p')"
    missing=""
    for p in lychee-pi lychee-apps $OWN $BASIC $PI nemo nemo-fileroller cinnamon-l10n lxterminal; do
        echo "$new" | grep -qx "$p" || missing="$missing $p"
    done
    echo "$new" | grep -qx gnome-disk-utility && no "a new install brings GNOME Disks along" || ok "a new install leaves out GNOME Disks"
    echo "$new" | grep -qx yelp && no "a new install brings the help of GNOME along" || ok "a new install leaves out the help of GNOME"
    echo "$new" | grep -qx inxi && no "a new install brings inxi along" || ok "a new install leaves out inxi"
    echo "$new" | grep -Eqx "gnome-control-center|gnome-online-accounts-gtk|evolution-ews-core" && no "a new install brings the settings of GNOME or Exchange along" || ok "a new install leaves out the settings of GNOME and Exchange"
    echo "$new" | grep -qx gnome-online-accounts && ok "a new install brings GNOME Online Accounts" || no "a new install does not bring GNOME Online Accounts"
    [ -z "$missing" ] && ok "a new install brings lychee-pi, Files, the basic apps and the Pi's packages" || no "a new install does not bring:$missing"
}

# The files really move from the one package to the other: dpkg itself, in a folder of
# its own, with copies of the packages without their scripts
bare() {   # bare <deb> <new deb>
    dpkg-deb -R "$1" "$2.d"
    rm -f "$2.d"/DEBIAN/preinst "$2.d"/DEBIAN/postinst "$2.d"/DEBIAN/postrm
    dpkg-deb --root-owner-group -Znone -b "$2.d" "$2" >/dev/null
}
files() {
    [ -n "$before" ] || { ok "(files moving to lychee-pi: not tested, no old version)"; return; }
    F="$W/files"; mkdir "$F"
    bare "$beforedeb" "$F/old.deb"; bare "$desktop" "$F/desktop.deb"; bare "$pi" "$F/pi.deb"
    for order in "desktop pi" "pi desktop"; do
        R="$F/root"; rm -rf "$R"; mkdir -p "$R/var/lib/dpkg/info" "$R/var/lib/dpkg/updates"; : > "$R/var/lib/dpkg/status"
        dpkg_in() { unshare -r env PATH="$PATH:/usr/sbin:/sbin" dpkg --root="$R" --log=/dev/null --force-depends --force-breaks --force-confdef --force-confold "$@" >"$F/log" 2>&1; }
        dpkg_in -i "$F/old.deb" || { no "files: the old package does not install: $(tail -1 "$F/log")"; return; }
        for one in $order; do
            dpkg_in --unpack "$F/$one.deb" || { no "files, $order: $one does not unpack: $(grep -m1 error -A1 "$F/log" | tr '\n' ' ')"; return; }
        done
        dpkg_in --configure -a || { no "files, $order: $(tail -1 "$F/log")"; return; }
        bad=""
        for f in $(dpkg-deb -c "$pi" | awk '{print $6}' | grep -v '/$' | sed 's|^\.||'); do
            [ -e "$R$f" ] || bad="$bad $f(gone)"
            dpkg --root="$R" -S "$f" 2>/dev/null | grep -q "^lychee-pi: " || bad="$bad $f(owner)"
        done
        for f in "$F/old.deb.d"/usr/libexec/lychee/*; do [ -e "$R/usr/libexec/lychee/$(basename "$f")" ] || bad="$bad $(basename "$f")(gone)"; done
        cmp -s "$F/desktop.deb.d/etc/sudoers.d/lychee-desktop" "$R/etc/sudoers.d/lychee-desktop" || bad="$bad sudoers"
        [ -z "$bad" ] && ok "files move to lychee-pi, unpacked in the order: $order" || no "files, $order:$bad"
    done
}

parts="from_now from_published from_before after checks_can_fail fresh files"
for part in $parts; do ($part) > "$W/$part.txt" 2>&1 & done
wait
for part in $parts; do
    cat "$W/$part.txt"
    grep -qE "^(ok|FAIL) " "$W/$part.txt" || { echo "FAIL  $part gave no result"; failed=1; }
done
! grep -q "^FAIL" "$W"/*.txt || failed=1
exit "$failed"
