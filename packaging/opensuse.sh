#!/bin/bash

set -e

cd "$(dirname "$0")"

REPO=https://github.com/nbfc-linux/cinnamon-applet-nbfc
SRC_DIR=/tmp/cinnamon-applet-nbfc
OUT_DIR="/root/$(basename "$0" .sh)/packages"

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *opensuse*) ;;
  *) echo "Not on opensuse"; exit 1 ;;
esac

zypper -n --gpg-auto-import-keys install --no-recommends git make rpm-build

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC_DIR="$1"
else
  rm -rf "$SRC_DIR"
  git clone "$REPO" "$SRC_DIR"
fi

VERSION="$("$SRC_DIR/get_version.sh")"

BUILD_DIR=/tmp/cinnamon-applet-nbfc.rpm

rm -rf "$BUILD_DIR"

mkdir -p "$BUILD_DIR"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}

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

rm -rf "$OUT_DIR"

mkdir -p "$OUT_DIR"

PKG="$OUT_DIR/cinnamon-applet-nbfc-$VERSION-1.noarch.rpm"

cp "$BUILD_DIR"/RPMS/noarch/cinnamon-applet-nbfc-$VERSION-1.noarch.rpm "$PKG"

# The rpm intentionally declares no hard dependencies (see the note in the
# spec above): Tumbleweed's cinnamon package is currently uninstallable via
# zypper (typelib(ICal) mismatch), so a hard Requires would break installation.
zypper -n install --allow-unsigned-rpm "$PKG"

test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js
