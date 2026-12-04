# Phase 2 product refinement

Phase 2 audits the implementation established by the experience transformation.
It does not add a new visual language. It compares the rendered desktop with
the documented design, motion, integration and UX contracts, then closes the
remaining deviations.

## 1. Method

- Read `DESIGN_SYSTEM.md`, `MOTION_AND_INTERACTION.md`,
  `APPLICATION_INTEGRATION.md`, `DESKTOP_UX_STANDARDS.md` and
  `VISUAL_REGRESSION_PLAN.md` before inspecting code.
- Inspect the live-build tree, both companion packages and the staged payload.
- Boot the validation ISO under UEFI/OVMF, `virtio-vga`, 1920x1080, scale 1.0,
  four TCG vCPUs. No KVM on this host.
- Compare the rendered state with the documented contract, not with a
  preference for a different design.
- Fix only a reproduced deviation. Re-run the static contracts and the booted
  image after the fix.

## 2. Defect register

| ID | Severity | Before | Root cause | Remediation | Status |
| --- | --- | --- | --- | --- | --- |
| P2-01 | Medium | Notification title, `Clear all`, body text and DND thumb read as disabled or nearly invisible in the open panel | SwayNC inherited Adwaita `:backdrop` dimming; body was 10pt muted and its default `.notification .body` rule outranked the fix; the off switch thumb was `@flr_canvas` on a hairline track | Keep the open panel at full text/control contrast, raise body to 11pt text and win with a three-class body selector, give the switch a light thumb and a dark checked thumb | Fixed and verified on the `0.18.10` boot: body at full text colour, every control legible, DND off and on both styled |
| P2-02 | Medium | Settings' `Current wallpaper` footer was cut at 880x600; at 700 the Shader row was still cut at the fold | The Appearance page is taller than the default client area and the redundant shader subtitle added height | 880x720 default and window rule; remove the `decoration:screen_shader` subtitle so the Shader control is fully above the fold | Fixed and verified on the `0.18.10` boot: 880x720, `Current wallpaper` and the Shader dropdown fully above the fold |
| P2-03 | Low | The launcher reordered after use; the order contract was undocumented | Fuzzel sorts by match quality and launch frequency | Documented as intentional search ordering in `DESKTOP_UX_STANDARDS.md`; no code change | Closed as documented behaviour |
| P2-04 | Medium | Visual validation was a manual sequence with no comparison artifact | No repeatable capture/comparison path | Added `tests/visual/README.md` and `tests/visual/compare.sh` with a surface matrix and non-destructive diff generation | Implemented and tested |
| P2-05 | Blocked | Login screen, lock authentication, tray overflow, PolicyKit dialog and hardware paths were not exercised | Live medium autologins; no physical hardware or authentication account | Reported as blocked, not passed | Open |
| P2-06 | Medium | Typing `settings` put Qt5 Settings first, Qt6 and KDE next, and FluorineOS Settings fifth | The desktop entry name was `FluorineOS Settings`, so a shorter exact-name match outranked it | Rename the entry to `Settings`; keep `GenericName=FluorineOS control centre`; add a contract | Fixed and verified on the `0.18.10` boot: `Settings` is the first row for a `settings` query, with Qt5, Qt6, System, KDE and the rest below |
| P2-07 | Medium | An attempted important declaration for the notification body was rejected by GTK CSS and discarded the later DND switch rules, leaving a stock blue switch | GTK CSS does not support the important keyword | Use a three-class selector; add a contract that rejects the keyword in shipped stylesheets | Resolved and verified on the `0.18.10` boot: the switch is a square carbon/lime control, not a stock GRID switch |
| P2-08 | Low | One lock-screen frame showed a typed password with no visible masking feedback | Not a defect: the capture was taken before the frame redrew; the dots render once the compositor presents the field | No code change; the sequence was repeated and the dots are drawn | Dismissed with evidence (`.audit/visual/phase2/lock.png`, `.audit/qemu-final5-lock-typed.png`) |

## 3. Changes

### Notification panel

- `.body` is now `@flr_text` at 11pt. Notification content is not metadata; only
  the relative timestamp remains 10pt muted.
- `.control-center:backdrop` and its text/control children force `opacity: 1`
  and the text palette. The panel is interactive whenever it is visible, so
  losing keyboard focus must not make it look disabled.
- The DND switch off state uses a `@flr_muted` border and a `@flr_text` thumb;
  the checked state uses the accent track and `@flr_accent_ink` thumb.
- The desktop contract now checks the backdrop rule, the readable body and the
  visible DND thumb.

### Settings geometry

- `flr-settings` default size and the Hyprland window rule are both 880x720.
- The wallpaper footer and the full Shader control are visible without
  scrolling on a 1080p session; the page remains scrollable for the lower
  Window geometry panels and smaller displays.
