# FluorineOS

`Debian 13 Trixie | Hyprland 0.55+ | x86_64`

FluorineOS is a Debian 13 workstation distribution with the Hyprland 0.55 Wayland compositor
and an offline Calamares installer.

[Website][website] | [Release 0.3.0][releasetag] | [APT Repository][apt] | [Issues][issues] | [CI][ci]

## Download and Verify

Official release ISO images and cryptographic checksums are published through GitHub
releases.

| Item | Value |
| --- | --- |
| Release version | `0.3.0` |
| Image file | [`FluorineOS-0.3.0-amd64.iso`][iso] |
| Checksum file | [`FluorineOS-0.3.0-amd64.iso.sha256`][sum] |
| Release page | [FluorineOS Releases][releases] |
| Image size | `1763039232` bytes (1.64 GiB) |
| SHA-256 | `f6668c7f866b2cafa14e86114dc0ef1c8e6b405fd63fd65460fde2ea8997ba7c` |

Download both files, then verify cryptographic integrity:

```sh
curl -LO https://github.com/FluorineOS/fluorine/releases/download/v0.3.0/FluorineOS-0.3.0-amd64.iso
curl -LO https://github.com/FluorineOS/fluorine/releases/download/v0.3.0/FluorineOS-0.3.0-amd64.iso.sha256
sha256sum -c FluorineOS-0.3.0-amd64.iso.sha256
```

The command prints `OK` when the image matches the digest above.

```text
Debian 13 Trixie
  -> live-build + amd64
  -> Hyprland 0.55+ on trixie-backports
  -> FluorineOS desktop packages
  -> Calamares live installer
```

## Architecture

FluorineOS builds directly on Debian 13 (`trixie`) with Hyprland pinned from the official
`trixie-backports` suite.

| Component | Upstream Package | Role |
| --- | --- | --- |
| Base OS | Debian 13 (`trixie`) | Package ecosystem and core system libraries |
| Compositor | Hyprland `0.55+` | Wayland tiling window manager configured in Lua |
| Display manager | `greetd` + `tuigreet` | Minimal console login launcher |
| Status bar | Waybar | Top bar with workspace indicator and system monitors |
| Application menu | Fuzzel | Wayland desktop application launcher |
| Notification daemon | `sway-notification-center` | Notification center and control panel |
| Terminal | Kitty | Fast terminal emulator using JetBrains Mono |
| Audio | PipeWire + WirePlumber | System audio server and media routing |
| Memory management | ZRAM (`zstd`) | Compressed in-memory swap device |
| Firewall | `ufw` | Default active state host firewall |

## Release Packages

| Package | Version | Contents |
| --- | --- | --- |
| `fluorine-desktop` | `0.18.10` | Hyprland configuration and `flr-*` utilities |
| `fluorine-artwork` | `0.9.3` | Wallpapers, icons, themes, and Calamares branding |
| `fluorine-keyring` | `0.0.2` | Signing key and APT source definition |

## Design Tokens

The semantic source is `fluorine-artwork/theme/tokens.css`, imported by GTK 3,
GTK 4, Waybar, SwayNC and the Flr applications. `theme/tokens.json` mirrors the
same values for Hyprland, Fuzzel, hyprlock, Kitty and Qt, and the contracts fail
when a surface uses a colour outside it.

| Token | Hex | Role |
| --- | --- | --- |
| Void canvas | `#000000` | Desktop, terminal, and application background |
| Raised carbon | `#0A0D10` | Panels, cards, popovers, and bars |
| Inactive border | `#1C2229` | 1.5px hairline borders on unfocused windows |
| Reactive lime | `#B4F03A` | Focus indicator, active borders, and primary actions |
| Deep moss | `#2A3812` | Text selection and active row background |
| Primary text | `#E2E8F0` | High-contrast body text and icons |
| Muted text | `#8B949E` | Secondary descriptions and disabled labels |

## Keybindings

Default shortcuts are bound in `~/.config/hypr/hyprland.lua`:

### Applications

| Shortcut | Action |
| --- | --- |
| `SUPER + Return` | Launch Kitty terminal emulator |
| `SUPER + D` | Launch Fuzzel application launcher |
| `SUPER + E` | Launch Thunar file manager |
| `SUPER + S` | Open the application hub (`flr-store`) |
| `SUPER + comma` | Open the settings panel (`flr-settings`) |
| `SUPER + M` | Open the workstation mode picker (`flr-mode`) |

### Window Management

| Shortcut | Action |
| --- | --- |
| `SUPER + Q` | Close active window |
| `SUPER + V` | Toggle floating mode on active window |
| `SUPER + F` | Toggle fullscreen mode on active window |
| `SUPER + Arrow keys` | Move focus in that direction |
| `SUPER + H` / `J` / `K` / `;` | Move focus left, down, up, right |
| `SUPER + Shift + Arrow keys` | Swap the active window with its neighbour |
| `SUPER + Alt + Arrow keys` | Resize the active window by 40 pixels |
| `SUPER + P` | Toggle pseudo-tiling for the active window |
| `SUPER + T` | Flip the dwindle split axis |

