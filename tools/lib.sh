# Shared settings for the tools in this folder. Not run on its own.
# Override the defaults in tools/pi.env (see tools/pi.env.example).

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$TOOLS_DIR")"

PI_HOST="${PI_HOST:-pi5.lan}"
PI_USER="michiel"
PI_KEY="$HOME/.ssh/rsa_michiel"
[ -f "$TOOLS_DIR/pi.env" ] && . "$TOOLS_DIR/pi.env"

SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o IdentitiesOnly=yes -i "$PI_KEY")
PI="$PI_USER@$PI_HOST"

pi() { ssh "${SSH_OPTS[@]}" "$PI" "$@"; }
