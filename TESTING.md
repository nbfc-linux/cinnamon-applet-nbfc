# Testing

## Distributions

Test on every distribution nbfc-linux ships packages for:

- Arch Linux
- Debian Bookworm
- Debian Trixie
- Ubuntu Jammy
- Ubuntu Noble
- Ubuntu Resolute
- Linux Mint 21
- Linux Mint 22
- Fedora 43
- Fedora 44
- Fedora 45
- openSUSE Tumbleweed
- Void Linux
- Alpine Linux

On each: install the package, enable the applet, and verify it loads and the
menu works on the supported Cinnamon versions (5.6-6.8).

## Functional tests

- Daemon contract: `nbfc status --json` renders one row per fan (name, speed,
  auto); dragging a slider or toggling auto issues exactly one
  `nbfc set` command per user action; a stopped daemon surfaces an error in
  the menu instead of failing silently.
- UI: slider position, auto toggle state and the panel icon stay in sync with
  the daemon; a fan hotplug rebuilds the menu rows.

## Fake daemon

The fake daemon `fake_nbfc_server.py` lives in the
[nbfc-lib](https://github.com/nbfc-linux/nbfc-lib) repository:

    python3 fake_nbfc_server.py --fan=cpu --fan=gpu
