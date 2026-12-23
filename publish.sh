#!/bin/bash
# Build the signed package repository and publish it.
#
#   ./publish.sh PACKAGE.deb...
#
# The packages have to be all of the current ones: the repository then holds
# these and ev3dev-trixie-archive, and nothing else. The gh-pages branch has one
# commit, so that old packages do not pile up in the git history.
#
# Needs apt-utils, gnupg and dpkg-dev. The signing key is in $GNUPGHOME, by
# default ~/.config/ev3dev-apt/gnupg. NO_PUSH=1 only builds the repository in out/.
set -euo pipefail
cd "$(dirname "$0")"
export GNUPGHOME=${GNUPGHOME:-$HOME/.config/ev3dev-apt/gnupg}
[ $# -gt 0 ] || { sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 1; }

out=$PWD/out
rm -rf "$out"
bin=$out/dists/trixie/main/binary-armel
mkdir -p "$out/pool" "$bin"

for deb in "$@"; do
    arch=$(dpkg-deb -f "$deb" Architecture)
    case $arch in armel | all) ;; *) echo "$deb: wrong architecture $arch" >&2; exit 1 ;; esac
    name=$(dpkg-deb -f "$deb" Package)
    [ -z "$(find "$out/pool" -name "${name}_*")" ] || { echo "$name is there twice" >&2; exit 1; }
    cp "$deb" "$out/pool/"
done

pkg=$(mktemp -d)
trap 'rm -rf "$pkg"' EXIT
chmod 755 "$pkg"
install -Dm644 archive-package/control "$pkg/DEBIAN/control"
install -Dm644 archive-package/ev3dev-trixie.gpg "$pkg/usr/share/keyrings/ev3dev-trixie.gpg"
install -Dm644 archive-package/ev3dev-trixie.sources "$pkg/etc/apt/sources.list.d/ev3dev-trixie.sources"
echo /etc/apt/sources.list.d/ev3dev-trixie.sources > "$pkg/DEBIAN/conffiles"
dpkg-deb --root-owner-group -b "$pkg" "$out/pool" > /dev/null

cd "$out"
apt-ftparchive packages pool > "$bin/Packages"
gzip -9nk "$bin/Packages"
xz -k "$bin/Packages"
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=ev3dev \
    -o APT::FTPArchive::Release::Label=ev3dev \
    -o APT::FTPArchive::Release::Suite=trixie \
    -o APT::FTPArchive::Release::Codename=trixie \
    -o APT::FTPArchive::Release::Architectures=armel \
    -o APT::FTPArchive::Release::Components=main \
    release dists/trixie > Release.tmp
mv Release.tmp dists/trixie/Release
gpg --batch --yes --clearsign -o dists/trixie/InRelease dists/trixie/Release
gpg --batch --yes --armor --detach-sign -o dists/trixie/Release.gpg dists/trixie/Release
gpgv --keyring "$OLDPWD/archive-package/ev3dev-trixie.gpg" dists/trixie/InRelease > /dev/null 2>&1
touch .nojekyll
cp "$OLDPWD/index.html" .
grep -E '^(Package|Version):' "$bin/Packages" | paste - - | awk '{print $2, $4}'

[ -z "${NO_PUSH:-}" ] || exit 0
url=$(git -C "$OLDPWD" remote get-url origin)
git init -q -b gh-pages
git config user.name "$(git -C "$OLDPWD" config user.name)"
git config user.email "$(git -C "$OLDPWD" config user.email)"
git add -A
git commit -qm "Publish packages"
git push -qf "$url" gh-pages
rm -rf .git
echo "published"
