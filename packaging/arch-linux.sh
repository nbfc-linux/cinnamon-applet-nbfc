#!/bin/bash

set -e

SOURCE="$(cd "$(dirname "$0")/.." && pwd)"

grep -i "arch linux" /etc/os-release || {
  echo "Not on Arch Linux";
  exit 1
}

pacman -Sy

pacman -S --noconfirm --needed \
  git \
  base-devel \
  cinnamon

# makepkg refuses root and the PKGBUILD pulls its sources from GitHub, so
# everything runs as nobody against a fresh clone in /tmp.
rm -rf /tmp/nbfc-arch-src

runuser -u nobody -- git clone https://github.com/nbfc-linux/cinnamon-applet-nbfc /tmp/nbfc-arch-src

cd /tmp/nbfc-arch-src/pkgbuilds/cinnamon-applet-nbfc-git

runuser -u nobody -- makepkg -f

PACKAGE=$(ls | grep pkg.tar.zst | grep -v debug)

cp "$PACKAGE" "$SOURCE"

pacman -U --noconfirm "$PACKAGE"