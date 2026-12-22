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
apps="$(ls "$out"/lychee-apps_*.deb)"
# A little package source with the two new packages
for deb in "$W"/repo/*.deb; do
    dpkg-deb -f "$deb"
    echo "Filename: ./$(basename "$deb")"
    echo "Size: $(stat -c %s "$deb")"
    echo "SHA256: $(sha256sum "$deb" | cut -d' ' -f1)"
    echo
done > "$W/repo/Packages"
BASIC="chromium rpi-chromium-mods mousepad vlc geany"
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
    for p in lychee-desktop lychee-apps $BASIC; do
        state="$(dpkg-query -W -f '${db:Status-Status}' "$p" 2>/dev/null || true)"
        [ "$state" = installed ] && ok "$p installed $(dpkg-query -W -f '${Version}' "$p")" || no "$p is not installed"
    done
    gone="$(apt-get -s autoremove | grep '^Remv' || true)"
    for p in $BASIC; do
        echo "$gone" | grep -q "^Remv $p " && no "autoremove would remove $p" || ok "autoremove keeps $p"
    done
    sim="$(apt-get -s remove vlc)"
    echo "$sim" | grep -q "^Remv lychee-apps " && no "removing VLC takes lychee-apps along" || ok "removing VLC keeps lychee-apps"
    exit "$failed"
fi

# Dry runs: apt with its own lists, and a copy of what is installed
cp /etc/apt/sources.list.d/*.sources /etc/apt/sources.list.d/*.list "$W/sources.d/" 2>/dev/null || true
echo "deb [trusted=yes] file:$W/repo ./" > "$W/sources.d/zz-lychee-test.list"
cp /var/lib/dpkg/status "$W/status"
cp /var/lib/apt/extended_states "$W/extended"
sim() {
    apt-get -o Dir::State::Lists="$W/lists" -o Dir::State::status="$W/status" \
        -o Dir::State::extended_states="$W/extended" -o Dir::Cache="$W/cache" \
        -o Dir::Etc::sourcelist=/dev/null -o Dir::Etc::sourceparts="$W/sources.d" \
        -o Debug::NoLocking=1 -o APT::Sandbox::User="$(id -un)" "$@"
}
sim update -qq

# What the Pi has now
if sim -s upgrade --with-new-pkgs | grep -q "^Inst lychee-apps "; then
    ok "apt upgrade brings lychee-apps"
else
    no "apt upgrade does not bring lychee-apps"
fi
if sim -s install --only-upgrade lychee-desktop | grep -q "^Inst lychee-apps "; then
    ok "Market updating Lychee Desktop brings lychee-apps"
else
    no "Market updating Lychee Desktop does not bring lychee-apps"
fi

# The Pi after the upgrade: with lychee-apps, and without it (apt-get upgrade,
# dpkg -i). "none": without Suggests, to see that the check can fail at all.
after() {   # with | without | none
    python3 - "$W" "$desktop" "$apps" "$1" <<'PY'
import re, subprocess, sys
work, desktop, apps, how = sys.argv[1:]
def entry(deb):
    control = subprocess.check_output(["dpkg-deb", "-f", deb], text=True).strip()
    return control.replace("\n", "\nStatus: install ok installed\n", 1)
entries = [e for e in open("/var/lib/dpkg/status").read().strip().split("\n\n")
           if not re.match(r"Package: lychee-(desktop|apps)\n", e)]
new = entry(desktop)
if how == "none":
    new = re.sub(r"\nSuggests:.*(\n .*)*", "", new)
    # another version, or apt takes the Suggests from the test source again
    new = re.sub(r"\nVersion: (.*)", r"\nVersion: \1.none", new)
entries.append(new)
states = open("/var/lib/apt/extended_states").read()
if how == "with":
    entries.append(entry(apps))
    states += "Package: lychee-apps\nArchitecture: arm64\nAuto-Installed: 1\n\n"
open(work + "/status", "w").write("\n\n".join(entries) + "\n\n")
open(work + "/extended", "w").write(states)
PY
}
removed() { sim -s autoremove | sed -n 's/^Remv \([^ ]*\).*/\1/p'; }
for how in with without; do
    after $how
    gone="$(removed)"
    lost=""
    for p in $BASIC; do echo "$gone" | grep -qx "$p" && lost="$lost $p"; done
    [ -z "$lost" ] && ok "autoremove keeps the basic apps, $how lychee-apps" \
        || no "autoremove $how lychee-apps removes:$lost"
done
after none
gone="$(removed)"
echo "$gone" | grep -qx mousepad && ok "(the check can fail: without Suggests, Mousepad would go)" \
    || no "without Suggests nothing is removed: the check above proves nothing"
after with
sim -s remove vlc | grep -q "^Remv lychee-apps " && no "removing VLC takes lychee-apps along" \
    || ok "removing VLC keeps lychee-apps"

# A new Pi: nothing installed yet
: > "$W/status"; : > "$W/extended"
fresh="$(sim -s install lychee-desktop | sed -n 's/^Inst \([^ ]*\).*/\1/p')"
for p in lychee-apps $BASIC pcmanfm-pi lxterminal; do
    echo "$fresh" | grep -qx "$p" && ok "a new install brings $p" || no "a new install does not bring $p"
done
exit "$failed"
