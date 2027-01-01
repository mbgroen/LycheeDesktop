#!/usr/bin/env bash
# Tests the apps from Flathub in Market (apps/market/flathub.py and the queue) with the real Flatpak, in a container
# on this Mac (Docker must run, no password). bubblewrap, which closes the apps off, needs a little more there than
# a container normally may: only this one gets that, and it is thrown away.
#
#   tools/flathub-test.sh          a small signed Flathub of its own: turning it on, installing, updating, removing,
#                                  a full disk, no internet, an app that is not for arm64, a wrong signature (20 seconds)
#   tools/flathub-test.sh real     the real Flathub with one small app (some 500 MB to download: minutes)
#   tools/flathub-test.sh window   the window of Market with a pretend Flathub, light and dark, off-screen (half a
#                                  minute; ON=docker after tools/docker.sh start); pictures in shots/flathub/
#   LOOK_LANGUAGE=de … window         only pictures, in that language
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ "${1:-}" = window ]; then
    [ "${ON:-}" = docker ] || { echo "only with ON=docker"; exit 1; }
    there="$(pi 'mktemp -d /tmp/lychee-flathub.XXXXXX')"; trap 'pi "rm -rf $there"' EXIT
    pi "mkdir -p $there/tools"
    for d in apps themes branding shell tools/flathub tools/market-safe; do rsync -az --exclude __pycache__ -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR/$d/" "$PI:$there/$d/"; done
    parts=(); bad=0
    for look in light dark; do
        pi "export HOME=$there/$look XDG_RUNTIME_DIR=$there/$look/rt MARKET=$there/apps/market LYCHEE_TEST=1 LYCHEE_FLATHUB_PROGRAM=$there/tools/flathub/pretend QT_QPA_PLATFORM=offscreen LANG=en_GB.UTF-8 LANGUAGE=${LOOK_LANGUAGE:-en}
            mkdir -p \$XDG_RUNTIME_DIR $there/shots; chmod 700 \$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY XDG_DATA_HOME LYCHEE_DIR
            export PATH=$there/tools/flathub/bin:$there/tools/market-safe/bin:\$PATH PYTHONPATH=$there/tools/market-safe
            timeout 100 dbus-run-session -- python3 -B $there/tools/flathub/window.py $there $look $there/shots </dev/null 2>&1 | grep -v 'Spi\|startTimer\|dbus-daemon' | sed 's/^/$look: /'; exit \${PIPESTATUS[0]}" &
        parts+=($!)
    done
    for part in "${parts[@]}"; do wait "$part" || bad=1; done
    mkdir -p "$REPO_DIR/shots/flathub"; rsync -az -e "ssh ${SSH_OPTS[*]}" "$PI:$there/shots/" "$REPO_DIR/shots/flathub/"
    exit $bad
fi
docker build -q -t lychee-flathub-test - >/dev/null <<'DOCKER'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 python3-gi flatpak gir1.2-flatpak-1.0 ostree gnupg dbus ca-certificates desktop-file-utils hicolor-icon-theme librsvg2-common >/dev/null \
 && useradd -m pi
DOCKER
part="${1:-own}"
docker run --rm --init --security-opt seccomp=unconfined --security-opt systempaths=unconfined --tmpfs /small:size=530m,mode=1777 \
    -v "$REPO_DIR/apps:/code/apps:ro" -v "$REPO_DIR/session:/code/session:ro" -v "$TOOLS_DIR/flathub:/test:ro" -v "$TOOLS_DIR/market-safe:/safe:ro" \
    -e PYTHONPATH=/safe -e LYCHEE_TEST=1 -e LANG=C.UTF-8 -e LANGUAGE=en lychee-flathub-test sh -c '
    mkdir -p /run/dbus && dbus-daemon --system --fork    # Flatpak asks it whether parental controls are on
    exec setpriv --reuid pi --regid pi --init-groups env HOME=/home/pi dbus-run-session -- python3 -B "$0" 2>&1' "/test/$part.py" | grep -v ^dbus-daemon
