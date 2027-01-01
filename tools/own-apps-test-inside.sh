#!/bin/sh
# The part of tools/own-apps-test.sh that runs in the container. Do not run it by itself.
set -u
[ -e /.dockerenv ] || [ "$1" = prepare ] || { echo "FAIL  this is not a container"; exit 3; }
export DEBIAN_FRONTEND=noninteractive LC_ALL=C
OWN="lychee-music lychee-photos lychee-camera lychee-pilab lychee-assistant"
H=/usr/libexec/lychee
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; }
is() { [ "$(dpkg-query -W -f '${db:Status-Status}' "$1" 2>/dev/null)" = installed ]; }
version() { dpkg-query -W -f '${Version}' "$1" 2>/dev/null | cut -d'~' -f1; }
folder() { grep -l "^Package: $1\$" /src/new/packaging/app-*.control.in | sed 's|.*/app-||; s/\.control\.in//'; }
offer() {   # offer <old|new|newer>: what the package source has now
    rm -f /etc/apt/sources.list.d/* /etc/apt/sources.list
    echo "deb [trusted=yes] file:/repo/$1 ./" > /etc/apt/sources.list.d/test.list
    apt-get update -qq 2>/dev/null
}
start() {   # start from the new version with all our apps
    offer new; $H/lychee-packages upgrade >/dev/null
    is lychee-goose && [ -z "$(whole $OWN)" ] || { no "the test did not start with every app"; exit 1; }
}
stub() {   # stub <folder> <package> <version> [more control lines]
    mkdir -p /tmp/stub/DEBIAN
    printf 'Package: %s\nVersion: %s\nArchitecture: all\nMaintainer: Test <test@localhost>\nDescription: empty\n%s' "$2" "$3" "${4:-}" > /tmp/stub/DEBIAN/control
    dpkg-deb -Znone -b /tmp/stub "$1/$2_$3_all.deb" >/dev/null
}

case "$1" in
prepare)
    set -e
    mkdir -p /repo/old /repo/new /repo/newer /repo/32-bit /image
    sh /src/old/packaging/build.sh "$(cat /src/old/packaging/VERSION)~202601010000.aaaaaaa" /repo/old
    sh /src/new/packaging/build.sh "$(cat /src/new/packaging/VERSION)~202601020000.bbbbbbb" /repo/new
    # The same commit, built apart for the image
    cp -R /src/new /src/again; sh /src/again/packaging/build.sh "$(cat /src/new/packaging/VERSION)~202601020000.bbbbbbb" /image
    sh /src/new/packaging/build.sh 99.0.0~202601030000.ccccccc /repo/newer
    # Empty packages for everything else they name, unless the container has it
    for d in old new newer; do
        for deb in /repo/$d/*.deb; do for f in Depends Recommends Suggests; do dpkg-deb -f "$deb" $f; done; done
    done | tr ',|' '\n\n' | sed 's/(.*//; s/ //g' | grep -v '^lychee-\|^$' | sort -u > /tmp/names
    mkdir /tmp/stubs
    stub /tmp/stubs engine-library 99
    for name in $(cat /tmp/names); do is "$name" || stub /tmp/stubs "$name" 99; done
    for d in old new newer 32-bit; do cp /tmp/stubs/*.deb /repo/$d/; done
    cp /repo/new/lychee-*.deb /repo/32-bit/
    for d in old new newer; do stub /repo/$d lychee-goose 1.0-1 'Depends: engine-library
'; done
    rm -f /tmp/stub/DEBIAN/control; sh /src/new/packaging/goose.sh empty /tmp/goose >/dev/null     # what a 32-bit system gets; here for every processor
    dpkg-deb -R /tmp/goose/*.deb /tmp/goose/tree; sed -i 's/armhf/all/' /tmp/goose/tree/DEBIAN/control; dpkg-deb -Znone -b /tmp/goose/tree /repo/32-bit/lychee-goose_1_all.deb >/dev/null
    for d in old new newer 32-bit; do (cd /repo/$d && dpkg-scanpackages . 2>/dev/null > Packages); done
    # The disk of a container is an overlay, and there lychee-packages rightly refuses to change anything
    printf '#!/bin/sh\necho ext4\n' > /usr/local/bin/findmnt; chmod 755 /usr/local/bin/findmnt
    offer old
    apt-get install -y -qq lychee-desktop >/dev/null 2>&1
    is lychee-pi && is lychee-apps && is vlc && [ -d /usr/share/lychee/apps/pilab ]
    exit ;;
esac

update() {   # update <way>
    case "$1" in
        market) $H/lychee-packages upgrade ;;
        market-one) $H/lychee-packages update lychee-desktop ;;
        apt-upgrade) apt -y upgrade ;;
        apt-get-upgrade) apt-get -y upgrade ;;
        full-upgrade) apt -y full-upgrade ;;
    esac
}
whole() {   # every app of ours is there, with its files, of its own package
    bad=""
    for p in "$@"; do
        a="$(folder "$p")"
        is "$p" || bad="$bad $p"
        [ -d "/usr/share/lychee/apps/$a/qml" ] && [ -f "/usr/share/applications/lychee-$a.desktop" ] || bad="$bad files-of-$p"
        dpkg -S "/usr/share/lychee/apps/$a/i18n/nl.json" 2>/dev/null | grep -q "^$p: " || bad="$bad owner-of-$p"
    done
    echo "$bad"
}
unused() { apt-get -s autoremove | sed -n 's/^Remv \([^ ]*\).*/\1/p' | tr '\n' ' '; }

new="$(cat /src/new/packaging/VERSION)"
case "$1" in
market|market-one|apt-upgrade|full-upgrade)
    offer new; update "$1"
    [ "$(version lychee-desktop)" = "$new" ] && ok "updates to $new" || no "stays at $(version lychee-desktop)"
    bad="$(whole $OWN)"; [ -z "$bad" ] && ok "every app is there" || no "missing:$bad"
    is lychee-goose && ok "Pit Crew has its engine" || no "no engine for Pit Crew"
    [ -z "$(dpkg --audit)" ] && ok "dpkg finds nothing wrong" || no "$(dpkg --audit)"
    left="$(unused)"; [ -z "$left" ] && ok "autoremove takes nothing" || no "autoremove takes: $left" ;;
