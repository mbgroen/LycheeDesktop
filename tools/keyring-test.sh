#!/usr/bin/env bash
# Tests that Mail (Geary) starts at someone's first login, when the keyring has
# just been made, and at a later one, with the service set as in
# session/lychee-keyring.conf. "debian" is Debian's own setting at a first login:
# there Mail stops; when it no longer does, the setting can go. On the test Pi,
# off-screen: headless labwc, and a D-Bus session, HOME, runtime folder, keyring
# and password ("test") of its own, so the real keyring is never touched.
#
#   tools/keyring-test.sh
set -euo pipefail
. "$(dirname "$0")/lib.sh"

there="$(pi 'mktemp -d /tmp/lychee-keyring.XXXXXX')"
pi "cat > $there/lychee.conf" < "$REPO_DIR/session/lychee-keyring.conf"
pi "cat > $there/inner.sh" <<'INNER'
login() {   # as systemd starts the service, and PAM then gives it the password
    gnome-keyring-daemon --foreground --components="$parts" --control-directory="$control" >/dev/null 2>&1 &
    keyring=$!; sleep 1.5
    printf test | GNOME_KEYRING_CONTROL="$control" timeout 5 \
        gnome-keyring-daemon --unlock --control-directory="$control" >/dev/null 2>&1; sleep 1
}
control="$XDG_RUNTIME_DIR/keyring"
login
[ "$when" = first ] || { kill $keyring; sleep 1; login; }
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman labwc >/dev/null 2>&1 &
labwc=$!
for i in $(seq 30); do d=$(ls "$XDG_RUNTIME_DIR" | grep -m1 "^wayland-[0-9]*$"); [ -n "$d" ] && break; sleep 0.2; done
export WAYLAND_DISPLAY=$d
timeout 10 geary > "$there/$name.log" 2>&1; echo $? > "$there/$name.exit"
kill $keyring $labwc
INNER
pi "there=$there bash -s" <<'OUTER'
unit=/usr/lib/systemd/user/gnome-keyring-daemon.service
setting() { sed -n 's/^ExecStart=.*--components="\{0,1\}\([a-z0-9,]*\).*/\1/p' "$1"; }
ours=$(setting $there/lychee.conf); debian=$(setting $unit)
bad=0
# systemd accepts the setting, and uses it
mkdir -p $there/units/gnome-keyring-daemon.service.d
cp $unit ${unit%.service}.socket $there/units/; cp $there/lychee.conf $there/units/gnome-keyring-daemon.service.d/
if said=$(SYSTEMD_UNIT_PATH=$there/units: systemd-analyze --user verify $there/units/gnome-keyring-daemon.service 2>&1) \
    && ! echo "$said" | grep -q "gnome-keyring"; then echo "ok    systemd accepts the setting"
else echo "WRONG systemd: $said"; bad=1; fi
one() {
    export there name="$1" when="$2" parts="$3" HOME="$there/$1/home" XDG_RUNTIME_DIR="$there/$1/run"
    mkdir -p "$HOME/.local/share" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
    env -u DISPLAY -u WAYLAND_DISPLAY -u GNOME_KEYRING_CONTROL -u XDG_CONFIG_HOME -u XDG_DATA_HOME \
        timeout 40 dbus-run-session -- bash "$there/inner.sh" >/dev/null 2>&1
}
(one first first "$ours") & (one later later "$ours") & (one debian first "$debian") & wait
for name in first later; do
    if [ "$(cat $there/$name.exit)" = 124 ]; then echo "ok    $name login: Mail starts and stays open"
    else echo "WRONG $name login: Mail stopped"; grep controller $there/$name.log; bad=1; fi
done
if grep -q "No such secret collection" $there/debian.log; then echo "ok    without our setting Mail still stops (so it is needed)"
else echo "note  without our setting Mail starts too: lychee-keyring.conf may no longer be needed"; fi
for doc in $there/*/run/doc; do fusermount3 -uz "$doc" 2>/dev/null || true; done   # of xdg-document-portal
rm -rf --one-file-system "$there"
exit $bad
OUTER
