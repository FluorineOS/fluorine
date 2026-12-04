# Desktop visual validation

Validation of the AMOLED Void desktop on a booted live ISO. This records what
was observed on this image; it is not a claim that the whole release plan passed.

## Build under test

| Item | Value |
| --- | --- |
| Tree version | `0.3.0` |
| ISO | `/tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso` |
| Size | `1,763,149,824` bytes |
| SHA-256 | `4cafae40150048c21a38f97d96104006f84cb59c68fcb745caff93bad90f696b` |
| `fluorine-desktop` | `0.18.10` |
| `fluorine-artwork` | `0.9.3` |

The ISO was booted with UEFI firmware (`OVMF`), a `virtio-vga` display at
1920x1080, 4 GiB and four TCG vCPUs. This host has no `/dev/kvm`, so the guest
is software-rendered and GPU-specific behaviour is not covered.

This page describes the final phase 2 image; the phase 1 image
(`8ad97fd7…`, desktop `0.18.3`) is the baseline used by
`tests/visual/compare.sh`.

## What phase 2 changed

- One semantic token layer feeds GTK 3/4, Waybar, SwayNC and the Flr
  applications; the values are in `fluorine-artwork/theme/tokens.css`.
- The notification panel no longer inherits Adwaita `:backdrop` dimming: the
  title, `Clear all`, body and DND control stay at full contrast while the panel
  is open, the body is `@flr_text` at 11pt, and the DND switch is a square
  carbon/lime control instead of a stock switch.
- Settings defaults to and is ruled at `880x720`, and the redundant shader
  subtitle is gone, so the wallpaper footer and the Shader dropdown fit above
  the fold on a 1080p session.
- The control-centre entry is named `Settings`, so typing `settings` opens the
  OS settings before Qt5/Qt6/KDE utilities.
- `tests/visual/README.md` and `tests/visual/compare.sh` make the capture set
  repeatable and produce per-surface diffs.

## After

Captures are scratch files under `.audit/visual/phase2/`; they are not
committed, because the repository stores the tooling, not the images.

| Check | Result | Evidence |
| --- | --- | --- |
| Desktop | AMOLED black canvas, carbon bar, lime active workspace, bell before power | `desktop.png` |
| Launcher | 10 rows, 8px padding, 2px square frame, `Apps > ` prompt, one 24px icon family | `launcher.png` |
| Launcher ranking | A `settings` query lists `Settings` first, then Qt5 Settings, Qt6 Settings, System Settings, KDE System Settings, Text Editor Settings, Removable Drives and Media, Thunar Preferences | `launcher-search.png` |
| Settings | Opens as a centred floating 880x720 panel; carbon sidebar, lime active Appearance row, moss selection, 2px window frame; `Current wallpaper` and the Shader dropdown both above the fold | `settings.png` |
| File manager | Carbon header and content, white Fluorine places glyphs, moss selected row, lime active frame | `files.png` |
| Context menu | Square dark menu, hairline border, readable disabled `Paste` | `context-menu.png` |
| Notifications, DND off | White title and 11pt body, lime `Clear all`, square light-thumb switch | `notifications.png` |
| Notifications, DND on | Lime track with a dark thumb; the panel keeps the same contrast | `notifications-dnd-on.png` |
| Workspaces | `SUPER + 2` moves the active marker to 2 and shows the empty workspace | `workspace-2.png` |
| Lock screen | Time, date, wordmark, centred password field, keyboard layout and OS label; typed characters render as dots | `lock.png` |
| Tiling | Two windows keep the lime active border and the hairline inactive border; the lime seam damage between them is the known TCG rendering artifact, present in the phase 1 baseline as well | `multi-window.png` |
| Token resolution | The bar, launcher, Settings, Thunar and notification panel use the same carbon/hairline/accent family | all captures above |

## Comparison with the phase 1 baseline

```sh
bash tests/visual/compare.sh .audit/visual/phase1-baseline .audit/visual/phase2 .audit/visual/phase2-diff
```

Exited 0 (no missing surfaces) and wrote `summary.tsv` plus one diff image per
surface:

| Surface | Changed pixels | Reading |
| --- | --- | --- |
| `desktop` | 1,454 | Clock text only |
| `launcher` | 4,557 | Clock text and focus row |
| `notifications` | 11,018 | The intended body and DND fix |
| `settings` | 329,434 | Window grew from 880x600 to 880x720 |
| `multi-window` | 1,257,130 | Baseline was two tiled Thunar windows; current is Settings over Thunar — different composition, not a regression signal |

The phase 1 baseline naming debt is fixed (its two-window capture is now
`multi-window.png`). Phase 1 never captured a standalone Thunar shot, so there
is no `files` comparison row. Phase 2 captures are promoted to
`.audit/visual/phase2-baseline/` as the forward baseline for the next phase.

## Measurements

Guest, from `free` on a phase 2 boot of this tree (4 GiB VM):

| Measure | Value |
| --- | --- |
| Used, with a terminal open | `956,416 KiB` (~934 MiB) |
| Used, after the desktop settled | `827,392 KiB` (~808 MiB) |
| Swap | `2,004,592 KiB`, unused |

The phase 1 baseline measured ~968 MiB, so this is within the noise of a
software-rendered boot.

Host QEMU process during the same run: ~3.1 GiB resident, ~193% average CPU over
8m32s including boot. That average is TCG emulation of four vCPUs, not a
hardware measurement.

Wall time from QEMU start to a usable desktop was about 4m51s under TCG. No
frame timings, input latency or GPU timings were measured, so this document does
not claim that the desktop is smooth.

## Remaining observations

- **Lock and login.** The live medium autologins and skips greetd, so the
  installed greeter, a failed authentication and the PolicyKit dialog were not
  exercised. The lock screen itself was captured, and unlocking was only tested
  with the live user's password.
- **System tray.** The VM has no third-party indicators, so tray overflow,
  middle-click and tray menus were not exercised.
- **Hardware.** No audio, Bluetooth device, Wi-Fi, GPU acceleration, suspend,
  second monitor or fractional scaling was available in this VM.
- **Motion.** Reduced motion, frame pacing and input latency were not visually
  or quantitatively verified; a still cannot prove a transition was smooth.
- **Multi-window borders.** The lime damage at the seam of two windows is a
  QEMU/TCG artifact reproduced from the phase 1 baseline, so it is not claimed
  as a product fix or a product defect.
- **Wallpaper wordmark.** The wordmark remains intentionally blocky at 1080p.
  A vector wordmark would read sharper; it is a design decision, not a layout
  failure.

## Verdict

This image renders the desktop as one system: the bar, launcher, Settings,
Thunar and notification panel share the same surface hierarchy, accent and focus
weight. The three defects fixed in phase 2 — notification contrast, Settings
clipping and launcher ranking — are all visible as resolved on the booted image,
and the static contracts that guard them pass. The image is still a QEMU/TCG
artifact with hardware, authentication and frame-timing gaps, and it was not
published.
