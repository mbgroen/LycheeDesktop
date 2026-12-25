#!/bin/sh
# The part of tools/pc-package-test.sh that runs in the container. Do not run it by itself.
set -eu
export LC_ALL=C
failed=0
ok() { echo "ok    $*"; }
no() { echo "FAIL  $*"; failed=1; }
W=/tmp/w
mkdir -p "$W/site/apt/pool/main/l/lychee-desktop"
version="9.9.9~test"
sh /src/packaging/build.sh "$version" "$W/out" >/dev/null
desktop="$W/out/lychee-desktop_${version}_all.deb"

# What is in which package
files() { dpkg-deb -c "$W/out/$1_${version}_all.deb" | awk '{print $6}' | sed 's|^\.||' | grep -v '/$'; }
for f in usr/libexec/lychee/lychee-netmove usr/libexec/lychee/lychee-config usr/libexec/lychee/lychee-vnc \
         usr/libexec/lychee/lychee-graphics usr/share/lychee/session/lychee-graphics \
         usr/lib/systemd/system/lychee-vnc.service usr/lib/sysusers.d/lychee-vnc.conf; do
    files lychee-pc | grep -qx "/$f" && ok "lychee-pc has $(basename "$f")" || no "lychee-pc lacks $f"
done
twice="$( (files lychee-desktop; files lychee-pi; files lychee-pc; files lychee-apps) | sort | uniq -d)"
[ -z "$twice" ] && ok "no file is in two packages" || no "in two packages: $twice"

# The package repository: each kind of computer sees only its own package
cp "$W"/out/*.deb "$W/site/apt/pool/main/l/lychee-desktop/"
export GNUPGHOME="$W/gpg"; mkdir -m 700 "$GNUPGHOME"
gpg --batch --quiet --passphrase '' --quick-gen-key test@example.org 2>/dev/null
sh /src/packaging/repository.sh "$W/site" >/dev/null 2>&1 || no "repository.sh fails"
list() { sed -n 's/^Package: //p' "$W/site/apt/dists/trixie/main/binary-$1/Packages" | sort | tr '\n' ' '; }
[ "$(list amd64)" = "lychee-apps lychee-desktop lychee-pc " ] && ok "amd64: $(list amd64)" || no "amd64: $(list amd64)"
for a in arm64 armhf; do
    [ "$(list $a)" = "lychee-apps lychee-desktop lychee-pi " ] && ok "$a: $(list $a)" || no "$a: $(list $a)"
done

# The installer from a pipe, with that repository and its key already there
gpg --batch --armor --export > /usr/share/keyrings/lychee-archive-keyring.asc
sed "s|^URIs: .*|URIs: file:$W/site/apt|" /src/packaging/lychee.sources > "$W/lychee.sources"
installer() { sh -s -- "$@" < /src/packaging/install.sh > "$W/log" 2>&1; }
before="$(ls /etc/apt/sources.list.d)"
refuses() {   # refuses <what> <words in the answer>
    if installer; then no "$1: not refused"
    elif ! grep -q "$2" "$W/log"; then no "$1: $(tail -n 3 "$W/log")"
    elif [ "$(ls /etc/apt/sources.list.d)" != "$before" ]; then no "$1: package sources were added"
    else ok "refuses $1"; fi
}
session() { mkdir -p "/usr/share/$1"; printf '[Desktop Entry]\nName=%s\nName[nl]=x\n' "$3" > "/usr/share/$1/$2"; }
session wayland-sessions gnome.desktop GNOME; refuses "GNOME" "a desktop: GNOME\."; rm /usr/share/wayland-sessions/gnome.desktop
session xsessions xfce.desktop "Xfce Session"; refuses "Xfce" "a desktop: Xfce Session\."; rm /usr/share/xsessions/xfce.desktop
cp /etc/os-release "$W/os-release"
sed -i 's/^ID=.*/ID=ubuntu/' /etc/os-release; refuses "another system" "runs on Raspberry Pi OS Lite, and on Debian 13"
sed -i 's/^VERSION_CODENAME=.*/VERSION_CODENAME=bookworm/' /etc/os-release; refuses "an older Debian" "(trixie)"
cat "$W/os-release" > /etc/os-release
touch /etc/rpi-issue; refuses "Raspberry Pi OS on a PC" "runs on Raspberry Pi OS Lite, and on Debian 13"; rm /etc/rpi-issue
cp "$desktop" "$W/alone_lychee-desktop_1_all.deb"; mkdir "$W/alone"; mv "$W/alone_lychee-desktop_1_all.deb" "$W/alone/lychee-desktop_1_all.deb"
if installer "$W/alone/lychee-desktop_1_all.deb"; then no "a package without lychee-pc: not refused"
elif grep -q "Put lychee-pc of" "$W/log"; then ok "a package alone asks for lychee-pc"; else no "a package alone: $(cat "$W/log")"; fi