- The window-size contract checks the new value in both places.

### Launcher ranking

- The control-centre entry is named `Settings`, with `GenericName=FluorineOS
  control centre`. An exact `settings` query now opens the OS settings instead
  of Qt5 Settings.
- The desktop-entry contract checks both names, so a future rename cannot
  silently bury the OS settings behind a toolkit utility.

### Visual regression

- `tests/visual/README.md` defines the capture environment, the fourteen-row
  surface matrix and the blocked login/auth rows.
- `tests/visual/compare.sh` compares a baseline set with a current set, writes
  `summary.tsv` and per-surface diff images, and only fails on missing surfaces.
  A pixel difference is evidence for review, not an automatic defect.

### Contributor gate

- `UI_CHANGE_CHECKLIST.md` is the pre-merge checklist for any new shell,
  application or dialog surface. It covers tokens, type, geometry, icons,
  states, keyboard operation, reduced motion, integration and boot evidence.

## 4. Verification

Static:

- `fluorine-desktop` design contracts: 146 passed with `FLUORINE_ARTWORK`
  pointed at the artwork checkout (130 desktop-only).
- `fluorine-desktop` utility suite: 45 passed, 0 failed.
- SwayNC stylesheet parsed by GTK 3.24 in the chroot; the final stylesheet
  contains no unsupported keyword and is exercised by the booted panel.
- No CR bytes in shipped `bin`, `applications` or `skel` text.

Build under test:

- ISO `4cafae40150048c21a38f97d96104006f84cb59c68fcb745caff93bad90f696b`,
  `1,763,149,824` bytes, `fluorine-desktop 0.18.10`, `fluorine-artwork 0.9.3`.

Booted image, captured on that ISO (files are scratch, under
`.audit/visual/phase2/`):

| Surface | Capture | Result |
| --- | --- | --- |
| Desktop | `desktop.png` | AMOLED canvas, carbon bar, lime active workspace |
| Launcher | `launcher.png` | Carbon panel, square 2px frame, `Apps > ` prompt |
| Launcher, `settings` query | `launcher-search.png` | `Settings` first; Qt5/Qt6/System/KDE below |
| Settings | `settings.png` | 880x720; wallpaper footer and Shader dropdown above the fold |
| File manager | `files.png` | Dark GTK3 header/content, white places glyphs, lime active frame |
| Context menu | `context-menu.png` | Square dark menu, readable disabled `Paste` |
| Notifications | `notifications.png` | Title, body and `Clear all` at full text colour; square DND control |
| Notifications, DND on | `notifications-dnd-on.png` | Lime track, dark thumb; panel keeps its contrast |
| Second workspace | `workspace-2.png` | Marker moves to 2, empty desktop |
| Lock screen | `lock.png` | Time, date, wordmark, password field, layout and OS labels |
| Two windows | `multi-window.png` | Settings over Thunar; the lime seam damage is the known TCG artifact |

Comparison against the phase 1 baseline set, run on this host with
`bash tests/visual/compare.sh .audit/visual/phase1-baseline .audit/visual/phase2
.audit/visual/phase2-diff` (exit 0):

| Surface | Changed pixels | Reading |
| --- | --- | --- |
| `desktop` | 1,454 | Clock text only |
| `launcher` | 4,557 | Clock text and focus row |
| `notifications` | 11,018 | The intended body/DND fix |
| `settings` | 329,434 | Window grew from 880x600 to 880x720 |
| `multi-window` | 1,257,130 | Baseline was two tiled Thunar windows; current is Settings over Thunar — different composition, not a regression signal |

## 5. Remaining debt

- Login and lock authentication need an installed-system run; the live medium
  cannot show the greeter.
- The system tray has no third-party indicators in this VM, so overflow,
  middle-click and tray menus were not exercised.
- Context menus, file pickers, tooltips and PolicyKit dialogs need a live
  application pass; static CSS cannot prove their rendered state.
- Hardware GPU, fractional scaling, multi-monitor hotplug, audio, Bluetooth,
  Wi-Fi and suspend remain unverified.
- Frame timings and input latency were not measured. The QEMU/TCG environment
  is not representative enough to claim them.
- The phase 1 baseline naming debt is fixed: its two-window capture is now
  named `multi-window.png`, so the comparison row names match the current
  matrix. The composition still differs (two tiled Thunar windows vs. Settings
  over Thunar), so that row is evidence of a changed composition, not a
  regression signal. Phase 1 never captured a standalone `files` (Thunar) shot,
  so there is no files comparison row for phase 2. Phase 2 captures are now
  promoted to `.audit/visual/phase2-baseline/` as the forward baseline for the
  next phase, so future comparisons are like-for-like.
- The wallpaper wordmark remains a deliberately blocky raster at 1080p.