### Workspaces

| Shortcut | Action |
| --- | --- |
| `SUPER + 1..9` | Switch to workspace 1 through 9 |
| `SUPER + 0` | Switch to workspace 10 |
| `SUPER + Shift + 1..9` | Move active window to workspace 1 through 9 |
| `SUPER + Tab` / `SUPER + Shift + Tab` | Cycle workspaces forward or backward |
| `SUPER + Scroll` | Walk through existing workspaces |

### Utilities

| Shortcut | Action |
| --- | --- |
| `SUPER + C` | Pick an entry from clipboard history |
| `SUPER + Shift + S` | Capture an interactive area (`flr-shot`) |
| `SUPER + Shift + R` | Record a screen region (`flr-record` in Kitty; Ctrl+C stops) |
| `SUPER + Shift + N` | Cycle the display shader |
| `SUPER + W` | Open the wallpaper picker (`flr-wall`) |
| `SUPER + /` | Display keybindings (`flr-keys`) |
| `SUPER + Escape` | Open the system menu (`flr-ctl`) |
| `SUPER + L` | Lock the workstation (`hyprlock`) |
| `SUPER + N` | Open the notification centre |
| `Print` | Capture the whole screen |

## Installation

On the live desktop, `SUPER + Escape` opens the system menu and `SUPER + D` opens
the launcher; both list `Install FluorineOS`. Neither entry exists on an
installed system. No desktop icon is shipped, because Hyprland draws no desktop.

### Hardware Requirements

| Component | Minimum | Recommended |
| --- | --- | --- |
| Processor | x86_64 dual-core | x86_64 quad-core or better |
| Memory | 4 GB RAM | 8 GB RAM or more |
| Storage | 20 GB free disk | 50 GB NVMe or SSD |
| Firmware | UEFI 64-bit | UEFI 64-bit |
| Graphics | DRM/KMS compatible GPU | Intel, AMD, or NVIDIA through nouveau only; no proprietary driver ships |

The image ships a `grub-efi` bootloader only, so a machine that boots in legacy
BIOS mode cannot start it. Secure Boot must be disabled: neither the medium nor
the installed system has a signed boot chain.

### Flashing to USB

Write the verified ISO image to a USB flash drive using `dd`:

```sh
sudo dd if=FluorineOS-0.3.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Replace `/dev/sdX` with the target block device node.

## Known limitations

| Limitation | Consequence |
| --- | --- |
| Secure Boot unsupported | Firmware with Secure Boot enabled refuses the medium and the installed disk |
| UEFI only | No BIOS/CSM boot path |
| LUKS1 only | LUKS2 cannot be unlocked by the GRUB that Debian 13 ships |
| Hibernation unsupported | Suspend-to-disk does not resume; suspend-to-RAM and zram work |
| Snapshots not bootable | Rollback runs from the running system or the live medium |
| No web browser | A clicked link opens nothing until a browser is installed from `flr-store` |

`docs/KNOWN_ISSUES.md` lists the rest, separated into design limits and behaviour
that has not been validated.

## QEMU Testing

Test the live ISO image using QEMU with UEFI firmware:

```sh
qemu-system-x86_64 \
  -enable-kvm \
  -m 4G \
  -smp 4 \
  -bios /usr/share/ovmf/OVMF.fd \
  -vga none \
  -device virtio-vga \
  -display gtk \
  -cdrom FluorineOS-0.3.0-amd64.iso
```

The GTK display uses no 3D acceleration by default, including under WSLg.
On a native Linux host with working GTK OpenGL, the launch scripts can opt in
with `FLUORINEOS_QEMU_GL=1`; that option is refused under WSLg.

For the operating system's explicit software-rendering recovery path, boot
the VM and select **FluorineOS (Safe Graphics / VM Software Render)**:

```sh
qemu-system-x86_64 \
  -m 4G \
  -smp 4 \
  -bios /usr/share/ovmf/OVMF.fd \
  -vga std \
  -display gtk \
  -cdrom FluorineOS-0.3.0-amd64.iso
```

## Repositories

| Repository | Purpose | Format |
| --- | --- | --- |
| [`fluorine`][main] | Primary ISO and live-build monorepo | ISO image |
| [`fluorine-desktop`][desktop] | Hyprland configuration, themes, and `flr-*` tools | Debian package |
| [`fluorine-artwork`][artwork] | AMOLED wallpapers, Plymouth splash, branding assets | Debian package |
| [`fluorine-keyring`][keyring] | Signing keyring and APT sources configuration | Debian package |
| [`apt-repo`][apt] | Signed static reprepro package archive | APT source |
| [`fluorine-website`][websiterepo] | Official web portal and documentation interface | Web application |

## Building from Source

The build requires Debian 13 (`trixie`) on `amd64` and the live-build toolchain:

```sh
sudo apt-get update
sudo apt-get install -y live-build debootstrap xorriso squashfs-tools \
    isolinux syslinux-efi grub-efi-amd64-bin grub-pc-bin mtools dosfstools git sudo
