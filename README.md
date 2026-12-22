# cinnamon-applet-nbfc

Cinnamon applet that makes NBFC-Linux (Notebook Fan Control) operable from
the panel: show fan speeds, set them manually, toggle auto mode. Modeled on
the behavior of `nbfc-xfce4-tray`.

## Requirements

- Cinnamon 5.6–6.8 (Linux Mint 21/22/23, Debian, Fedora)
- `nbfc-linux` installed and the daemon (`nbfc.service`) running

The applet drives the daemon's client CLI:

- `nbfc status --json` for the status display
- `nbfc set --speed N --fan I` for manual speeds
- `nbfc set --auto --fan I` for auto mode

## Installing

    sudo make install

installs system-wide into `/usr/share/cinnamon/applets/`; override with
`datadir=` or `DESTDIR=` (e.g. `make install DESTDIR=$HOME/.local` for a
per-user install); removal via `sudo make uninstall`. Activation stays per
user: add the applet via right-click on the panel → "Add applets to the
panel", then enable "NBFC Linux".

## Prebuilt packages

| Operating System        | Download                       | Command                                                                            |
|-------------------------|--------------------------------|------------------------------------------------------------------------------------
| Arch Linux              | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/arch-linux-cinnamon-applet-nbfc-git-1.0.0-1-any.pkg.tar.zst)       | `sudo pacman -U ./arch-linux-cinnamon-applet-nbfc-git-1.0.0-1-any.pkg.tar.zst`                                             |
| Debian Trixie           | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/debian-trixie-cinnamon-applet-nbfc_1.0.0_all.deb)   | `sudo apt install ./debian-trixie-cinnamon-applet-nbfc_1.0.0_all.deb`                                       |
| Debian Bookworm         | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/debian-bookworm-cinnamon-applet-nbfc_1.0.0_all.deb) | `sudo apt install ./debian-bookworm-cinnamon-applet-nbfc_1.0.0_all.deb`                                     |
| Ubuntu Resolute         | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/ubuntu-resolute-cinnamon-applet-nbfc_1.0.0_all.deb) | `sudo apt install ./ubuntu-resolute-cinnamon-applet-nbfc_1.0.0_all.deb`                                     |
| Ubuntu Noble            | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/ubuntu-noble-cinnamon-applet-nbfc_1.0.0_all.deb)    | `sudo apt install ./ubuntu-noble-cinnamon-applet-nbfc_1.0.0_all.deb`                                        |
| Ubuntu Jammy            | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/ubuntu-jammy-cinnamon-applet-nbfc_1.0.0_all.deb)    | `sudo apt install ./ubuntu-jammy-cinnamon-applet-nbfc_1.0.0_all.deb`                                        |
| Linux Mint 22 (Wilma)   | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/linux-mint-22-cinnamon-applet-nbfc_1.0.0_all.deb)   | `sudo apt install ./linux-mint-22-cinnamon-applet-nbfc_1.0.0_all.deb`                                       |
| Linux Mint 21 (Vanessa) | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/linux-mint-21-cinnamon-applet-nbfc_1.0.0_all.deb)   | `sudo apt install ./linux-mint-21-cinnamon-applet-nbfc_1.0.0_all.deb`                                       |
| Fedora 45               | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/fedora-45-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm)       | `sudo dnf install ./fedora-45-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm`                                           |
| Fedora 44               | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/fedora-44-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm)       | `sudo dnf install ./fedora-44-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm`                                           |
| Fedora 43               | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/fedora-43-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm)       | `sudo dnf install ./fedora-43-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm`                                           |
| OpenSuse (Tumbleweed)   | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/opensuse-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm)        | `sudo zypper install ./opensuse-cinnamon-applet-nbfc-1.0.0-1.noarch.rpm`                                         |
| Void Linux              | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/void-cinnamon-applet-nbfc-1.0.0_1.x86_64.xbps)            | `sudo xbps-rindex -a ./void-cinnamon-applet-nbfc-1.0.0_1.x86_64.xbps && sudo xbps-install -y -R . void-cinnamon-applet-nbfc-1.0.0_1.x86_64.xbps` |
| Alpine Linux            | [1.0.0](https://github.com/nbfc-linux/cinnamon-applet-nbfc/releases/download/1.0.0/alpine-cinnamon-applet-nbfc-1.0.0-r0.apk)          | `sudo apk add --allow-untrusted ./alpine-cinnamon-applet-nbfc-1.0.0-r0.apk`                                |

- Arch Linux: Package is available via the Arch User Repository: `yay -S cinnamon-applet-nbfc`

## License

GPL-3.0-or-later, see LICENSE.
