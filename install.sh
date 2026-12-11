#!/bin/sh
# Adds shellix-repo, so that its apps can be installed with apk. Run this in Shellix:
#
#   wget -qO- https://shellix-repo.jasjudge.com/install.sh | sh
#
# To remove it again (apps that are already installed stay):
#
#   wget -qO- https://shellix-repo.jasjudge.com/install.sh | sh -s -- --remove
set -eu

URL=https://shellix-repo.jasjudge.com
# The address before December 2026; it still works (GitHub forwards it), but is replaced by URL
OLD_URL=https://jasjudge.github.io/shellix-repo
KEY=/etc/apk/keys/shellix-repo.rsa.pub
REPOSITORIES=/etc/apk/repositories

if [ "$(id -u)" != 0 ]; then
    echo "Run this as root (the normal user in Shellix)." >&2
    exit 1
fi

if [ "${1:-}" = --remove ]; then
    if [ -f "$REPOSITORIES" ]; then
        grep -vxF -e "$URL" -e "$OLD_URL" "$REPOSITORIES" > "$REPOSITORIES.tmp" || true
        cat "$REPOSITORIES.tmp" > "$REPOSITORIES"
        rm -f "$REPOSITORIES.tmp"
    fi
    rm -f "$KEY"
    echo "Removed shellix-repo. Apps from it that are already installed stay until you remove them with apk del."
    exit 0
fi

# Shellix only: it has /proc/ish, and its kernel release ends in -shellix
if [ ! -e /proc/ish ]; then
    case "$(uname -r)" in
        *-shellix) ;;
        *) echo "shellix-repo is for Shellix (iPhone and iPad) only, and this isn't Shellix." >&2; exit 1 ;;
    esac
fi

arch=$(apk --print-arch)
case "$arch" in
    aarch64) ;;
    *) echo "shellix-repo only has apps for aarch64 (Shellix), and this is $arch." >&2; exit 1 ;;
esac

# The key is part of this script, so it can't be swapped for another one on the way
mkdir -p "${KEY%/*}"
cat > "$KEY" <<'KEY'
-----BEGIN PUBLIC KEY-----
MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEAkTpEylimGEy5JUb+7sE7
z7YnDLZVnvujUO+aVrg83xllKCiefm46ak93ysvTSo4TzdqcgeCOO4zFwLAkvSnV
0t7fjGpQ81qEl2DQoEF4LjxNwhaTUIXnPTamgjydiwgwxltLks1bHGgtwi4cxbzr
gPmD3pO5vnSnMI80YvfN8Nz2WNN6NIc2H4G8FL1XdceY1rOikvs/bajbaLPsMW88
GeHpxGZ++UDXKEJaEhUFQTHDrRadmUzNlmksfp0zv3FQ3fjNiat8ezC+zXkhtQxC
rTiCssOyhJSErs/9qjpDs/GWgjmupZwjkw/udX26V5gImW7zCwtJ6fAgME33g6TW
RArjS2tel0PBKSsTzFlde4hLWA6ZXSH0AJXGtEiRi6djFub/bG6YfsuUQNkmklNO
H9Ig8aSMZwtFJIEIA1ulLhB58wlE9Wb6wA/1Fyp1JIxdbg45Iiu05/i3ePIZ7DTz
dWkbO6/PQasu0qC5mXAei56X529uTVNIY6/L+4EFBAS5EFR3/vFaOWAyIs8LmYGF
vmqcL+f0x8DTZbQu46bYTOPc4Yj+WrEQEesJpIDuqzXpr/sfcndVfv48gPE9OBSZ
IzbPjB8zBzIJS+Be7EKL2DXJZDtZ8nM1XOa8sJ616Gus7lQxyBSM46M4awYMulyW
WaG3o5CDGgRBpHu1j0XFP/kCAwEAAQ==
-----END PUBLIC KEY-----
KEY

# Swap the old address for the new one
if grep -qxF "$OLD_URL" "$REPOSITORIES" 2>/dev/null; then
    grep -vxF "$OLD_URL" "$REPOSITORIES" > "$REPOSITORIES.tmp" || true
    cat "$REPOSITORIES.tmp" > "$REPOSITORIES"
    rm -f "$REPOSITORIES.tmp"
fi
if ! grep -qxF "$URL" "$REPOSITORIES" 2>/dev/null; then
    echo "$URL" >> "$REPOSITORIES"
fi

echo "Added shellix-repo. Getting the list of apps..."
apk update >/dev/null
echo
echo "Done. Install an app with apk add NAME. The apps are listed at $URL"
echo "Update them with apk upgrade. To remove the repository again, run this script with --remove."
