#!/bin/sh

set -e

cd "$(dirname "$0")"

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *alpine*) ;;
  *) echo "Not on alpine"; exit 1 ;;
esac

# The applet is plain JavaScript; the package only installs files, so no
# compilation toolchain is needed beyond what abuild itself requires (it
# insists on build-base being installed). Alpine has no Cinnamon desktop
# package (only cinnamon-desktop, which is a library, not the desktop
# environment), so the runtime depends list stays empty; Cinnamon picks the
# applet up from /usr/share/cinnamon/applets on its own.
DEPENDS=""
MAKEDEPS=""
apk add abuild build-base git $MAKEDEPS $DEPENDS

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
else
  rm -rf cinnamon-applet-nbfc
  git clone https://github.com/nbfc-linux/cinnamon-applet-nbfc
  SRC=cinnamon-applet-nbfc
fi

# busybox sed's BRE only captures correctly when the capture group is
# followed by .* in the pattern (a pattern ending in a literal quote
# captures to end of line, trailing comma included).
VERSION=$(sed -n 's/.*"version": *"\([^"]*\).*/\1/p' "$SRC/metadata.json" | head -1)

# abuild builds in place: APKBUILD, source tarball and the generated src/pkg
# trees all live in the working directory. Stage the source tree as a tarball
# named like an upstream release, so the APKBUILD's source/sha512sums
# machinery works unchanged.
rm -rf apkbuild
mkdir -p "apkbuild/work/cinnamon-applet-nbfc-$VERSION"
cp -a "$SRC/." "apkbuild/work/cinnamon-applet-nbfc-$VERSION/"
# The Makefile can regenerate README.md from README.md.in via
# tools/update_readme.py (needs network and the requests module, neither of
# which exists in the build container). Touch the tracked README.md so make
# considers it up to date and never runs that rule.
if [ -f "apkbuild/work/cinnamon-applet-nbfc-$VERSION/README.md" ]; then
  touch "apkbuild/work/cinnamon-applet-nbfc-$VERSION/README.md"
fi
tar -C apkbuild/work -czf "apkbuild/cinnamon-applet-nbfc-$VERSION.tar.gz" "cinnamon-applet-nbfc-$VERSION"
SHA512=$(sha512sum "apkbuild/cinnamon-applet-nbfc-$VERSION.tar.gz" | cut -d' ' -f1)
cd apkbuild

# The APKBUILD, written inplace: version, arch, deps and checksum are
# substituted below, everything else is fixed.
cat > APKBUILD <<'EOF'
pkgname=cinnamon-applet-nbfc
pkgver=@VERSION@
pkgrel=0
pkgdesc="NBFC fan control applet for the Cinnamon desktop"
maintainer="Benjamin Abendroth <braph93@gmx.de>"
url="https://github.com/nbfc-linux/cinnamon-applet-nbfc"
arch="@ARCH@"
license="GPL-3.0-or-later"
depends="@DEPENDS@"
makedepends="@MAKEDEPS@"
options="!check"
source="$pkgname-$pkgver.tar.gz"
sha512sums="@SHA512@  $pkgname-$pkgver.tar.gz"

prepare() {
  cd "$builddir"
  # Nothing to generate: the applet is plain JavaScript.
  true
}

build() {
  cd "$builddir"
  # The Makefile's default target only prints usage; nothing to compile.
  true
}

package() {
  cd "$builddir"
  make DESTDIR="$pkgdir" install
}
EOF
sed -i -e "s|@VERSION@|$VERSION|g" -e "s|@ARCH@|$(uname -m)|g" \
  -e "s|@DEPENDS@|$DEPENDS|g" -e "s|@MAKEDEPS@|$MAKEDEPS|g" \
  -e "s|@SHA512@|$SHA512|g" APKBUILD

# abuild refuses to run as root without -F; the build happens inside a
# throwaway podman container, so that is fine here. The generated signing key
# must be trusted system-wide, or abuild's own repository index step fails
# with "UNTRUSTED signature".
abuild-keygen -a -n
cp /root/.config/abuild/*.rsa.pub /etc/apk/keys/
abuild -F

# Move the built package where build.py picks it up. abuild writes it under
# REPODEST (/root/.local/share/abuild/<repo>/<arch>/ by default).
mkdir -p /root/alpine/packages
rm -f /root/alpine/packages/*.apk
find /root/.local/share/abuild -name "cinnamon-applet-nbfc-$VERSION-r0.apk" -exec cp -a {} /root/alpine/packages/ \;

# Prove the package is installable: apk installs a local .apk file with
# --allow-untrusted (the signing key is not in the target's trust store).
apk add --allow-untrusted /root/alpine/packages/cinnamon-applet-nbfc-*.apk
# The applet is data, not a binary: check the installed files instead.
test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js
echo "cinnamon-applet-nbfc: installed OK"