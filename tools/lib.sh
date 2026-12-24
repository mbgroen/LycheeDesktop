# Shared settings for the tools in this folder. Not run on its own.
# Override the defaults in tools/pi.env (see tools/pi.env.example).
#
# The tools work on the test Pi. With ON=pc they work on the test PC of tools/pc.env
# (see tools/pc.env.example), for example: ON=pc tools/to-pi.sh
# With ON=docker the off-screen tests run in a container on this Mac (tools/docker.sh start).

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$TOOLS_DIR")"

PI_HOST="${PI_HOST:-pi5.lan}"
PI_USER="michiel"
PI_KEY="$HOME/.ssh/rsa_michiel"
case "${ON:-pi}" in
    pi) if [ -f "$TOOLS_DIR/pi.env" ]; then . "$TOOLS_DIR/pi.env"; fi ;;
    pc) [ -f "$TOOLS_DIR/pc.env" ] || { echo "Which PC? Copy tools/pc.env.example to tools/pc.env first." >&2; exit 1; }
        . "$TOOLS_DIR/pc.env" ;;
    docker) PI_HOST=127.0.0.1 ;;
    *) echo "ON is pi, pc or docker, not $ON." >&2; exit 1 ;;
esac

SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o IdentitiesOnly=yes -i "$PI_KEY")
# The container is new each time, and only on this Mac
[ "${ON:-pi}" != docker ] || SSH_OPTS+=(-o Port="${DOCKER_PORT:-2222}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR)
PI="$PI_USER@$PI_HOST"

pi() { ssh "${SSH_OPTS[@]}" "$PI" "$@"; }
