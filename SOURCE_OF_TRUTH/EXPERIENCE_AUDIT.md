# FluorineOS experience audit

This is the product-quality audit for the AMOLED Void desktop after the visual
cohesion pass. It evaluates the session as one product: compositor, shell,
launcher, notifications, lock screen, toolkits, applications, settings,
onboarding, accessibility and documentation. It is deliberately critical; a
surface that merely looks dark is not automatically finished.

Evidence is listed in [`docs/DESKTOP_VISUAL_VALIDATION.md`](../docs/DESKTOP_VISUAL_VALIDATION.md)
and the local build ledger in [`BUILD_STATUS.md`](BUILD_STATUS.md).

## 1. Method

| Layer | Inspected |
| --- | --- |
| Source of truth | `SOURCE_OF_TRUTH/*`, `fluorine-desktop/SOURCE_OF_TRUTH/DESIGN_SYSTEM.md`, package READMEs |
| Compositor | `hyprland.lua`, `hypridle.conf`, `hyprlock.conf`, `kanshi/config` |
| Shell | Waybar config/stylesheet, Fuzzel, SwayNotificationCenter config/stylesheet |
| Toolkits | GTK 3/4 CSS and settings, Qt 5/6 palettes, dconf, fontconfig |
| Applications | Thunar, Kitty, Mousepad, Zathura, swayimg, mpv, File Roller, galculator |
| Flr surfaces | Settings, Store, Sync, `flr-ctl`, `flr-keys`, `flr-osd`, `flr-mode`, `flr-power`, `flr-onboard` |
| Session edges | greetd/tuigreet, live autologin, first login, lock, power actions |
| Validation | Contract suites, a booted UEFI ISO, QEMU screenshots, guest measurements |

Two passes were used: a configuration read of every surface, then a visual read
of a booted image. A configuration read cannot prove Pango metrics, GTK theme
resolution, Waybar spacing, Fuzzel row geometry or animation timing.

## 2. Findings

Severity is product impact, not implementation effort.

| ID | Severity | Finding | Root cause | Resolution |
| --- | --- | --- | --- | --- |
| E-01 | **High** | `reduce_motion` stopped the compositor but left GTK widgets, Waybar hover transitions and the SwayNC slide animating. The accessibility switch was therefore only partly true. | Each surface owned its own animation setting; only `hyprland.lua` consumed the preference. | `flr-config apply` now also writes `gtk-enable-animations` in GTK 3 and GTK 4 and sets the SwayNC transition to 0. Restoring the preference restores 150ms. |
| E-02 | **High** | The same eleven colours were copied into Hyprland, hyprlock, Kitty, Fuzzel, Waybar, SwayNC, two GTK stylesheets, three Flr applications and the Qt palette. A token change was a twelve-file edit and drift was invisible until boot. | The visual pass fixed surfaces one at a time; there was no shared token file or cross-surface check. | `fluorine-artwork/theme/tokens.css` is now imported by GTK 3/4, Waybar, SwayNC and all three Flr applications. `tokens.json` is the machine-readable mirror, and the desktop contract fails when a non-importable surface uses an unknown colour. |
| E-03 | **Medium** | Keyboard focus in GTK applications was a 1px outline. On a black canvas with a lime accent, a 1px ring is easy to lose, especially at 1.25x scaling. | The original stylesheet used the smallest outline that would parse. | Focus is a 2px accent ring with a 2px offset across entries, buttons, switches, scales, menus, tabs, sidebar rows and notification controls. |
| E-04 | **Medium** | The live-medium install hint was three long sentences. At the 340px notification width it wrapped into a dense block and read as a paragraph, not a first-run instruction. | Copy was written for a terminal, not for the shipped notification surface. | Three short lines: open the system menu, choose the installer, open the cheat sheet. Display time raised to 20s. |
| E-05 | **Low** | The empty notification panel said only "No notifications". It stated the absence but not the state. | Default SwayNC copy. | "No notifications. You are all caught up." |
| E-06 | **Low** | The notification panel had no keyboard focus treatment for its action buttons, close control or panel buttons. | The visual pass styled rest, hover and urgency, but not focus. | 2px accent focus ring on `.notification-action`, `.close-button` and `.widget-title button`. |
| E-07 | **Low** | Motion timings were individually reasonable but undocumented, so a contributor could not tell whether 120ms or 180ms was the standard. | No motion contract existed outside comments in `hyprland.lua`. | [`MOTION_AND_INTERACTION.md`](MOTION_AND_INTERACTION.md) defines the 90/120/150/180ms scale, the two easing curves, and what must not animate. |
| E-08 | **Low** | Application integration rules (token loading, icon names, header geometry, focus, fallback) lived in code comments and the design-system test. | No contributor-facing application guide. | [`APPLICATION_INTEGRATION.md`](APPLICATION_INTEGRATION.md). |
| E-09 | **Observation** | The installed-system greeter is a TUI. It is themed and legible, but it is the least "product-like" surface before the desktop. | greetd + tuigreet is the existing architecture; replacing it would violate the stack constraint. | Retained and documented. It is not visible on the live medium, so this pass cannot claim a visual verdict for it. |
| E-10 | **Observation** | There is no system sound theme. Notification and error feedback are visual only. | No sound assets or canberra event map ship. | Deliberate: the system stays silent rather than adding noise. Documented as a product decision, not an oversight. |
| E-11 | **Observation** | Fuzzel has no open/close animation of its own. | Fuzzel does not expose one; the compositor's layer fade is the only motion. | Accepted upstream limit. The layer fade is 150ms and follows reduced motion because compositor animation is disabled. |
| E-12 | **Observation** | Waybar status glyphs are background images, so a state cannot recolor the icon. | Waybar draws CSS `background-image`; `color` affects the label only. | Every state that matters also changes its label (`OFFLINE`, `MUTE`, `BT off`, `CHG`, `AC`). No state relies on glyph colour alone. |
| E-13 | **Blocked** | No KVM and no physical hardware. Boot, idle CPU/memory and interaction timing are software-rendered under TCG. | Host limitation. | Reported as QEMU-only evidence; hardware audio, Wi-Fi, Bluetooth, GPU, suspend and multi-monitor remain unverified. |
| E-14 | **Blocked** | The APT archive host intermittently fails TLS verification during ISO builds. | External host availability. | The ISO uses the local staged packages; the risk is documented in `BUILD_STATUS.md`. |
| E-15 | **Critical** | Settings, Store and Sync did not start on the booted image. `flr-settings` exited with `env: 'python3\r': No such file or directory`, and the same CRLF shebang was in all three Python front ends. | Files written through the Windows working tree bypassed Git's `eol=lf` filter; the package copied those bytes, and the contracts imported the modules instead of executing the installed commands. | `debian/rules` strips CR from installed scripts and `design-system-test.py` rejects any CR byte in shipped text. Settings opens on the rebuilt image; the squashfs confirms LF shebangs for all three applications. Store and Sync were not launched visually because QEMU key injection was unreliable. |

