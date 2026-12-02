# Desktop visual validation

Validation of the AMOLED Void desktop changes on a booted live ISO. This is a
record of what was observed, not a claim that the whole release plan passed.

## Build under test

| Item | Value |
| --- | --- |
| Tree version | `0.3.0` |
| ISO | `/tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso` |
| Size | `1,763,125,248` bytes |
| SHA-256 | `a47634427e158f92ed197476bcc6b317e129e6de1b63212afbd4598dceb9bf61` |
| `fluorine-desktop` | `0.18.1` |
| `fluorine-artwork` | `0.9.2` |

The ISO was booted with UEFI firmware (`OVMF`), a `virtio-vga` display at
1920x1080, four TCG vCPUs, and no KVM. This host has no `/dev/kvm`, so the guest
is software-rendered and GPU-specific behaviour is not covered.

## Before

The previous image (SHA-256 `dd166f14…`, desktop `0.18.0`, artwork `0.9.0`)
showed:

- Thunar with a light Adwaita header, content, sidebar, and blue selection
  against the AMOLED desktop.
- A launcher mixing small monochrome glyphs and larger application icons.
  Bluetooth Adapters and Displays fell back to Adwaita's blue icons.
- Fuzzel rows rendering the 24px icon sources at roughly 16px.

Evidence: `.audit/qemu-boot4.png`, `.audit/qemu-launcher.png`,
`.audit/qemu-thunar-typed.png`.

## Changes validated

- GTK 3 selects `Adwaita-dark`; GTK 4 keeps `Adwaita` with the dark preference.
- Every visible launcher entry resolves inside the Fluorine icon theme.
- The places context now supplies folder, home, trash, network, and drive
  glyphs; GTK rows and views use moss instead of Adwaita blue.
- Fuzzel uses a 24px line height, which is the row's icon-size control.
- Blueman, wdisplays, Help, the installer, removable media, Qt settings, and
  Xarchiver have application glyphs without overwriting shell status icons.

## After

| Check | Result | Evidence |
| --- | --- | --- |
| Bar and workspaces | 38px bar, 16px status glyphs, lime active workspace, bell before power | `.audit/qemu-final-desktop.png` |
| Launcher geometry | 10 rows, 8px padding, square frame, `Apps > ` prompt | `.audit/qemu-final-launcher.png` |
| Launcher icons | One Fluorine family, approximately 22px optical size in a 24px box; Bluetooth Adapters, Manager, Displays, btop++, File Roller, Store, Sync, Settings and Calculator all show Fluorine artwork | `.audit/qemu-final-launcher.png` |
| GTK 3 | Thunar header, content, sidebar and menus are carbon/dark | `.audit/qemu-final-thunar3.png` |
| Places icons | Folder, home, trash, computer, drive and network are white/lime Fluorine glyphs; no blue Adwaita folder set | `.audit/qemu-final-thunar3.png` |
| Selection | Thunar places row uses moss with light text, not blue | `.audit/qemu-final-thunar3.png` |
| Terminal | Kitty remains dark with readable text (previous boot; no terminal code changed) | `.audit/qemu-terminal2.png` |

The 27 visible desktop entries were also checked against the generated theme:
`0` unresolved names, including Bluetooth Adapters, Displays, Volume Control,
Qt5/Qt6 Settings, Removable Drives and Media, Xarchiver, Vim and Help.

## Remaining observations

- The wallpaper wordmark is a deliberately blocky pixel wordmark. At 1920x1080
  it reads as low-resolution rather than crisp; the alternate grid, hex, topo
  and `wall2`/`wall3` wallpapers are available if that is not the intent.
- The first-boot notification sits against the right screen edge and wraps
  "Install FluorineOS" across two lines. It is readable, but the line break is
  tight.
- One three-window tiling capture showed a dashed lime segment on the active
  window's bottom border. A repeat capture after the windows settled showed a
  solid border; this is not reproduced consistently and is treated as a
  QEMU/screendump artifact until it is seen on hardware.
- The lock screen was observed once during an idle period. It is dark and
  square with the large clock and wordmark, but this pass did not exercise
  unlock, authentication failure, or multi-monitor lock behaviour.
- No audio, Bluetooth device, Wi-Fi, GPU acceleration, or physical input was
  available in this VM. Those remain unvalidated.

## Verdict

The requested desktop fixes are visible on the booted image: Thunar is dark,
its folder and selection colours now belong to the Fluorine system, and the
launcher has one icon family at the intended row size. The image is a local
validation artifact and was not published.
