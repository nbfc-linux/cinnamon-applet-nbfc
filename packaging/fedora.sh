#!/bin/bash

set -e

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *fedora*) ;;
  *) echo "Not on fedora"; exit 1 ;;
esac

dnf install -y \
  git \
  make \
  ruby \
  rpm-build

export PATH="$(ruby -r rubygems -e 'print Gem.user_dir')/bin:$PATH"

type fpm || {
  gem install --user-install fpm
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

dnf install -y "$OUT_DIR/$(basename "$PKG")"

test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js