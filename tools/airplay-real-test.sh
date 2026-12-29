#!/usr/bin/env bash
# Tests on the Pi with a real Yamaha whether the slider and the knob on the Yamaha follow each other, with the
# AirPlay helper of this folder. It plays silence and never goes above 27 of 161, but what plays on an AirPlay
# speaker stops: ask first. Under a minute; nothing stays behind.
#
#   tools/airplay-real-test.sh Name-Of-The-Speaker.local
set -euo pipefail
. "$(dirname "$0")/lib.sh"
there="$(pi 'mktemp -d /tmp/lychee-real.XXXXXX')"
trap 'pi "rm -rf $there /tmp/lychee-real.log"' EXIT
rsync -az -e "ssh ${SSH_OPTS[*]}" "$REPO_DIR"/session/*airplay* "$TOOLS_DIR/airplay/real.py" "$PI:$there/"
pi "export XDG_RUNTIME_DIR=/run/user/\$(id -u) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/\$(id -u)/bus; timeout 110 python3 -B $there/real.py '${1:?which speaker?}' $there/lychee-airplay; grep -E 'speaker is|Yamaha|ended|rror' /tmp/lychee-real.log | tail -12"