apt-get-upgrade)      # never installs new packages: an app may not disappear without a word
    offer new; update "$1"
    lost=""; for a in music photos camera pilab assistant; do [ -d "/usr/share/lychee/apps/$a" ] || lost="$lost $a"; done
    [ -z "$lost" ] && ok "no app is lost (Lychee Desktop $(version lychee-desktop))" || no "lost:$lost" ;;
32-bit)               # there goose is an empty package
    offer 32-bit; update market
    [ "$(version lychee-desktop)" = "$new" ] && ok "updates" || no "stays at $(version lychee-desktop)"
    bad="$(whole lychee-music lychee-photos lychee-camera lychee-pilab)"; [ -z "$bad" ] && ok "the other apps are there" || no "missing:$bad"
    [ ! -e "$(sed -n s/^TryExec=//p /usr/share/applications/lychee-assistant.desktop)" ] && ok "Pit Crew is not in the menu" || no "Pit Crew in the menu without its engine" ;;
removed-*)
    start
    $H/lychee-packages remove --tidy lychee-photos; $H/lychee-packages remove --tidy lychee-assistant; $H/lychee-packages remove vlc
    offer newer; update "${1#removed-}"
    [ "$(version lychee-desktop)" = 99.0.0 ] && ok "updates" || no "stays at $(version lychee-desktop)"
    back=""; for p in lychee-photos lychee-assistant lychee-goose vlc; do is "$p" && back="$back $p"; done
    [ -z "$back" ] && ok "what was removed stays away" || no "came back:$back"
    bad="$(whole lychee-music lychee-camera lychee-pilab)"; [ -z "$bad" ] && [ "$(version lychee-music)" = 99.0.0 ] && ok "the others are updated" || no "missing:$bad, Music $(version lychee-music)" ;;
