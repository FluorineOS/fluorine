# Visual regression plan

A visual claim is accepted only from a booted image. Static contracts catch
configuration drift; they cannot prove Pango metrics, GTK theme resolution,
Waybar spacing, Fuzzel row geometry, or that a colour token resolved instead of
falling back.

## 1. Evidence record

Every run records:

- ISO path, size and SHA-256.
- Installed `fluorine-desktop` and `fluorine-artwork` versions.
- Firmware (UEFI/BIOS), display device, resolution and whether KVM is available.
- Each screenshot's path and what it is supposed to prove.
- Any check that could not be run, marked **blocked**, never **passed**.

## 2. Build gate

```sh
# Packages from an ext4 copy; drvfs modes break debhelper.
bash .audit/build-packages.sh

# A clean live-build after config/packages.chroot changes.
bash .audit/build-iso.sh

chroot /tmp/flr-iso-build/chroot dpkg-query -W fluorine-artwork fluorine-desktop
```

The chroot must report the versions staged in `config/packages.chroot`. An
incremental `lb build` can keep a stale `chroot_install-packages` stamp and ship
the previous package; `lb clean` is mandatory after a package change.

## 3. Static gate

```sh
bash tests/run-all.sh
cd .audit/repos/fluorine-artwork && python3 tests/design-system-test.py
cd .audit/repos/fluorine-desktop && FLUORINE_ARTWORK=../fluorine-artwork \
    python3 tests/design-system-test.py
cd .audit/repos/fluorine-desktop && bash tests/run-tests.sh
```

## 4. Boot gate

Use UEFI, `virtio-vga`, 1920x1080. On a host without `/dev/kvm`, expect four to
five minutes to a usable session under TCG. Press Return at GRUB and capture
through the QEMU monitor.

```sh
bash .audit/qemu-boot.sh /tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso
```

## 5. Screenshot matrix

| ID | Surface | Pass condition |
| --- | --- | --- |
| R-01 | Initial desktop | Void canvas, wallpaper, 38px carbon bar, active workspace lime, no light surface |
| R-02 | Bar status cluster | 16px monochrome glyphs, labels aligned at x=32, bell before power, tray separator |
| R-03 | Launcher | Ten rows, `Apps > `, square frame, 24px application icons, no Adwaita fallback |
| R-04 | Launcher search | Typed query filters; matched text lime; no clipped row |
| R-05 | File manager | Dark header/content/sidebar, Fluorine places glyphs, moss selection |
| R-06 | Terminal | Void body, readable text, lime cursor, no light chrome |
| R-07 | Settings | Carbon panels, square geometry, lime focus/primary, no light titlebar controls |
| R-08 | Notification panel | 360px carbon panel, hairline, 32px icons, urgency edge, readable body |
| R-09 | Empty notification panel | Empty sentence, not a blank box |
| R-10 | Lock screen | Wallpaper, carbon input, 2px frame, muted metadata, no layout collision |
| R-11 | Two applications | Focus border lime, inactive hairline, gaps 4/6, no overlap |
| R-12 | Workspace transition | Active marker moves; bar itself does not move; no bounce |
| R-13 | Reduced motion | Same states with reduced motion on; no window/workspace slide, no SwayNC slide |
| R-14 | First login | Install hint on live, or cheat sheet on installed; readable at normal size |

Transitions and timing need a short recording in addition to a still. A still
can prove the final state, not that the animation was smooth.

## 6. Pass criteria

- No raw hex colour appears in a shell or application stylesheet; the token
  layer resolves to the documented values.
- A focus ring is visible on every keyboard-focused control in the capture.
- No text is clipped, overlapped, or below 10pt.
- No surface uses a radius other than 0, a shadow, or a second accent.
- The active window is the only lime border.
- A failure is photographed and named. A known defect that survives is not a
  pass.

## 7. Baseline and storage

- Store captures under `.audit/` during work; they are scratch and are not
  committed.
- The executable Phase 2 matrix and capture naming live in
  [`tests/visual/README.md`](../tests/visual/README.md). Use
  `bash tests/visual/compare.sh BASELINE CURRENT OUTPUT` to produce
  `summary.tsv` and `diff-<surface>.png` for review. A pixel difference is
  evidence, not an automatic defect; a missing surface is a hard failure.
- Copy the final evidence set to the release evidence directory when a release
  is cut. Include the ISO checksum and package versions in the ledger.
- Compare against the previous accepted set by surface ID, not by filename.

## 8. What this plan does not cover

- Hardware GPU acceleration, fractional scaling on a real panel, multi-monitor
  hotplug, audio, Bluetooth, Wi-Fi, suspend and fingerprint authentication.
- Screen-reader speech. Orca can be launched; its output is not asserted here.
- Installed-system authentication success/failure unless an install is
  performed. The live medium skips greetd by design.

These are reported as blocked, not inferred from configuration.
