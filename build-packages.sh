#!/bin/bash
# Build the packages that belong to the repository itself.
#
#   ./build-packages.sh OUTPUT_DIR KERNEL.deb
#
# - ev3dev-trixie-archive: the key, the apt source and its priorities.
# - linux-image-ev3dev-ev3: depends on the kernel. The name of a kernel package
#   has the kernel version in it, so apt needs this to find a new one. ev3-config
#   needs version 58 or higher, for a kernel that supports an initramfs.
# - ev3dev-trixie: depends on all ev3dev packages of the image.
#
# Needs dpkg-deb. image-build of the ev3dev trixie image runs this too.
set -euo pipefail
out=$(cd "$1" && pwd)
kernel=$(realpath "$2")
cd "$(dirname "$0")"
# The same content gives the same file each time.
export SOURCE_DATE_EPOCH=1700000000

pkg=$(mktemp -d)
trap 'rm -rf "$pkg"' EXIT
chmod 755 "$pkg"

a=$pkg/archive
install -Dm644 archive-package/control "$a/DEBIAN/control"
install -Dm644 archive-package/ev3dev-trixie.gpg "$a/usr/share/keyrings/ev3dev-trixie.gpg"
install -Dm644 archive-package/ev3dev-trixie.sources "$a/etc/apt/sources.list.d/ev3dev-trixie.sources"
install -Dm644 archive-package/ev3dev-trixie.pref "$a/etc/apt/preferences.d/ev3dev-trixie.pref"
(cd "$a" && find etc -type f -printf '/%p\n' | sort) > "$a/DEBIAN/conffiles"
dpkg-deb --root-owner-group -b "$a" "$out" > /dev/null

name=$(dpkg-deb -f "$kernel" Package)
version=$(dpkg-deb -f "$kernel" Version)
k=$pkg/kernel
mkdir -p "$k/DEBIAN"
cat > "$k/DEBIAN/control" <<END
Package: linux-image-ev3dev-ev3
Version: 58+$version
Architecture: armel
Maintainer: $(sed -n 's/^Maintainer: //p' archive-package/control)
Section: kernel
Priority: optional
Depends: $name (>= $version)
Description: Linux kernel for the LEGO MINDSTORMS EV3 (metapackage)
 Depends on the current ev3dev kernel, so that apt installs a new kernel when
 there is one.
END
dpkg-deb --root-owner-group -b "$k" "$out" > /dev/null

m=$pkg/meta
install -Dm644 meta-package/control "$m/DEBIAN/control"
dpkg-deb --root-owner-group -b "$m" "$out" > /dev/null
