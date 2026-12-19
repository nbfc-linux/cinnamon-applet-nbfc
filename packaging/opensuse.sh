#!/bin/bash

DEST_DIR=/tmp/cinnamon-applet-nbfc.build

set -e

SOURCE="$(cd "$(dirname "$0")/.." && pwd)"

grep -i suse /etc/os-release || {
  echo "Not on Open Suse";
  exit 1
}

zypper -n --gpg-auto-import-keys install --no-recommends \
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

zypper -n install --allow-unsigned-rpm ./cinnamon-applet-nbfc-*.rpm