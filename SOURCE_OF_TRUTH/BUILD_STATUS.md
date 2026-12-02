# Build status

Snapshot of the desktop visual validation build. This is a local artifact, not
a published release.

## Current artifact

| Item | Value |
| --- | --- |
| Tree version | `0.3.0` |
| ISO path | `/tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso` |
| ISO size | `1,763,129,344` bytes |
| ISO SHA-256 | `8ad97fd7d5f69daca4a96c12bc8ea54d1c81b3f389e7595101dfe69effb6d162` |
| `fluorine-desktop` | `0.18.3` |
| `fluorine-artwork` | `0.9.3` |
| `fluorine-keyring` | `0.0.2` |
| Published | **No** |

The build completed with `lb build` exit status 0 after `lb clean`. The live
squashfs carries `fluorine-desktop 0.18.3` and `fluorine-artwork 0.9.3`; the
installed `flr-settings` shebang is LF-only.

## Static validation

| Check | Result |
| --- | --- |
| `fluorine-desktop/tests/run-tests.sh` | 45 passed, 0 failed |
| `fluorine-desktop/tests/design-system-test.py` | 140 contracts passed |
| `fluorine-artwork/tests/design-system-test.py` | 1,039 contracts passed |
| Targeted ISO suites | docs links, config syntax, build config, release consistency passed |
| Visible launcher entries | 27 checked, 0 unresolved icons |

The new desktop contract rejects a CR byte in any shipped text file. It caught
the CRLF shebangs that shipped in the previous image.

## Visual validation

The ISO was booted under QEMU UEFI with `virtio-vga` at 1920x1080 and TCG (no
KVM). The desktop, launcher, Settings, Thunar, terminal and notification panel
were inspected from the booted image. Settings starts and renders its two-pane
layout; the previous image failed with `env: 'python3\r'`. Evidence and limits
are in [docs/DESKTOP_VISUAL_VALIDATION.md](../docs/DESKTOP_VISUAL_VALIDATION.md).

## Build notes

- Do not resume this live-build tree after changing `config/packages.chroot`
  without `lb clean`; stale stamps skip package installation.
- Build Debian packages from an ext4 copy, not `/mnt/c`; drvfs 0777 modes make
  debhelper execute its config files.
- Keep every shipped script and stylesheet LF-only. `debian/rules` strips CR
  from installed `usr/bin` files, and the desktop contract fails on a CR byte.
  `git status` may hide a CRLF working-tree file because Git normalizes it; use
  `git ls-files --eol` or the contract, not `git diff`, to check.
- The APT archive host failed TLS verification during some builds. The staged
  local packages still installed; this remains an external availability risk.

## Remaining blockers

- No KVM on this host, so validation is software-rendered and slow.
- No physical hardware validation: audio, Bluetooth, Wi-Fi, GPU acceleration,
  suspend, and multi-monitor are not covered.
- The installed-system greeter and lock authentication were not exercised on
  the live medium.
- The ISO has not been published; publishing is a separate release decision.
