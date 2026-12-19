#!/bin/bash

set -e

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *arch*) ;;
  *) echo "Not on arch"; exit 1 ;;
esac

# makepkg refuses root and the PKGBUILD pulls its sources from GitHub, so
# everything runs as nobody against a fresh clone in /tmp.
rm -rf /tmp/nbfc-arch-src

runuser -u nobody -- git clone https://github.com/nbfc-linux/cinnamon-applet-nbfc /tmp/nbfc-arch-src

cd /tmp/nbfc-arch-src/pkgbuilds/cinnamon-applet-nbfc-git

runuser -u nobody -- makepkg -f

pacman -Sy

pacman -S --noconfirm --needed cinnamon

PACKAGE=$(ls | grep pkg.tar.zst | grep -v debug)

OUT_DIR="/root/$(basename "$0" .sh)/packages"

mkdir -p "$OUT_DIR"

cp "$PACKAGE" "$OUT_DIR"

pacman -U --noconfirm "$OUT_DIR/$(basename "$PACKAGE")"

test -f /usr/share/cinnamon/applets/nbfc-linux@localhost/applet.js