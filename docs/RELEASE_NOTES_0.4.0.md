# FluorineOS 0.4.0

Release date: 2026-12-06
Architecture: amd64
Base: Debian 13 (trixie)

## Overview

FluorineOS 0.4.0 is the first release built from the current desktop package
set. The 0.3.0 image shipped `fluorine-desktop` 0.17.0, `fluorine-artwork`
0.8.2 and `fluorine-keyring` 0.0.2; this image ships 0.18.14, 0.9.4 and 0.0.4,
so the desktop work documented in the repository since that image is finally in
the installable medium. The live image keeps the Hyprland session, the offline
Calamares installer, and the signed package archive.

Packages in this image:

| Package | Version |
| --- | --- |
| `fluorine-desktop` | 0.18.14 |
| `fluorine-artwork` | 0.9.4 |
| `fluorine-keyring` | 0.0.4 |

## Major improvements

- One visual system. `fluorine-artwork` now carries `theme/tokens.css` and
  `theme/tokens.json` as the single semantic source for the eleven surface
  colours, the 2px accent focus ring, and the motion scale. GTK 3, GTK 4,
  Qt, SwayNC, Waybar, Fuzzel, the lock screen and the installer import or
  mirror those values instead of repeating hex literals.
- Six theme packs ship under `/usr/share/fluorineos/themes` (arctic, aurora,
  ember, fluorine, graphite, obsidian), and one theme switch now reaches the
  store, settings, launcher, bar and notification surfaces together.
- The icon theme is complete for the applications the image installs: places,
  application, action and status glyphs are drawn on one grid by
  `tests/design-system-test.py`, which regenerates and compares the set.

## New functionality

- `flr-store` renders its window before it queries the package sources, queries
  each source once instead of once per row, and only offers Launch for software
  that is installed.
- The Bluetooth window's scan fills the available-device list with discovered,
  unpaired hardware and reports adapter failures instead of staying silent.
- Screen recording through `wf-recorder`, clipboard selection persistence, CJK
  fonts with opt-in Fcitx5 engines, and battery detection that follows any
  `BAT*` device rather than assuming `BAT0`.
- Firefox runs on its native Wayland backend.
- Waybar gained a persistent notification bell, a system tray, and clickable
  network, Bluetooth and power-profile controls on one flat 38 px grid.

## Desktop and UX improvements

- The notification centre has a shipped 360 px layout; body text uses the
  primary text colour at full opacity, and the focus ring is 2 px with a 2 px
  offset across entries, buttons, switches, menus, tabs and sidebar rows.
- Settings and the store open at 880x720, and the control-centre entry is named
  "Settings" so an exact query opens it first.
- The launcher uses the shared UI typeface at a 24 px row height, with one main
  category per launcher entry.
- Kitty now asks before closing a window with a running process.

## Security improvements

- Security updates install unattended from `trixie-security` only, with no
  automatic reboot; `flr-update` remains the interactive path for everything
  else.
- The archive source and package pin are package content of
  `fluorine-keyring`, pinning the FluorineOS archive to the signed identity
  instead of competing with Debian at the default priority.
- The journal is persistent and capped at 200 MiB, so the log that explains a
  failed boot survives the reboot.
- Bluetooth is no longer enabled at boot, while `org.bluez` stays D-Bus
  activatable so the manager still starts on first use.

## Reliability improvements

- The image build refuses to publish an image whose package versions differ
  from the staged `.deb` files, and the release workflow compares the built
  ISO's components with the same staging.
- A staged-package parity suite compares every staged `.deb` payload with the
  source tree that produces it, file by file, which is how this release found
  and fixed a desktop package that was eight files behind its tree.
- The Waybar power module refreshes on a signal from `flr-power` and both
  status modules moved from 10 s and 30 s polling to a 300 s safety timer:
  measured, 60,480 process executions and about 87 s of CPU per day became
  2,592 and about 3.9 s.
- Two GTK stylesheet fixes stop SwayNC from rejecting notification body rules,
  and the store, settings and sync windows share one CSS block.

## Installation and system improvements

- Firmware, microcode, VA-API, Vulkan, mDNS, `upower`, `orca`, `fcitx5`,
  `squashfs-tools` and `os-prober` are declared explicitly in the package
  lists instead of being inherited from a Recommends or a metapackage.
- The Calamares branding reports 0.4.0, and the image identity
  (`/etc/os-release`, `/etc/issue`, ISO label) is generated from `VERSION` on
  every build.
- The live GRUB menu carries the branded theme and a Safe Graphics entry for
  GPUs without a working hardware renderer.

## Known issues

- Secure Boot is not supported. Neither the medium nor the installed system is
  signed; Secure Boot must be disabled in firmware.
- The installer requires UEFI; there is no BIOS/CSM path.
- Encrypted installs use LUKS1, because GRUB 2.12 cannot derive an Argon2id
  keyslot.
- No web browser, office suite or media editor ships; `flr-store` covers those
  roles.
- CJK input is installed but not started by default; create
  `~/.config/fluorine/enable-fcitx5` to enable it at login.
- No AppArmor profiles, no Secret Service provider, and snapshots are not
  offered in the GRUB menu.
- Hardware validation (Wi-Fi, Bluetooth, audio, suspend, GPU acceleration,
  multi-monitor) has not been performed on physical machines for this release.
- The full-disk install gate was not executed for this build; see
  "Qualification" below.

## Compatibility

| Item | Requirement |
| --- | --- |
| Firmware | UEFI, Secure Boot disabled |
| Architecture | amd64 (x86-64) |
| Graphics | Intel, AMD, or NVIDIA through `nouveau`; Mesa VA-API and Vulkan drivers ship |
| Storage | 25 GB recommended for the installer's default layout; Btrfs with snapshots supported |
| Memory | 4 GB or more for a comfortable session |
| Network | Not required to install; required for updates |

## Installation

1. Write the image to a USB device:

   ```sh
   sudo dd if=FluorineOS-0.4.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```

2. Boot the medium in UEFI mode with Secure Boot disabled.
3. Start the installer from the desktop entry, or run `calamares` in a terminal.
4. Follow the offline installer; no network is required to install.
5. Reboot into the installed system and sign in as the account created during
   installation.

Existing installations upgrade in place:

```sh
apt update
apt upgrade
```

## Verification

```sh
sha256sum -c FluorineOS-0.4.0-amd64.iso.sha256
```

The checksum and image size are published with the release assets and in the
repository `README.md`.

## Qualification

The published image was built from commit `2eabfb3` and passed the gates this
repository runs before upload: the UEFI firmware handoff under OVMF, a headless
live boot that reaches `graphical.target` with no kernel panic or squashfs
error, and a component check that compares all seven version sources in the
image with `VERSION`, plus the three staged packages with the versions the image
ships. Both boot gates ran under software emulation, without KVM or a display.

The interactive desktop session, the Calamares install flow and the installed
system were not exercised for this build: this environment has no display and
no hardware-assisted virtualisation, so an automated install cannot be driven.
The installer configuration, the module sequence and the package contents are
covered by the static validation suites (28 suites, 1,096 checks). Treat the
install flow as untested for this release and report anything unexpected.
