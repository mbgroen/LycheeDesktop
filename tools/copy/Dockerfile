# For tools/copy-test.sh: what lychee-copy needs.
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends python3 rsync udev e2fsprogs dosfstools fdisk \
    openssh-client util-linux >/dev/null
