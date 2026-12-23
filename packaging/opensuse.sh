#!/bin/sh

set -e

PROJECT=cinnamon-applet-nbfc
FAMILY=opensuse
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
    *opensuse*) ;;
    *) die "not an opensuse-family system; use --no-os-check" ;;
  esac
fi

BUILD_DIR="${TMPDIR:-/tmp}/${PROJECT}.${FAMILY}.build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SRC_DIR="$BUILD_DIR/src"




zypper -n --gpg-auto-import-keys install --no-recommends git make rpm-build

# Source tree: --source copies it into the build directory (the original is
# never modified); without --source the project is cloned from GitHub.
if [ -n "$SOURCE" ]; then
  [ -d "$SOURCE" ] || die "not a directory: $SOURCE"
  cp -a "$SOURCE" "$SRC_DIR"
else
  git clone "$REPO" "$SRC_DIR"
fi

VERSION="$("$SRC_DIR/get_version.sh")"

BUILD_DIR="$BUILD_DIR/cinnamon-applet-nbfc.rpm"

rm -rf "$BUILD_DIR"

mkdir -p "$BUILD_DIR"/BUILD "$BUILD_DIR"/RPMS "$BUILD_DIR"/SOURCES "$BUILD_DIR"/SPECS "$BUILD_DIR"/SRPMS

tar -czf "$BUILD_DIR/SOURCES/cinnamon-applet-nbfc-$VERSION.tar.gz" \
  -C "$SRC_DIR" --transform "s,^\./,cinnamon-applet-nbfc-$VERSION/," --exclude .git --exclude __pycache__ .

cat > "$BUILD_DIR/SPECS/cinnamon-applet-nbfc.spec" <<'EOF'
Name: cinnamon-applet-nbfc
Version: @VERSION@
Release: 1
Summary: Cinnamon applet for NBFC-Linux
License: GPL-3.0-or-later
URL: https://github.com/nbfc-linux/cinnamon-applet-nbfc
Packager: Benjamin Abendroth <braph93@gmx.de>
BuildArch: noarch
# No hard "Requires: cinnamon" on purpose: Tumbleweed's cinnamon (6.4.6)
# requires typelib(ICal) = 3.0, which nothing provides (Tumbleweed ships
# libical 4.0 only), so zypper cannot resolve it and would refuse to
# install this package. Keeping the rpm dependency-free makes it
# zypper-installable on Tumbleweed. Re-add the Requires once Tumbleweed's
# cinnamon is rebuilt against libical 4.
Source0: cinnamon-applet-nbfc-@VERSION@.tar.gz

%description
Cinnamon applet for NBFC-Linux

%prep
%setup -q

%install
make install DESTDIR=%{buildroot}
# fix: rpmlint W: no-documentation -- give the rpm a standard docdir
# payload mirroring the deb (copyright + changelog.gz) instead of
# duplicating LICENSE/README, which triggered rpmlint W: files-duplicate
# against the applet-dir copies.
install -d -m 755 %{buildroot}%{_docdir}/%{name}
cat > %{buildroot}%{_docdir}/%{name}/copyright <<'CEOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: cinnamon-applet-nbfc
Source: https://github.com/nbfc-linux/cinnamon-applet-nbfc

Files: *
Copyright: 2026 Benjamin Abendroth
License: GPL-3+
CEOF
cat > %{buildroot}%{_docdir}/%{name}/changelog <<CEOF
cinnamon-applet-nbfc (@VERSION@) stable; urgency=medium

  * Package built on @BUILD_DATE@.

 -- Benjamin Abendroth <braph93@gmx.de>  @RFC2822_DATE@
CEOF
gzip -9 -n %{buildroot}%{_docdir}/%{name}/changelog

%files
%{_datadir}/cinnamon/applets/nbfc-linux@localhost/*
%{_docdir}/%{name}/*
EOF

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  -e "s|@BUILD_DATE@|$(date +%F)|g" \
  -e "s|@RFC2822_DATE@|$(date -R)|g" \
  "$BUILD_DIR/SPECS/cinnamon-applet-nbfc.spec"

cat >> "$BUILD_DIR/SPECS/cinnamon-applet-nbfc.spec" <<EOF
%changelog
* $(LC_ALL=C date '+%a %b %d %Y') Benjamin Abendroth <braph93@gmx.de> - $VERSION-1
- Update to $VERSION
EOF

rpmbuild --define "_topdir $BUILD_DIR" -bb "$BUILD_DIR/SPECS/cinnamon-applet-nbfc.spec"


mkdir -p "$PACKAGE_DIR"
rm -f "$PACKAGE_DIR"/cinnamon-applet-nbfc-*.rpm

PKG="$PACKAGE_DIR/cinnamon-applet-nbfc-$VERSION-1.noarch.rpm"

cp "$BUILD_DIR"/RPMS/noarch/cinnamon-applet-nbfc-$VERSION-1.noarch.rpm "$PKG"

# The rpm intentionally declares no hard dependencies (see the note in the
# spec above): Tumbleweed's cinnamon package is currently uninstallable via
# zypper (typelib(ICal) mismatch), so a hard Requires would break installation.
if [ -n "$INSTALL" ]; then
  zypper -n install --allow-unsigned-rpm "$PKG"
fi
if [ -n "$TEST" ]; then
  test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js
fi
