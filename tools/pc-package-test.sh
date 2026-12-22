#!/usr/bin/env bash
# Tests packaging/install.sh and the package lychee-pc on a really bare Debian 13 (amd64),
# in Docker on this Mac: nothing on the test computers changes, no password.
#
#   tools/pc-package-test.sh          refusals, the package repository, and a dry run of the
#                                     install (a few minutes)
#   tools/pc-package-test.sh real     also really installs it all in the container (long:
#                                     about 750 packages, with a pretend processor)
#
# The package repository in the test is made by packaging/repository.sh, with a key of its own.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
docker info >/dev/null 2>&1 || { echo "Start Docker first." >&2; exit 1; }
image=lychee-pc-test
docker build -q --platform linux/amd64 -t "$image" - >/dev/null <<'EOF'
FROM debian:trixie
RUN apt-get update -qq && apt-get install -y -qq sudo apt-utils gnupg wget ca-certificates >/dev/null
EOF
docker run --rm --platform linux/amd64 -v "$repo:/src:ro" "$image" sh /src/tools/pc-package-test-in.sh "${1:-}"
