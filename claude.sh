#!/bin/sh
# Installs Claude Code in Shellix, from Anthropic's own apk repository. Run this in Shellix:
#
#   wget -qO- https://shellix-repo.jasjudge.com/claude.sh | sh
#
# Update it later with: apk update && apk upgrade claude-code
#
# To remove Claude Code and the repository again (settings in ~/.claude stay):
#
#   wget -qO- https://shellix-repo.jasjudge.com/claude.sh | sh -s -- --remove
set -eu

BASE=https://downloads.claude.ai/claude-code/apk
URL=$BASE/latest
KEY_URL=https://downloads.claude.ai/keys/claude-code.rsa.pub
# From https://code.claude.com/docs/en/setup
KEY_SHA256=395759c1f7449ef4cdef305a42e820f3c766d6090d142634ebdb049f113168b6
KEY=/etc/apk/keys/claude-code.rsa.pub
REPOSITORIES=/etc/apk/repositories

if [ "$(id -u)" != 0 ]; then
    echo "Run this as root (the normal user in Shellix)." >&2
    exit 1
fi

# Takes out both of Anthropic's channels, so that only one is ever used
remove_repository() {
    [ -f "$REPOSITORIES" ] || return 0
    grep -vxF -e "$BASE/latest" -e "$BASE/stable" "$REPOSITORIES" > "$REPOSITORIES.tmp" || true
    cat "$REPOSITORIES.tmp" > "$REPOSITORIES"
    rm -f "$REPOSITORIES.tmp"
}

if [ "${1:-}" = --remove ]; then
    if apk info -e claude-code >/dev/null; then apk del claude-code; fi
    remove_repository
    rm -f "$KEY"
    echo "Removed Claude Code. Your settings in ~/.claude are still there."
    exit 0
fi

if [ ! -e /proc/ish ]; then
    case "$(uname -r)" in
        *-shellix) ;;
        *) echo "This script is for Shellix (iPhone and iPad) only." >&2; exit 1 ;;
    esac
fi
if [ "$(apk --print-arch)" != aarch64 ]; then
    echo "This script needs aarch64 (Shellix)." >&2
    exit 1
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
wget -qO "$tmp" "$KEY_URL"
if [ "$(sha256sum "$tmp" | cut -d' ' -f1)" != "$KEY_SHA256" ]; then
    echo "Anthropic's key isn't the expected one, so nothing was installed." >&2
    exit 1
fi
mkdir -p "${KEY%/*}"
cat "$tmp" > "$KEY"
chmod 644 "$KEY"

remove_repository
# The file may not end with a new line
if [ -s "$REPOSITORIES" ] && [ -n "$(tail -c1 "$REPOSITORIES")" ]; then echo >> "$REPOSITORIES"; fi
echo "$URL" >> "$REPOSITORIES"

echo "Installing Claude Code from Anthropic (a download of about 170 MB, 340 MB installed)..."
apk update >/dev/null
apk add bash git ripgrep claude-code

echo
echo "Done. Run claude to start it. You need a Claude account."
echo "Update it with: apk update && apk upgrade claude-code"
if [ -e "$HOME/.local/bin/claude" ]; then
    echo "There's also a copy from Claude's own installer in ~/.local/bin, which may run instead of this one."
fi
