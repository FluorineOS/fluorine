# Build status

Snapshot of the desktop visual validation build. This is a local artifact, not
a published release.

## Current artifact

| Item | Value |
| --- | --- |
| Tree version | `0.3.0` |
| ISO path | `/tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso` |
| ISO size | `1,763,149,824` bytes |
| ISO SHA-256 | `4cafae40150048c21a38f97d96104006f84cb59c68fcb745caff93bad90f696b` |
| `fluorine-desktop` | `0.18.10` |
| `fluorine-artwork` | `0.9.3` |
| `fluorine-keyring` | `0.0.2` |
| Published | **No** |

The build completed with `lb build` exit status 0 after `lb clean`. The live
squashfs carries `fluorine-desktop 0.18.10` and `fluorine-artwork 0.9.3`; the
installed `flr-settings` shebang is LF-only. This image supersedes the phase 1
image `8ad97fd7d5f69daca4a96c12bc8ea54d1c81b3f389e7595101dfe69effb6d162`
(desktop `0.18.3`).

## Static validation

| Check | Result |
| --- | --- |
| `fluorine-desktop/tests/run-tests.sh` | 45 passed, 0 failed |
| `fluorine-desktop/tests/design-system-test.py` | 146 contracts passed with `FLUORINE_ARTWORK` set (130 desktop-only) |
| `fluorine-artwork/tests/design-system-test.py` | 1,039 contracts passed |
| Targeted ISO suites | docs links, config syntax, build config, release consistency passed |
| Visible launcher entries | 27 checked, 0 unresolved icons |

The desktop contract rejects a CR byte in any shipped text file, an
`!important` declaration in a shipped stylesheet, a notification body rule
without the three-class selector, a Settings/default and window rule other than
`880x720`, and a control-centre entry whose `Name` is not `Settings`.

## Visual validation

The ISO was booted under QEMU UEFI with `virtio-vga` at 1920x1080 and TCG (no
KVM). Captured from this image: desktop, launcher (default and a `settings`
query), Settings/Appearance, file manager, file-manager context menu, the
notification panel with DND off and on, a second workspace, the lock screen and
a two-window state. Evidence and limits are in
[docs/DESKTOP_VISUAL_VALIDATION.md](../docs/DESKTOP_VISUAL_VALIDATION.md); the
capture set is `.audit/visual/phase2/` and is scratch, not committed.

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
- The installed-system greeter and lock authentication were not exercised; the
  live medium autologins, and the lock screen was only unlocked with the live
  user's password.
- The ISO has not been published; publishing is a separate release decision.
