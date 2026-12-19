# Testing

## Distributions
Test the package on every distribution nbfc-linux releases for:

- Debian Bookworm, Debian Trixie
- Ubuntu Jammy, Noble, Resolute
- Linux Mint 21, 22
- Fedora 43, 44, 45
- openSUSE
- Arch Linux (rolling)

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
A fake nbfc server is available for testing at
http://github.com/nbfc-linux/nbfc-lib