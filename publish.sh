#!/bin/bash
# Build the signed package repository and publish it.
#
#   ./publish.sh PACKAGE.deb...
#
# The packages have to be all of the current ones: the repository then holds
# these and the ones of build-packages.sh, and nothing else. The gh-pages branch
# has one commit, so that old packages do not pile up in the git history.
#
# The site is cached for 10 minutes, so a client can get an old Release file with
# new files or the other way round. apt then fetches the lists by their hash. The
# lists of the last version stay for that. A changed package needs a new version.
#
# Needs apt-utils, gnupg, git and dpkg-deb. The signing key is in $GNUPGHOME, by
# default ~/.config/ev3dev-apt/gnupg. NO_PUSH=1 only builds the repository in out/.
set -euo pipefail
cd "$(dirname "$0")"
export GNUPGHOME=${GNUPGHOME:-$HOME/.config/ev3dev-apt/gnupg}
[ $# -gt 0 ] || { sed -n '2,17s/^# \{0,1\}//p' "$0"; exit 1; }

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

kernel=$(find "$out/pool" -name 'linux-image-*-ev3_*.deb')
[ "$(wc -l <<< "$kernel")" = 1 ] && [ -n "$kernel" ] || { echo "need exactly one kernel package" >&2; exit 1; }
./build-packages.sh "$out/pool" "$kernel"

old=$(mktemp -d)
trap 'rm -rf "$old"' EXIT
url=$(git remote get-url origin)
if git ls-remote --exit-code "$url" gh-pages > /dev/null; then
    git clone -q --depth 1 -b gh-pages "$url" "$old/repo"
    for deb in "$out"/pool/*.deb; do
        was=$old/repo/pool/$(basename "$deb")
        if [ -e "$was" ] && ! cmp -s "$deb" "$was"; then
            # The packages of build-packages.sh have a new timestamp each time.
            case $(basename "$deb") in
            ev3dev-trixie-archive_* | linux-image-ev3dev-ev3_*)
                if diff -q <(dpkg-deb --ctrl-tarfile "$deb" | tar -xO; dpkg-deb --fsys-tarfile "$deb" | tar -xO) \
                    <(dpkg-deb --ctrl-tarfile "$was" | tar -xO; dpkg-deb --fsys-tarfile "$was" | tar -xO) > /dev/null; then
                    cp "$was" "$deb"
                    continue
                fi ;;
            esac
            echo "$(basename "$deb") changed. Give it a new version." >&2
            exit 1
        fi
    done
fi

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
    -o APT::FTPArchive::Release::Acquire-By-Hash=yes \
    release dists/trixie > Release.tmp
mv Release.tmp dists/trixie/Release
gpg --batch --yes --clearsign -o dists/trixie/InRelease dists/trixie/Release
gpg --batch --yes --armor --detach-sign -o dists/trixie/Release.gpg dists/trixie/Release
gpgv --keyring "$OLDPWD/archive-package/ev3dev-trixie.gpg" dists/trixie/InRelease > /dev/null 2>&1

hash=$bin/by-hash/SHA256
mkdir -p "$hash"
for f in "$bin"/Packages*; do cp "$f" "$hash/$(sha256sum "$f" | cut -d' ' -f1)"; done
was=$old/repo/dists/trixie/main/binary-armel
for f in "$was"/Packages*; do [ -e "$f" ] && cp "$f" "$hash/$(sha256sum "$f" | cut -d' ' -f1)"; done

cp pool/ev3dev-trixie-archive_*.deb ev3dev-trixie-archive.deb
touch .nojekyll
cp "$OLDPWD/index.html" .
grep -E '^(Package|Version):' "$bin/Packages" | paste - - | awk '{print $2, $4}'

[ -z "${NO_PUSH:-}" ] || exit 0
git init -q -b gh-pages
git config user.name "$(git -C "$OLDPWD" config user.name)"
git config user.email "$(git -C "$OLDPWD" config user.email)"
git add -A
git commit -qm "Publish packages"
git push -qf "$url" gh-pages
rm -rf .git
echo "published"
