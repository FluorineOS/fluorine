# Visual regression captures

This directory makes the visual contract repeatable. It does not decide whether
a pixel change is good; it produces the evidence a reviewer needs to decide.

## Capture environment

- Boot the ISO with UEFI, `virtio-vga` at 1920x1080, scale 1.0.
- Use the same QEMU memory and CPU count for every run in a comparison set.
- Record the ISO SHA-256 and the installed `fluorine-desktop` /
  `fluorine-artwork` versions beside the captures.
- Store captures under `.audit/visual/<UTC run>/` while working. `.audit/` is
  scratch and is not committed.

## Surface matrix

Capture one PNG per row, using the exact filename stem:

| File | Surface | How |
| --- | --- | --- |
| `desktop` | Initial desktop | Wait for the bar and wallpaper to settle |
| `launcher` | Launcher | `SUPER + D` |
| `launcher-search` | Filtered launcher | Type `settings` without pressing Return |
| `settings` | Settings / Appearance | `SUPER + ,` |
| `files` | File manager | `SUPER + E` |
| `terminal` | Terminal | `SUPER + Return` |
| `notifications` | Notification panel | `SUPER + N` |
| `tray` | System tray | Open the tray overflow, if present |
| `context-menu` | Context menu | Right-click a file or the desktop |
| `auth-dialog` | Authentication dialog | Trigger a PolicyKit action on an installed session |
| `login` | Login screen | Installed session only; the live medium autologins |
| `lock` | Lock screen | `SUPER + L` |
| `multi-window` | Several applications | Open Settings and the file manager together |
| `reduced-motion` | Reduced-motion state | Repeat the window/workspace sequence with `reduce_motion=1` |

Login and authentication captures are **blocked** on the live medium by design;
record them as blocked, not passed. A still cannot prove that a transition was
smooth; pair motion checks with a short recording when one is available.

## Capture commands

The current host uses the QEMU monitor and ImageMagick from the build scripts:

```sh
# With the VM already booted at the desktop:
printf 'sendkey meta_l-d 300\n' | socat - UNIX-CONNECT:/tmp/flr-qemu-monitor
sleep 2
printf 'screendump /tmp/launcher.ppm\n' | socat - UNIX-CONNECT:/tmp/flr-qemu-monitor
sleep 1
convert /tmp/launcher.ppm .audit/visual/phase2/launcher.png
```

Use a 300ms `sendkey` hold. Short holds can be dropped by a GTK4 client or a
layer surface; a dropped key is not a product failure, so confirm the surface
changed before saving the capture. Always return to the desktop and close the
panel before the next row.

## Compare a set

```sh
bash tests/visual/compare.sh \
    .audit/visual/phase1-baseline \
    .audit/visual/phase2 \
    .audit/visual/phase2-diff
```

The script writes `summary.tsv` and `diff-<surface>.png`. It exits nonzero only
when a baseline surface is missing from the current set. Review the diff images
for:

- a moved or clipped layout;
- a colour/contrast change that is not in the design system;
- a focus or selection state that disappeared;
- a new light surface or Adwaita fallback icon;
- text that changed size, weight or wrap.

A diff caused by new copy, a disclosed upstream difference, or an intentional
window-size change is accepted with a note in
[`SOURCE_OF_TRUTH/PHASE2_REFINEMENT.md`](../../SOURCE_OF_TRUTH/PHASE2_REFINEMENT.md).
