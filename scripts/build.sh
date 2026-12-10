#!/bin/sh
# Builds every packages/<name>/APKBUILD into one signed apk repository in public/aarch64/. Runs as root inside Alpine
# on aarch64 (what Shellix runs):
#
#   docker run --rm -v "$PWD:/src" -w /src -e SHELLIX_REPO_PRIVKEY alpine:3.25 sh scripts/build.sh
#
# SHELLIX_REPO_PRIVKEY holds the private key for keys/shellix-repo.rsa.pub.
set -eu

KEY=shellix-repo.rsa
[ -n "${SHELLIX_REPO_PRIVKEY:-}" ] || { echo "SHELLIX_REPO_PRIVKEY is empty" >&2; exit 1; }

apk add --no-cache alpine-sdk >/dev/null

mkdir -p /root/.abuild
printf '%s\n' "$SHELLIX_REPO_PRIVKEY" > "/root/.abuild/$KEY"
chmod 600 "/root/.abuild/$KEY"
cp "keys/$KEY.pub" /root/.abuild/
cp "keys/$KEY.pub" /etc/apk/keys/
echo "PACKAGER_PRIVKEY=/root/.abuild/$KEY" > /root/.abuild/abuild.conf

arch=$(apk --print-arch)
out=$(mktemp -d)
work=$(mktemp -d)
cp -r packages "$work/"
# a package can depend on one built before it: the repository being built is one apk can install from
echo "$out/packages" >> /etc/apk/repositories
for dir in "$work"/packages/*/; do
    echo "== $(basename "$dir")"
    (cd "$dir" && abuild -F -r -P "$out")
done

rm -rf public
mkdir -p "public/$arch"
cp "$out/packages/$arch"/*.apk "$out/packages/$arch/APKINDEX.tar.gz" "public/$arch/"
cp "keys/$KEY.pub" public/

echo "built $(ls "public/$arch"/*.apk | wc -l) package(s) for $arch into public/"
