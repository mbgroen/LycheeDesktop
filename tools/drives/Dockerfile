# For tools/drives-test.sh: Debian 13 with the real UDisks.
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends udisks2 udev dbus python3 python3-gi exfatprogs dosfstools \
    e2fsprogs fdisk util-linux ntfs-3g btrfs-progs xfsprogs cryptsetup-bin zstd xz-utils >/dev/null
