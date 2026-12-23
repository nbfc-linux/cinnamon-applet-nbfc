#!/bin/sh

set -e

PROJECT=cinnamon-applet-nbfc
FAMILY=debian
REPO=https://github.com/nbfc-linux/cinnamon-applet-nbfc

die() {
  echo "$0: $1" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage: $0 [OPTION]...

Builds the $PROJECT package for the $FAMILY family.

Options:
  --source <DIR>       Build the source tree in <DIR> instead of cloning
                       $REPO. The tree is copied into the build directory;
                       the original is never modified.
  --package-dir <DIR>  Copy the built package to <DIR>
                       (default: current working directory).
  --no-os-check        Build even when the OS is not of the $FAMILY family.
  --install            Install the built package after building.
  --test               Test the installed package (requires --install).
  --help               Show this help and exit.
EOF
}

SOURCE=
PACKAGE_DIR=$(pwd)
OS_CHECK=yes
INSTALL=
TEST=

while [ $# -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --source=*)
      SOURCE=${1#--source=}
      ;;
    --source)
      [ $# -ge 2 ] || die "--source needs a value"
      SOURCE=$2
      shift
      ;;
    --package-dir=*)
      PACKAGE_DIR=${1#--package-dir=}
      ;;
    --package-dir)
      [ $# -ge 2 ] || die "--package-dir needs a value"
      PACKAGE_DIR=$2
      shift
      ;;
    --no-os-check)
      OS_CHECK=no
      ;;
    --install)
      INSTALL=yes
      ;;
    --test)
      TEST=yes
      ;;
    *)
      die "unknown option: $1 (see --help)"
      ;;
  esac
  shift
done

if [ -n "$TEST" ] && [ -z "$INSTALL" ]; then
  die "--test requires --install"
fi

if [ "$(id -u)" -ne 0 ]; then
  die "must run as root"
fi

if [ "$OS_CHECK" = yes ]; then
  osr=/etc/os-release
  [ -r "$osr" ] || osr=/usr/lib/os-release
  [ -r "$osr" ] || die "cannot read os-release; use --no-os-check"
  . "$osr"
  case " ${ID:-} ${ID_LIKE:-} " in
    *debian*|*ubuntu*) ;;  # Mint 21: ID_LIKE=ubuntu without debian
    *) die "not a debian-family system; use --no-os-check" ;;
  esac
fi

BUILD_DIR="${TMPDIR:-/tmp}/${PROJECT}.${FAMILY}.build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SRC_DIR="$BUILD_DIR/src"

export DEBIAN_FRONTEND=noninteractive



apt update

apt install -y --no-install-recommends \
  ca-certificates \
  git \
  make

# Source tree: --source copies it into the build directory (the original is
# never modified); without --source the project is cloned from GitHub.
if [ -n "$SOURCE" ]; then
  [ -d "$SOURCE" ] || die "not a directory: $SOURCE"
  cp -a "$SOURCE" "$SRC_DIR"
else
  git clone "$REPO" "$SRC_DIR"
fi

VERSION="$("$SRC_DIR/get_version.sh")"

BUILD_DIR="$BUILD_DIR/cinnamon-applet-nbfc.build"

rm -rf "$BUILD_DIR"

make -C "$SRC_DIR" install DESTDIR="$BUILD_DIR"

DEST_DIR="$BUILD_DIR/cinnamon-applet-nbfc.deb"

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


mkdir -p "$PACKAGE_DIR"
rm -f "$PACKAGE_DIR"/cinnamon-applet-nbfc_*.deb

PKG="$PACKAGE_DIR/cinnamon-applet-nbfc_${VERSION}_all.deb"

dpkg-deb --build --root-owner-group -Zgzip "$DEST_DIR" "$PKG"

if [ -n "$INSTALL" ]; then
  apt install -y "$PKG"
fi

if [ -n "$TEST" ]; then
  test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js
fi