remove)
    start
    apt-get install -y -qq --no-install-recommends lychee-desktop >/dev/null
    for p in $OWN; do
        a="$(folder "$p")"
        $H/lychee-packages remove --tidy "$p" >/dev/null || no "$p: not removed"
        ! is "$p" && [ ! -e "/usr/share/lychee/apps/$a" ] && [ ! -e "/usr/share/applications/lychee-$a.desktop" ] && ok "$p is gone completely" || no "$p left something"
        for keep in lychee-desktop lychee-pi lychee-apps vlc nemo; do is $keep || no "$p takes $keep along"; done
    done
    is lychee-goose || is engine-library && no "the engine stays behind" || ok "the engine of Pit Crew went along"
    is python3-mutagen && no "python3-mutagen stays behind" || ok "what only they needed went along"
    [ -x $H/lychee-interface ] && ok "the switches of the interfaces stay" || no "lychee-interface is gone"
    $H/lychee-packages remove --tidy lychee-pi >/dev/null 2>&1 && no "lychee-pi can be removed" || ok "Lychee Desktop itself is refused"
    $H/lychee-packages install lychee-music lychee-assistant >/dev/null
    bad="$(whole lychee-music lychee-assistant)"; [ -z "$bad" ] && is lychee-goose && ok "they come back when asked" || no "do not come back:$bad" ;;
image)                # an image and the package repository of the same release
    start
    rm -f /var/cache/apt/archives/*.deb
    dpkg -i /image/lychee-*.deb >/dev/null 2>&1; is lychee-desktop || no "the packages of the image do not install"
    offer new
    again="$(apt-get -s upgrade | grep -c '^Inst lychee-')"; [ "$again" = 0 ] && ok "a fresh image has nothing of ours to update" || no "updates $again packages to the same version"
    $H/lychee-packages remove --tidy lychee-photos >/dev/null; $H/lychee-packages remove --tidy lychee-pilab >/dev/null
    ! is lychee-photos && ! is lychee-pilab || no "not removed"
    $H/lychee-packages install lychee-photos lychee-pilab >/dev/null 2>&1
    bad="$(whole $OWN)"; [ -z "$bad" ] && ok "a removed app comes back from the package repository" || no "does not come back:$bad" ;;
setup)
    start
    rm -rf /repo /etc/apt/sources.list.d/*      # no internet, no packages anywhere
    [ -z "$(awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/' /etc/passwd)" ] || no "the container has a person"
    $H/lychee-setup remove-apps lychee-assistant lychee-photos vlc chromium rpi-chromium-mods >/dev/null && ok "removes without internet" || no "does not remove"
    left=""; for p in lychee-assistant lychee-goose lychee-photos vlc chromium rpi-chromium-mods; do is $p && left="$left $p"; done
    [ -z "$left" ] && ok "they are gone" || no "still there:$left"
    bad="$(whole lychee-music lychee-camera lychee-pilab)"; [ -z "$bad" ] && is geany && is lychee-desktop && ok "the others stay" || no "missing:$bad"
    $H/lychee-setup remove-apps vlc >/dev/null && ok "again is no problem" || no "fails the second time"
    $H/lychee-setup remove-apps nemo >/dev/null 2>&1 && no "removes Files" || ok "refuses what is not on the list"
    $H/lychee-setup remove-apps --help >/dev/null 2>&1 && no "takes options" || ok "refuses options"
    useradd -m -s /bin/bash anna
    $H/lychee-setup remove-apps geany >/dev/null 2>&1 && no "works after Setup" || ok "refuses once somebody can log in" ;;
pictures)
    start
    printf '[Desktop Entry]\nType=Application\nName=Chromium\nExec=true %%U\nMimeType=text/html;\n' > /usr/share/applications/chromium.desktop
    update-desktop-database >/dev/null 2>&1 || true
    export XDG_CURRENT_DESKTOP="$(grep -rhoE 'XDG_CURRENT_DESKTOP=[A-Za-z:]*' $H/../../bin/lychee-session /usr/bin/lychee-session 2>/dev/null | head -1 | cut -d= -f2)"
    opens() { gio mime "$1" | sed -n 's/^Default application.*: //p'; }
    [ "$(opens image/jpeg)" = lychee-photos.desktop ] && ok "Photos opens a picture" || no "opens a picture: $(gio mime image/jpeg)"
    $H/lychee-packages remove --tidy lychee-photos >/dev/null
    [ "$(opens image/jpeg)" = chromium.desktop ] && ok "without Photos the browser does" || no "without Photos: $(gio mime image/jpeg)" ;;
esac
