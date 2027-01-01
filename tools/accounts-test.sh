#!/usr/bin/env bash
# Tests Settings → Online accounts in containers of its own on this Mac: with the real Mail, Calendar, GNOME Online
# Accounts and keyring of Debian, and pretend providers (mail, CalDAV, Nextcloud, iCloud, Google). The containers have no
# way to the internet, so nothing can come to a real provider. Docker must run; a minute, no password.
#
#   tools/accounts-test.sh               all parts at the same time
#   tools/accounts-test.sh servers       one part: servers (finding and trying them), page (with the keyboard),
#                                        apps (Mail and Calendar use the accounts), google (its window, and the buttons in Mail and Calendar)
#                                        or look (Mail with read and unread mails; with SHOT=1 a picture in every theme, light and dark)
#
# SHOT=1: also pictures of the page, Google's window and Mail, in shots/accounts/.
# Not tested: real providers and their rules, and the browser: try those with an account of your own.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
docker info >/dev/null 2>&1 || { echo "Start Docker first." >&2; exit 1; }
parts="servers page apps google look"
docker build -q -t lychee-accounts-test "$repo/tools/accounts" >/dev/null
if [ $# -eq 0 ]; then
    logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT; failed=0
    for part in $parts; do "$0" "$part" > "$logs/$part" 2>&1 & echo $! > "$logs/$part.pid"; done
    for part in $parts; do
        wait "$(cat "$logs/$part.pid")" || failed=1
        echo "== $part"; cat "$logs/$part"
    done
    [ "$failed" -eq 0 ] && echo "All parts good." || echo "Something failed, see FAIL above."
    exit "$failed"
fi
part="$1"
case " $parts " in *" $part "*) ;; *) echo "Choose from: $parts" >&2; exit 2 ;; esac
name="lychee-accounts-$part-$$"
trap 'docker rm -f "$name" >/dev/null 2>&1 || true' EXIT
docker run -d --init --name "$name" --network none --cap-add NET_ADMIN --shm-size=512m --security-opt seccomp=unconfined \
    -v "$repo:/src:ro" lychee-accounts-test >/dev/null
docker exec "$name" sh /src/tools/accounts/start.sh
[ "$part" != look ] || docker exec "$name" python3 -B /src/tools/accounts/mails.py
if [ "$part" = servers ]; then
    docker exec -e PYTHONDONTWRITEBYTECODE=1 "$name" python3 /src/tools/accounts/check.py
else
    code=0
    docker exec -u tester ${SHOT:+-e SHOT=/tmp} "$name" timeout 170 bash /src/tools/accounts/session.sh "$part" 2>/dev/null || code=$?      # there D-Bus tells about every program it starts
    [ -z "${SHOT:-}" ] || { mkdir -p "$repo/shots/accounts"; [ "$part" != look ] || rm -f "$repo"/shots/accounts/mail-*.png; docker exec "$name" sh -c 'cd /tmp && tar c *.png' | tar x -C "$repo/shots/accounts"; }
    exit "$code"
fi