# Installing. Sessions that Lychee's own packages bring (as after a power cut) are no desktop
session xsessions LXDE.desktop LXDE; session wayland-sessions labwc.desktop labwc
cp "$W/lychee.sources" /etc/apt/sources.list.d/lychee.sources
if [ "${1:-}" != real ]; then
    # A dry run: the same installer, with an apt-get that only pretends to install
    mkdir "$W/bin"
    printf '%s\n' '#!/bin/sh' '[ "$1" = install ] && { shift; exec /usr/bin/apt-get install -s "$@"; }' 'exec /usr/bin/apt-get "$@"' > "$W/bin/apt-get"
    chmod 755 "$W/bin/apt-get"
    PATH="$W/bin:$PATH"; export PATH
fi
installer && ok "the installer runs to the end" || no "the installer fails: $(grep -A4 "^dpkg: error" "$W/log"; tail -n 5 "$W/log")"
grep -q "trixie-backports" /etc/apt/sources.list.d/debian-backports.sources && ok "adds trixie-backports" || no "no trixie-backports"
grep -q "non-free-firmware" /etc/apt/sources.list.d/debian-firmware.sources && ok "adds Debian's firmware" || no "no firmware source"
grep -q "usermod -aG sudo" "$W/log" && ok "says that nobody is an administrator" || no "does not say that nobody is an administrator"
if [ "${1:-}" != real ]; then
    new="$(sed -n 's/^Inst \([^ ]*\).*/\1/p' "$W/log")"
else
    new="$(dpkg-query -W -f '${db:Status-Status} ${Package}\n' | sed -n 's/^installed //p')"
    dpkg --audit | grep . && no "packages are not set up well" || ok "every package is set up"
    grep -q '^greeter-session=lychee-greeter' /etc/lightdm/lightdm.conf && grep -q '^user-session=lychee' /etc/lightdm/lightdm.conf && ok "Lychee is the desktop" || no "lightdm.conf"
    # As after a power cut: the desktop is not set up yet, but its sessions are there
    dpkg --force-depends --remove lychee-desktop >/dev/null 2>&1
    installer && ok "installing again works" || no "installing again: $(tail -n 3 "$W/log")"
fi
echo "      ($(echo "$new" | wc -l) packages)"
missing=""
for p in lychee-desktop lychee-pc lychee-apps quickshell labwc lightdm lightdm-gtk-greeter nemo nemo-fileroller cinnamon-l10n lxterminal papirus-icon-theme \
         appstream network-manager chromium mousepad vlc geany geary; do
    echo "$new" | grep -qx "$p" || missing="$missing $p"
done
firmware="$(dpkg-deb -f "$W/out/lychee-pc_${version}_all.deb" Recommends | tr -d ' \n' | tr ',' ' ')"
for p in $firmware; do echo "$new" | grep -qx "$p" || missing="$missing $p"; done
if [ "${1:-}" != real ]; then
    backports="$(grep -E '^Inst (firmware-|[a-z0-9]*-microcode)' "$W/log" | grep backports || true)"
    [ -z "$backports" ] && ok "takes the firmware from Debian 13 itself" || no "firmware from backports: $backports"
fi
[ -z "$missing" ] && ok "brings lychee-pc, what it needs, the firmware and the basic apps" || no "does not bring:$missing"
wrong="$(echo "$new" | grep -E '^(lychee-pi|raspi-.*|rpd-.*|rpi-.*|pixtrix-.*|pi-.*|gnome-shell|plasma-desktop|xfce4-session|gdm3|sddm)$' || true)"
[ -z "$wrong" ] && ok "brings nothing of Raspberry Pi, and no other desktop" || no "brings: $wrong"
echo "$new" | grep -qx gnome-disk-utility && no "brings GNOME Disks along with Files" || ok "leaves out GNOME Disks"
echo "$new" | grep -qx yelp && no "brings the help of GNOME along with the archive manager" || ok "leaves out the help of GNOME"
echo "$new" | grep -qx inxi && no "brings inxi along with Files" || ok "leaves out inxi"
exit "$failed"
