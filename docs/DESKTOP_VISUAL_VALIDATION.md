# Desktop visual validation

Validation of the AMOLED Void desktop on a booted live ISO. This records what
was observed on this image; it is not a claim that the whole release plan passed.

## Build under test

| Item | Value |
| --- | --- |
| Tree version | `0.3.0` |
| ISO | `/tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso` |
| Size | `1,763,129,344` bytes |
| SHA-256 | `8ad97fd7d5f69daca4a96c12bc8ea54d1c81b3f389e7595101dfe69effb6d162` |
| `fluorine-desktop` | `0.18.3` |
| `fluorine-artwork` | `0.9.3` |

The ISO was booted with UEFI firmware (`OVMF`), a `virtio-vga` display at
1920x1080, 4 GiB and four TCG vCPUs. This host has no `/dev/kvm`, so the guest
is software-rendered and GPU-specific behaviour is not covered.

## What this pass changed

- One semantic token layer now feeds GTK 3/4, Waybar, SwayNC and the Flr
  applications; the values are in `fluorine-artwork/theme/tokens.css`.
- Reduced motion reaches Hyprland, GTK 3/4 and SwayNC, not only the compositor.
- Focus is a 2px accent ring on applications and notification controls.
- The first-run install hint is three short lines; the empty notification
  panel explains its state.
- `0.18.3` normalizes installed Python scripts and rejects CR bytes in shipped
  text, after the previous image shipped a CRLF shebang.

## Before

The first image in this pass (`a4763442…`, desktop `0.18.1`, artwork `0.9.2`)
showed a dark Thunar and launcher, but the token and motion work was not yet
verified at runtime. The second image (this one) fixed a blocking packaging
defect found while exercising the applications:

- `flr-settings`, `flr-store` and `flr-sync` shipped with CRLF shebangs. The
  installed commands died before opening a window with
  `env: 'python3\r': No such file or directory`.
- The Settings chord therefore appeared to do nothing. Opening the desktop
  entry was the only way to see the failure.

## After

| Check | Result | Evidence |
| --- | --- | --- |
| Desktop | AMOLED black canvas, 38px carbon bar, lime active workspace, bell before power | `.audit/qemu-final-desktop.png` |
| Launcher | 10 rows, 8px padding, 2px square frame, `Apps > ` prompt, one 24px icon family; Settings, Store and Sync present | `.audit/qemu-final-launcher3.png` |
| Settings | Opens as a centred floating 880x600 panel; carbon sidebar, lime active Appearance row, moss selection, 2px window frame; wallpaper grid reads the token accent | `.audit/qemu-final-launcher.png`, `.audit/qemu-final-typed.png` |
| Multiple applications | Settings floats over a tiled terminal; the bar keeps its status rhythm | `.audit/qemu-final-launcher.png` |
| GTK 3 / Thunar | Carbon header and content, lime folder tabs, white Fluorine places glyphs, moss selected row, lime active and hairline inactive frames | `.audit/qemu-final-thunar2.png` |
| Tiling | Two Thunar windows, 4/6px gaps, one lime active border and one quiet inactive border | `.audit/qemu-final-thunar2.png` |
| Notifications | Panel opens on the right with a carbon card, lime low-urgency edge, `Clear all` and a DND control | `.audit/qemu-final-notifications4.png` |
| Terminal | Dark canvas, readable JetBrains Mono, lime cursor, no stock light surface | `.audit/qemu-final-terminal.png` |
| Token resolution | The bar, launcher, Settings, Thunar and notification panel use the same carbon/hairline/accent family | all captures above |

The final launcher capture was taken on this ISO. Settings is the application
opened to prove the packaging fix. Store and Sync were not launched visually
because QEMU keyboard injection was dropping and duplicating characters; the
installed payload was checked directly instead: all three scripts in the
squashfs have an LF shebang and no CR bytes.

## Measurements

Guest, from `free` on the booted image (4 GiB VM, idle desktop):

| Measure | Value |
| --- | --- |
| Total memory | `4,009,192 KiB` |
| Used | `991,604 KiB` (~968 MiB) |
| Available | `3,017,588 KiB` (~2.88 GiB) |
| Swap | `2,004,592 KiB`, unused |

Host QEMU process while the desktop was idle: 3.2 GiB resident, 0.0% CPU at the
sampled instant, 201% average over 12m21s including boot. That average is TCG
emulation of four vCPUs, not a hardware measurement.

Wall time from QEMU start to a usable desktop was about five minutes under TCG.
No frame timings, input latency or GPU timings were measured, so this document
does not claim that the desktop is smooth.

## Remaining observations

- **Notification backdrop contrast.** The panel opened without keyboard focus;
  its title, `Clear all` and the DND switch rendered in the dim backdrop
  palette. They become clearer when focused. The panel should not depend on
  focus to meet contrast in its open state.
- **Settings content height.** The Appearance page is taller than the 880x600
  window. The `Current wallpaper` footer is cut at the bottom until the page is
  scrolled. It is reachable, but the window should fit the content or show a
  persistent scrollbar.
- **Fuzzel ordering.** After launching File Roller and Qt5 Settings, Fuzzel
  moved them above the alphabetical rows. This is default Fuzzel frequency
  ordering, not a regression, but the launcher has no documented ordering
  contract; a stable order would make row positions predictable.
- **Lock and login.** The lock screen was captured in an earlier boot. This
  pass did not exercise unlock, authentication failure, or the installed
  greeter; the live medium skips greetd.
- **Hardware.** No audio, Bluetooth device, Wi-Fi, GPU acceleration, suspend or
  second monitor was available in this VM.
- **Wallpaper wordmark.** The wordmark remains intentionally blocky at 1080p.
  A vector wordmark would read sharper; it is a design decision, not a layout
  failure.

## Verdict

The final image renders the desktop as one system: the bar, launcher, Settings,
Thunar and notification panel share the same surface hierarchy, accent and
focus weight, and Settings now starts. The CRLF shebang defect is fixed at the
package boundary and guarded by a byte-level contract. The image is still a
QEMU/TCG artifact with hardware, authentication and frame-timing gaps, and it
was not published.
