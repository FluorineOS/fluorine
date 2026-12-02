# Desktop visual test plan

This is the source-of-truth test plan for desktop visual changes. The release
procedures and test IDs live in the top-level [TEST_PLAN.md](../TEST_PLAN.md);
this sheet defines what must be observed on a booted image before a visual claim
is accepted.

## Evidence rules

- Every result names the ISO, its SHA-256, and the installed
  `fluorine-desktop` / `fluorine-artwork` versions.
- A visual result needs a screenshot captured from the booted guest, stored
  outside the source tree. A configuration read is not a rendering result.
- A test that could not be run is recorded as blocked, not passed.
- Static contracts must pass first, but they never substitute for a boot.

## Static gate

```sh
bash tests/run-all.sh
cd .audit/repos/fluorine-artwork && python3 tests/design-system-test.py
cd .audit/repos/fluorine-desktop && \
    FLUORINE_ARTWORK=../fluorine-artwork python3 tests/design-system-test.py
cd .audit/repos/fluorine-desktop && bash tests/run-tests.sh
```

Expected: no failures, and every visible desktop entry resolves to a Fluorine
icon. The full suite reports skipped suites when the companion checkouts are not
next to the ISO tree; run the companion suites directly in that case.

## Boot gate

Use UEFI, `virtio-vga` at 1920x1080, and a disposable live session:

```sh
bash .audit/qemu-boot.sh /tmp/flr-iso-build/FluorineOS-0.3.0-amd64.hybrid.iso
```

Press Return at the GRUB menu. Under TCG the usable desktop takes four to five
minutes. Capture through the QEMU monitor with `.audit/qemu-shot.sh NAME`.

## Acceptance tests

| ID | Check | Pass condition |
| --- | --- | --- |
| V-01 | Panel | 38px bar, 16px monochrome status glyphs, bell before power, lime only on the active workspace or unread dot |
| V-02 | Launcher geometry | 10 rows, `Apps > ` prompt, square 2px frame, 8px padding, no clipped rows |
| V-03 | Launcher icons | 24px optical size; no Adwaita multicolour fallback; no 16px status glyph where an app icon belongs |
| V-04 | Launcher coverage | Bluetooth Adapters, Displays, Install Debian, Volume Control, Xarchiver, Vim, Help, Qt settings all show a Fluorine glyph |
| V-05 | GTK3 | Thunar header, content, sidebar, and menus are carbon/dark; no white surface; selection uses moss, not blue |
| V-06 | GTK4 / custom apps | Settings, Store, and Sync remain dark, square, with a lime focus border and no light titlebar controls |
| V-07 | Terminal | Kitty is void/carbon with readable text and no light chrome |
| V-08 | Notifications | SwayNC panel is 360px carbon with a hairline and 32px icons |
| V-09 | Workspace switch | Active workspace marker is lime; inactive markers stay muted |
| V-10 | Remaining defects | Any defect that survives is photographed and named in the report |
| V-11 | Token resolution | Shell and Flr surfaces render carbon/void with the documented accent; no default GTK grey, no unresolved named colour |
| V-12 | Focus | A keyboard-focused control shows a 2px accent ring in GTK and the notification panel |
| V-13 | Reduced motion | With `reduce_motion = 1`, windows and workspaces do not slide and SwayNC does not animate its panel; text remains readable |
| V-14 | First login | The live install hint, or the installed cheat sheet, is readable at normal size and does not overlap the screen edge |

## Recording

Copy the final screenshots into the release evidence directory and record the
ISO checksum, package versions, and each V-ID result in the validation ledger.
Include whether `/usr/share/fluorineos/theme/tokens.json` and
`~/.config/fluorine/tokens.css` were present in the guest, because a missing
token file is the one failure mode that turns the dark shell into inherited GTK
defaults rather than a colour drift.
Do not publish the ISO as part of a visual pass.
