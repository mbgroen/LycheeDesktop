#!/bin/sh
# Looks at the installer's own pages in Dutch, in a container on this Mac (Docker must run; the first
# time it downloads about 400 MB): the first page, its list of languages and a question of Calamares
# that only our translations have in Dutch. Pictures in shots/installer/. It installs nothing.
set -eu
here="$(cd "$(dirname "$0")/.." && pwd)"
image=lychee-installer-test
docker image inspect "$image" >/dev/null 2>&1 || docker build -q -t "$image" - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    calamares qt6-l10n-tools qt6-svg-plugins qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-templates \
    qml6-module-qtquick-window qml6-module-qtquick-layouts librsvg2-bin python3 xvfb xdotool imagemagick fonts-inter >/dev/null
DOCKER
mkdir -p "$here/shots/installer"
docker run --rm -v "$here:/src:ro" -v "$here/shots/installer:/out" "$image" sh -c '
    python3 -B /src/installer/look.py 0.0.0 /tmp/look
    mkdir -p /etc/calamares/branding /usr/share/lychee
    cp -R /src/installer/calamares/settings.conf /src/installer/calamares/modules /etc/calamares/
    cp -R /tmp/look/branding/lychee /etc/calamares/branding/
    cp -R /src/shell /usr/share/lychee/
    mkdir -p /etc/calamares/branding/lychee/lang
    for ts in /src/installer/i18n/*.ts; do
        /usr/lib/qt6/bin/lrelease -silent "$ts" -qm /etc/calamares/branding/lychee/lang/$(basename "$ts" .ts).qm
    done
    # Not the step of Lychee itself: it lies on the stick
    mkdir -p /usr/lib/calamares/modules && cp -R /src/installer/live/usr/lib/calamares/modules/lychee /usr/lib/calamares/modules/
    Xvfb :1 -screen 0 1000x700x24 >/dev/null 2>&1 & sleep 1
    export DISPLAY=:1 LANG=C.UTF-8 XDG_RUNTIME_DIR=/tmp
    shot() { sleep 2; import -window root /out/$1.png; }
    click() { xdotool mousemove $1 $2 click 1; }
    start() { calamares -d > /tmp/log 2>&1 & sleep 8; }
    # The container has no disk to install on, and nothing may be installed: after the first page
    # only a step that waits, so the pictures of "installing" can be seen
    sed -i "s/required: \[.*\]/required: [ ]/; s/check: \[.*\]/check: [ ram ]/" /etc/calamares/modules/welcomeq.conf
    printf "%s\n" "---" "dontChroot: true" "timeout: 60" "script: [ sleep 40 ]" > /etc/calamares/modules/shellprocess.conf
    sed -i "/^sequence:/,/^branding:/c\sequence:\n- show:\n  - welcomeq\n- exec:\n  - shellprocess\n- show:\n  - finished\nbranding: lychee" /etc/calamares/settings.conf
    start
    shot 1-english
    click 585 540; shot 2-languages
    xdotool key Escape
    # Dutch is six below English in the list
    click 585 540; sleep 1; xdotool key ${KEYS:-Down Down Down Down Down Down Return}; shot 3-dutch
    click 953 608; shot 4-cancel
    xdotool key Escape; sleep 1
    click 861 608; shot 5-next
    xdotool key Return; sleep 6; shot 6-installing
    cp /tmp/log /out/calamares.log
' 
ls "$here/shots/installer"
