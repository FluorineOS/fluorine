# FluorineOS project context

FluorineOS is a Debian 13 (`trixie`) workstation distribution built around the
Hyprland 0.55+ Wayland compositor. It is delivered as a live ISO with an
offline Calamares installer; it is not a general-purpose Debian remix and it
does not install a second desktop environment.

## What ships

| Layer | Implementation |
| --- | --- |
| Base | Debian 13 `trixie`, amd64, `main contrib non-free-firmware` |
| Session | Hyprland 0.55+ from `trixie-backports`, configured in Lua |
| Login | `greetd` + `tuigreet` |
| Bar | Waybar |
| Launcher | Fuzzel |
| Notifications | SwayNotificationCenter |
| Terminal | Kitty with JetBrains Mono |
| Files | Thunar |
| Audio | PipeWire + WirePlumber |
| Installer | Calamares, offline, from the live medium |

## Repositories

| Repository | Owns |
| --- | --- |
| `FluorineOS/fluorine` | live-build tree, ISO documentation, validation scripts, installer configuration |
| `FluorineOS/fluorine-desktop` | Hyprland, Waybar, Fuzzel, SwayNC, application configuration, `flr-*` utilities |
| `FluorineOS/fluorine-artwork` | icon theme, GTK/Qt themes, wallpapers, Calamares branding |
| `FluorineOS/fluorine-keyring` | archive signing key and APT source definition |

Changes to desktop behaviour belong in `fluorine-desktop`. Changes to a token,
glyph, or widget stylesheet belong in `fluorine-artwork`. The ISO repository
only stages built packages and documents the image; it does not carry a second
copy of desktop configuration.

## Visual identity

The desktop is called **AMOLED Void**: true black canvas, carbon raised
surfaces, one-pixel hairlines, square geometry, Space Grotesk type, and a single
lime accent used for the current focus or primary action. The complete contract
is [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md); the image-facing summary is
[`docs/DESIGN_SYSTEM.md`](../docs/DESIGN_SYSTEM.md).

The visual target is one coherent family across GTK, Qt, the shell, and the
launcher. A surface that is light, rounded, shadowed, or drawn from an unrelated
icon family is a defect even when it is functional.

The values are governed by `fluorine-artwork/theme/tokens.css` and
`tokens.json`; the cross-surface rules are in
[`MOTION_AND_INTERACTION.md`](MOTION_AND_INTERACTION.md),
[`APPLICATION_INTEGRATION.md`](APPLICATION_INTEGRATION.md),
[`DESKTOP_UX_STANDARDS.md`](DESKTOP_UX_STANDARDS.md), and
[`VISUAL_REGRESSION_PLAN.md`](VISUAL_REGRESSION_PLAN.md).

## Build and validation

The image is built with `live-build` from a native ext4 workspace. Companion
packages are built with `dpkg-buildpackage` and staged in
`config/packages.chroot`. Real rendering is checked by booting the produced ISO
in QEMU with UEFI firmware and a `virtio-vga` display; static contracts alone do
not prove GTK, Pango, Waybar, or Fuzzel output.

Do not publish an ISO or a release from this tree without an explicit release
decision. The validation ISO is a local artifact. Reduced motion is a session
preference applied by `flr-config` to Hyprland, GTK and SwayNC; it is not a
compositor-only switch.

## Constraints

- Do not replace Hyprland, Waybar, Fuzzel, or Thunar with another stack.
- Do not add a second icon family or a second accent colour.
- Do not redesign the website or installer flow as part of desktop work.
- Do not remove working functionality to make a visual test pass.
- Do not claim a visual fix without inspecting a screenshot from a booted image.
