#!/bin/bash

DEST_DIR=/tmp/cinnamon-applet-nbfc.build

set -e

SOURCE="$(cd "$(dirname "$0")/.." && pwd)"

cat /etc/fedora-release || {
  echo "Not on fedora";
  exit 1
}

dnf install -y \
  make \
  ruby \
  rpm-build

export PATH="$(ruby -r rubygems -e 'print Gem.user_dir')/bin:$PATH"

type fpm || {
  gem install --user-install fpm
}

VERSION=$("$SOURCE/get_version.sh")

cd "$SOURCE"

rm -rf "$DEST_DIR"

make -C "$SOURCE" install DESTDIR="$DEST_DIR"

rm -f "$SOURCE"/cinnamon-applet-nbfc-*.rpm

fpm -s dir -t rpm \
  -n cinnamon-applet-nbfc \
  -v "$VERSION" \
  -a noarch \
  --license "GPL-3.0-or-later" \
  --maintainer "Benjamin Abendroth (braph93@gmx.de)" \
  --description "Cinnamon applet for NBFC-Linux" \
  --depends "cinnamon" \
  --prefix / \
  -C "$DEST_DIR" \
  usr

dnf install -y ./cinnamon-applet-nbfc-*.rpm