```

Clone the repository and run the build scripts. `auto/config` applies the
`trixie-backports` archive, the APT pin, and the FluorineOS package set, and `auto/build`
assembles the image:

```sh
git clone https://github.com/FluorineOS/fluorine.git
cd fluorine
sudo ./auto/config
sudo ./auto/build
```

The image is written to the repository root as
`FluorineOS-<version>-amd64.hybrid.iso`, with the version label from `VERSION`. Set
`FLUORINE_VERSION` to build a different version label.

## Documentation

| Document | Covers |
| --- | --- |
| [Installation](docs/INSTALL.md) | Requirements, medium, installer walkthrough, encryption and Secure Boot limits |
| [Known issues](docs/KNOWN_ISSUES.md) | Design limits and behaviour that has not been validated |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Diagnosis, `flr-doctor`, evidence for a bug report |
| [Hardware support](docs/HARDWARE.md) | Firmware, drivers, device classes, unverified areas |
| [Settings](docs/SETTINGS.md) | Every configuration surface, the component behind it, and its limits |
| [Customization](docs/CUSTOMIZATION.md) | Which files are yours, the Hyprland override layer, and safe default merging |
| [Upgrades](docs/UPGRADES.md) | What package upgrades own, configuration validation, and release migration rules |
| [Accessibility](docs/ACCESSIBILITY.md) | Keyboard operation, screen reader status, contrast, scaling, reduced motion, and known barriers |
| [Offline behaviour](docs/OFFLINE.md) | Local desktop operation, offline installer, and how package tools report a missing network |
| [Live environment](docs/LIVE.md) | Autologin, installer entry points, persistence, and what the installer removes from the target |
| [Maintenance](docs/MAINTENANCE.md) | Updates, snapshots, rollback, recovery runbook |
| [Security](docs/SECURITY.md) and [Privacy](docs/PRIVACY.md) | Defaults, firewall, privilege boundaries, network traffic |
| [Dependencies](docs/DEPENDENCIES.md) | Packages, APT sources, signing key, CI actions, licensing, supply-chain risks |
| [Security policy](SECURITY.md) | How to report a vulnerability privately |
| [Documentation index](docs/INDEX.md) | Every document in the tree |
| [Source of truth](SOURCE_OF_TRUTH/PROJECT_CONTEXT.md) | Project context, design invariants, architecture gotchas, build status, and the visual test plan |
| [Experience audit](SOURCE_OF_TRUTH/EXPERIENCE_AUDIT.md) | Findings, root causes, fixes and the remaining product-quality debt |
| [Motion and interaction](SOURCE_OF_TRUTH/MOTION_AND_INTERACTION.md) | Timing scale, easing, reduced motion and interaction states |
| [Application integration](SOURCE_OF_TRUTH/APPLICATION_INTEGRATION.md) | GTK/Qt palette, tokens, icons, window rules and a new-app checklist |
| [Desktop UX standards](SOURCE_OF_TRUTH/DESKTOP_UX_STANDARDS.md) | Shell, launcher, windows, notifications, settings and accessibility behaviour |
| [Visual regression plan](SOURCE_OF_TRUTH/VISUAL_REGRESSION_PLAN.md) | Screenshot matrix, build/boot gates and evidence rules |
| [UI change checklist](SOURCE_OF_TRUTH/UI_CHANGE_CHECKLIST.md) | Mandatory pre-merge checks for any new desktop surface |
| [Phase 2 refinement](SOURCE_OF_TRUTH/PHASE2_REFINEMENT.md) | Defect register, verification evidence and remaining quality debt |
| [Building](docs/BUILD.md) and [Contributing](docs/CONTRIBUTING.md) | Build architecture, dependencies, contribution workflow |

## License

FluorineOS is open-source software released under the MIT License. See [`LICENSE`](LICENSE)
for the full text.

[website]: https://fluorineos.pages.dev
[websiterepo]: https://github.com/FluorineOS/fluorine-website
[main]: https://github.com/FluorineOS/fluorine
[releases]: https://github.com/FluorineOS/fluorine/releases/latest
[releasetag]: https://github.com/FluorineOS/fluorine/releases/tag/v0.3.0
[iso]: https://github.com/FluorineOS/fluorine/releases/download/v0.3.0/FluorineOS-0.3.0-amd64.iso
[sum]: https://github.com/FluorineOS/fluorine/releases/download/v0.3.0/FluorineOS-0.3.0-amd64.iso.sha256
[apt]: https://fluorineos.github.io/apt-repo
[issues]: https://github.com/FluorineOS/fluorine/issues
[ci]: https://github.com/FluorineOS/fluorine/actions/workflows/validation.yml
[desktop]: https://github.com/FluorineOS/fluorine-desktop
[artwork]: https://github.com/FluorineOS/fluorine-artwork
[keyring]: https://github.com/FluorineOS/fluorine-keyring
