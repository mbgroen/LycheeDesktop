# lychee-system overlay with the real raspi-config, as "root" of a user namespace;
# run by tools/overlay-test.sh.   helper.sh <folder> normal|overlay
set -u
export PATH=$PATH:/usr/sbin:/sbin
there=$1; world=$2; t=$there/world-$world
check() { if [ "$2" = "$3" ]; then echo "ok   $world: $1"; else echo "FAIL $world: $1 (is: $2)"; fi; }
fstab='boot  /boot/firmware  tmpfs    defaults          0       2
PARTUUID=1-02  /               ext4    defaults,noatime  0       1'
locked=${fstab/tmpfs    defaults /tmpfs    defaults,ro }
cmdline='console=tty1 root=PARTUUID=1-02 rootwait quiet'

mkdir -p $t/bin; mount -t tmpfs t $t; mkdir $t/bin $t/boot
echo "dtparam=audio=on" > $t/boot/config.txt; echo "$cmdline" > $t/boot/cmdline.txt
# Only whether the package is there is pretend; installing it here would be wrong
printf '#!/bin/sh\ncase "$*" in *overlayroot*) [ ! -e %s/missing ] && echo installed || { echo; exit 1; } ;; *) exec /usr/bin/dpkg-query "$@" ;; esac\n' $t > $t/bin/dpkg-query
printf '#!/bin/sh\ncase "$*" in *overlayroot*) echo "Status: install ok installed"; echo "ii  overlayroot" ;; *) exec /usr/bin/dpkg "$@" ;; esac\n' > $t/bin/dpkg
printf '#!/bin/sh\necho apt-get "$@" >> %s/apt\nexit 1\n' $t > $t/bin/apt-get
# A tmpfs in a user namespace cannot be remounted with the options it shows itself
printf '#!/bin/sh\nexec /usr/bin/mount --options-source=disable "$@"\n' > $t/bin/mount
chmod +x $t/bin/*
export PATH=$t/bin:$PATH

bootro() { findmnt -no OPTIONS /boot/firmware | tail -n 1 | cut -d, -f1; }
chosen() { grep -c overlayroot=tmpfs /boot/firmware/cmdline.txt; }

if [ $world = normal ]; then
    mkdir $t/etc; cp -r /etc/. $t/etc/ 2>/dev/null; echo "$fstab" > $t/etc/fstab
    mount --bind $t/etc /etc
    mount -t tmpfs boot /boot/firmware; cp $t/boot/* /boot/firmware/
    helper() { sh $there/session/lychee-system "$@" 2>&1; }

    touch $t/missing
    check "nothing without the package" "$(helper overlay on)$(chosen)" packages0
    rm $t/missing
    check "only on and off" "$(helper overlay 'on; id')" "Choose on or off."
    check "on" "$(helper overlay on)$(chosen)" 1
    check "the boot partition will be read-only" "$(cat /etc/fstab)" "$locked"
    check "on twice changes nothing" "$(helper overlay on)$(cat /etc/fstab)$(chosen)" "${locked}1"
    check "off before the restart" "$(helper overlay off)$(cat /boot/firmware/cmdline.txt)" "$cmdline"
    check "all as it was" "$(cat /etc/fstab)" "$fstab"
    # What raspi-config leaves behind when it turns the overlay off itself
    echo "$locked" > /etc/fstab; mount -o remount,ro /boot/firmware
    check "config.txt says why" "$(LYCHEE_BOOTCONFIG_DIR=/boot/firmware python3 -B $there/session/lychee-bootconfig overlay infrared on 2>&1)" read-only
    check "a locked boot partition is opened" "$(helper overlay off)$(bootro)$(cat /etc/fstab)" "rw$fstab"
    check "nothing was installed" "$(cat $t/apt 2>/dev/null)" ""
else
    # / itself cannot be the lower folder here, so an empty one with the real folders in it
    mkdir $t/low $t/up $t/work $t/root $t/ro
    for d in proc sys dev run tmp usr etc var boot; do mkdir $t/low/$d; done
    mkdir $t/low/boot/firmware; ln -s usr/bin usr/sbin usr/lib $t/low/
    mount -t tmpfs real $t/ro; mkdir $t/ro/etc; echo "$locked" > $t/ro/etc/fstab; mount -o remount,ro $t/ro
    mount -t overlay overlayroot -o lowerdir=$t/low,upperdir=$t/up,workdir=$t/work $t/root
    for d in proc sys dev run tmp usr etc var; do mount --rbind /$d $t/root/$d; done
    echo "overlayroot=tmpfs $cmdline" > $t/started; mount --bind $t/started $t/root/proc/cmdline
    mount -t tmpfs boot $t/root/boot/firmware; cp $t/boot/* $t/root/boot/firmware/
    echo "overlayroot=tmpfs $cmdline" > $t/root/boot/firmware/cmdline.txt
    mount -o remount,ro $t/root/boot/firmware
    cat > $t/inside.sh <<IN
export LYCHEE_SYSTEM_LOWER=$t/ro PATH=$PATH there=$there t=$t world=$world cmdline='$cmdline'
$(declare -f check bootro chosen)
helper() { sh $there/session/lychee-system "\$@" 2>&1; }
real() { findmnt -no OPTIONS $t/ro | cut -d, -f1; cat $t/ro/etc/fstab; }
check "it is on" "\$(findmnt -no FSTYPE / | tail -n 1)" overlay
check "other settings are refused" "\$(helper hostname kitchen)\$(helper splash on)" overlayoverlay
for h in "lychee-packages upgrade" "lychee-packages update sed" "lychee-packages auto on" "lychee-boot order sd" "lychee-backup restore /dev/sda1" "lychee-interface i2c on"; do
    set -- \$h; f=$there/session/\$1; shift
    check "\$h is refused" "\$(\$f "\$@" 2>&1)" overlay
done
check "automatic updates wait quietly" "\$($there/session/lychee-packages auto-run 2>&1; echo \$?)" 0
check "off" "\$(helper overlay off)\$(cat /boot/firmware/cmdline.txt)" "\$cmdline"
check "the boot partition is still closed until the restart" "\$(bootro)" ro
check "after the restart it is open again" "\$(real)" "ro
$fstab"
check "off twice changes nothing" "\$(helper overlay off)\$(real)" "ro
$fstab"
check "on again before the restart" "\$(helper overlay on)\$(chosen)\$(real)" "1ro
$locked"
IN
    chroot $t/root bash $t/inside.sh
fi