## 3. What was already sound

These were checked and deliberately left alone:

- Hyprland window rules, gaps, borders, and the two calibrated easing curves.
- Waybar's three-zone layout, 38px grid, 16px icon box, and the bell-before-power order.
- Fuzzel's 24px line height, which is what makes the 24px icon family render at
  its designed size; adding `icon-size` back would regress it.
- GTK 3 `Adwaita-dark` and GTK 4 `Adwaita` plus dark preference. GTK 4 has no
  separate dark variant.
- Thunar's dark surfaces, Fluorine places glyphs and moss selection.
- The Flr applications' two-pane layout, inline status pill and toast feedback.
- `flr-ctl` destructive-action confirmation and the live-only installer gate.
- Default MIME handlers, xdg-user-dirs startup and the live autologin flow.

## 4. Root causes, grouped

1. **Surface-local ownership.** Visual rules were correct per file but had no
   shared source, so a change could not be made once and could not be checked
   across surfaces. The token layer and the cross-surface contract address this.
2. **Preference without a consumer.** `reduce_motion` existed in state and in
   the compositor, but no other surface read it. A preference is only real when
   every surface that animates consumes it.
3. **State coverage stopped at rest/hover/selected.** Focus, empty, error and
   destructive states were defined in prose but not consistently implemented.
   The audit added focus to the notification panel and raised the GTK ring.
4. **Copy written for the wrong container.** First-run text was sized for a
   terminal and placed in a 340px card. Short lines are now part of the copy
   standard.
5. **No product-level evidence loop.** Static contracts are necessary but do not
   render. The visual regression plan makes a booted screenshot the acceptance
   artifact for any visual claim.
6. **Packaging trusted the checkout.** Python imports passed while the installed
   shebang was unexecutable, because the tests loaded the module directly. The
   build now normalizes installed scripts and a byte-level contract rejects CR
   in every shipped text file.

## 5. Remaining debt

- The wallpaper wordmark is still slightly blocky at 1080p. It is a raster
  artifact of the 4K source, not a layout defect. A vector wordmark is the fix.
- The greeter and lock screen are not exercised end-to-end on installed media in
  this pass. The lock screen is captured; authentication success/failure is not.
- Hardware-only paths (audio, Bluetooth, Wi-Fi, GPU, suspend, multi-monitor) are
  unverified.
- Fuzzel cannot honour reduced motion for its own surface because it exposes no
  animation setting; the compositor layer fade is disabled instead.
- Text scaling is available through the toolkit but has no dedicated Settings
  control. Output scale is exposed; per-user text scale is not.
- System sounds are absent by decision, not by accident.
- The notification panel's title, `Clear all` and DND switch use a dim backdrop
  palette when the panel opens unfocused. The open state should meet contrast
  without requiring focus.
- The Settings Appearance page is taller than its 880x600 default window, so its
  wallpaper footer scrolls out of view. The window should fit the page or show a
  persistent scrollbar.

## 6. Verdict

The desktop now behaves like one system in the areas this pass touched: one
token source, one motion contract, one focus weight, one first-run voice. That
is a real quality improvement, not a decorative one. It is **not** a release
sign-off: hardware coverage, installed-system authentication and the vector
wordmark remain open, and the visual evidence is QEMU/TCG only.
