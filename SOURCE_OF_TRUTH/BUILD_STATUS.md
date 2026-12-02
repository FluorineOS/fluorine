# Build status

Snapshot of the desktop visual validation build. This is a local artifact, not
a published release.

## Current artifact

| Item | Value |
| --- | --- |
| Tree version | `0.3.0` |
| ISO path | `/tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso` |
| ISO size | `1,763,125,248` bytes |
| ISO SHA-256 | `a47634427e158f92ed197476bcc6b317e129e6de1b63212afbd4598dceb9bf61` |
| `fluorine-desktop` | `0.18.1` |
| `fluorine-artwork` | `0.9.2` |
| `fluorine-keyring` | `0.0.2` |
| Published | **No** |

The build completed with `lb build` exit status 0. It was produced from a clean
live-build chroot after `lb clean`; the chroot reported the versions above.

## Static validation

| Check | Result |
| --- | --- |
| `bash tests/run-all.sh` | 23 suites, 19 passed, 0 failed, 4 skipped (companion checkouts absent), 684 checks passed |
| `fluorine-desktop/tests/run-tests.sh` | 43 passed, 0 failed |
| `fluorine-desktop/tests/design-system-test.py` | 79 contracts passed |
| `fluorine-artwork/tests/design-system-test.py` | 1,013 contracts passed |
| Visible launcher entries | 27 checked, 0 unresolved icons |

The skipped suites require sibling `fluorine-artwork`/`fluorine-desktop`
checkouts next to the ISO tree; both companion suites were run directly.

## Visual validation

The ISO was booted under QEMU UEFI with `virtio-vga` at 1920x1080 and TCG (no
KVM). Thunar rendered dark with Fluorine places icons and moss selection; the
launcher rendered one icon family at the 24px row size. Evidence and limits are
in [docs/DESKTOP_VISUAL_VALIDATION.md](../docs/DESKTOP_VISUAL_VALIDATION.md).

## Build notes

- Do not resume this live-build tree after changing `config/packages.chroot`
  without `lb clean`; stale stamps skip package installation.
- Build Debian packages from an ext4 copy, not `/mnt/c`; drvfs 0777 modes make
  debhelper execute its config files.
- Keep `VERSION` on LF in the working copy. CRLF makes the release, phase2, and
  build-config checks fail.
- The APT archive host failed TLS verification during some builds. The staged
  local packages still installed; this remains an external availability risk.

## Remaining blockers

- No KVM on this host, so validation is software-rendered and slow.
- No physical hardware validation: audio, Bluetooth, Wi-Fi, GPU acceleration,
  suspend, and multi-monitor are not covered.
- The ISO has not been published; publishing is a separate release decision.
