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

## License

GPL-3.0-or-later, see LICENSE.

The "Prebuilt packages" section is generated into this file from README.md.in
by `tools/update_readme.py` once GitHub releases exist.