#!/bin/bash

set -e

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *opensuse*) ;;
  *) echo "Not on opensuse"; exit 1 ;;
esac

zypper -n --gpg-auto-import-keys install --no-recommends \
  git \
  make \
  ruby \
  rpm-build

export PATH="$(ruby -r rubygems -e 'print Gem.user_dir')/bin:$PATH"

type fpm || {
  gem install --user-install fpm

  # Ruby 4.0 on openSUSE ships user executables suffixed with the ruby
  # flavor (fpm.ruby4.0); add a plain-named alias for PATH lookup.
  GEM_BIN="$(ruby -r rubygems -e 'print Gem.user_dir')/bin"
  SUFFIXED=$(ls "$GEM_BIN"/fpm.* 2>/dev/null | head -n1)
  if [ -n "$SUFFIXED" ]; then
    ln -sf "$SUFFIXED" "$GEM_BIN/fpm"
  fi
}

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
else
  SRC=/tmp/cinnamon-applet-nbfc-src

  rm -rf "$SRC"

  git clone https://github.com/nbfc-linux/cinnamon-applet-nbfc "$SRC"
fi

cd "$SRC"

VERSION=$(./get_version.sh)

rm -rf /tmp/cinnamon-applet-nbfc.build

make install DESTDIR=/tmp/cinnamon-applet-nbfc.build

fpm -s dir -t rpm \
  -n cinnamon-applet-nbfc \
  -v "$VERSION" \
  -a noarch \
  --license "GPL-3.0-or-later" \
  --maintainer "Benjamin Abendroth (braph93@gmx.de)" \
  --description "Cinnamon applet for NBFC-Linux" \
  --depends "cinnamon" \
  --prefix / \
  -C /tmp/cinnamon-applet-nbfc.build \
  usr

OUT_DIR="/root/$(basename "$0" .sh)/packages"

mkdir -p "$OUT_DIR"

PKG=$(ls cinnamon-applet-nbfc-*.rpm)

cp "$PKG" "$OUT_DIR"

# openSUSE Tumbleweed's cinnamon package currently requires
# typelib(ICal) = 3.0 while Tumbleweed ships libical 4.0 only (a distro
# packaging bug). Fall back to --nodeps so the applet files can still be
# verified until cinnamon is fixed upstream.
zypper -n install --allow-unsigned-rpm "$OUT_DIR/$(basename "$PKG")" || \
  rpm -Uvh --nodeps "$OUT_DIR/$(basename "$PKG")"

test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js