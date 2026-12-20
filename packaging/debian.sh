#!/bin/bash

set -e

cd "$(dirname "$0")"
export DEBIAN_FRONTEND=noninteractive

REPO=https://github.com/nbfc-linux/cinnamon-applet-nbfc
PROJECT=cinnamon-applet-nbfc
SRC_DIR=/tmp/cinnamon-applet-nbfc
OUT_DIR="/root/$(basename "$0" .sh)/packages"

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *debian*|*ubuntu*) ;;  # Mint 21: ID_LIKE=ubuntu without debian
  *) echo "Not on debian"; exit 1 ;;
esac

apt update

apt install -y --no-install-recommends \
  ca-certificates \
  git \
  make

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC_DIR="$1"
else
  rm -rf "$SRC_DIR"
  git clone "$REPO" "$SRC_DIR"
fi

VERSION="$("$SRC_DIR/get_version.sh")"

BUILD_DIR=/tmp/cinnamon-applet-nbfc.build

rm -rf "$BUILD_DIR"

make -C "$SRC_DIR" install DESTDIR="$BUILD_DIR"

DEST_DIR=/tmp/cinnamon-applet-nbfc.deb

rm -rf "$DEST_DIR"

mkdir -p "$DEST_DIR/DEBIAN" "$DEST_DIR/usr/share/doc/$PROJECT"

# fix: lintian E: extended-description-is-empty -- add a proper extended
# description paragraph below (indented continuation lines, " ." break).
cat > "$DEST_DIR/DEBIAN/control" <<'EOF'
Package: cinnamon-applet-nbfc
Version: @VERSION@
Architecture: all
Maintainer: Benjamin Abendroth <braph93@gmx.de>
Installed-Size: @INSTALLED_SIZE@
Depends: cinnamon
Section: x11
Priority: optional
Homepage: https://github.com/nbfc-linux/cinnamon-applet-nbfc
Description: Cinnamon applet for NBFC-Linux
 This package provides a Cinnamon panel applet that displays the current
 fan/thermal policy of a notebook computer and lets the user change it,
 using nbfc-linux as the backend that actually controls the fans.
EOF

cp -a "$BUILD_DIR/usr" "$DEST_DIR/"

cat > "$DEST_DIR/usr/share/doc/cinnamon-applet-nbfc/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: cinnamon-applet-nbfc
Source: https://github.com/nbfc-linux/cinnamon-applet-nbfc

Files: *
Copyright: 2026 Benjamin Abendroth
License: GPL-3+
EOF

BUILD_DATE=$(date +%F)
cat > "$DEST_DIR/usr/share/doc/cinnamon-applet-nbfc/changelog" <<EOF
cinnamon-applet-nbfc ($VERSION) stable; urgency=medium

  * Package built on $BUILD_DATE.

 -- Benjamin Abendroth <braph93@gmx.de>  $(date -R)
EOF
gzip -9 -n -f "$DEST_DIR/usr/share/doc/cinnamon-applet-nbfc/changelog"

# md5sums sorted bytewise (LC_ALL=C) like fpm/Ruby.
(cd "$DEST_DIR" && find . -type f -not -path './DEBIAN/*' -printf '%P\n' | LC_ALL=C sort | while IFS= read -r f; do md5sum "$f"; done) > "$DEST_DIR/DEBIAN/md5sums"

# fpm parity: Installed-Size = int(bytes/1024)
INSTALLED_SIZE=$(find "$DEST_DIR" -type f -not -path "$DEST_DIR/DEBIAN/*" -printf '%s\n' | awk '{s+=$1} END {printf "%d\n", s/1024}')

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  -e "s|@INSTALLED_SIZE@|$INSTALLED_SIZE|g" \
  "$DEST_DIR/DEBIAN/control"

rm -rf "$OUT_DIR"

mkdir -p "$OUT_DIR"

PKG="$OUT_DIR/cinnamon-applet-nbfc_${VERSION}_all.deb"

dpkg-deb --build --root-owner-group -Zgzip "$DEST_DIR" "$PKG"

apt install -y "$PKG"

test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js
