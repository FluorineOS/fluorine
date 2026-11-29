# Accessibility

What the FluorineOS desktop does today, what was improved in this pass, what is
measured, and what has not been tested. Accessibility claims are limited to observable
configuration and static checks; nothing here has been verified with a screen reader,
braille display, or switch device on hardware.

## Implemented in this pass

| Improvement | Where | Backed by |
| --- | --- | --- |
| Accessibility section in the settings panel | Settings > Accessibility | `flr-settings`, `fluorine-desktop` |
| Screen reader launch, discoverable from the menu and the panel | `SUPER + Escape` > Screen Reader; Settings > Accessibility | `orca` package, `flr-ctl`, `flr-settings` |
| Reduce motion toggle | Settings > Accessibility | `flr-config` key `reduce_motion`, `hyprctl keyword animations:enabled` |
| 2.0 output scale | Settings > Displays | `hyprctl keyword monitor` |
| Keyboard cheatsheet reachable from Accessibility | Settings > Accessibility > Show keybindings | `flr-keys` |
| Documented keyboard-only paths and barriers | this document, `docs/SETTINGS.md` | static audit |

Reduce motion is stored in `~/.config/fluorine/config.lua` and applied by
`flr-config apply`, which the Hyprland start hook already runs. It disables Hyprland
window, workspace, and layer animations. Waybar and SwayNC CSS transitions are separate
and are not affected.

## Already supported

- **Keyboard operation of the session.** Every window action, workspace switch, capture,
  launcher, menu, and settings panel has a binding; `SUPER + /` opens a searchable,
  read-only list generated from the live compositor state.
- **Keyboard-native system tools.** `fuzzel` (launcher and menus), `nmtui` (network),
  `bluetui`/`bluetoothctl` (Bluetooth), `pulsemixer` (audio), `btop`, `flr-store`, and
  the SwayNC control centre all operate without a pointer.
- **Visible keyboard focus in the settings panel.** Buttons, switches, sliders, the
  sidebar, and wallpaper tiles carry a 1.5px lime `:focus-visible` outline, verified in
  the stylesheet rather than assumed from the toolkit default.
- **Screen reader available, not enabled.** `orca` is installed in the image and speaks
  to GTK and Qt applications through AT-SPI. It is launched on demand; it is not
  autostarted.
- **Notifications** carry text, a coloured left edge, and a card title, so unread and
  critical states are not conveyed by colour alone. The control centre has documented
  keyboard navigation, including `Shift+D` for Do Not Disturb.
- **Text-only status in the bar.** Volume, network, Bluetooth, battery, power profile,
  and workstation mode all print words or numbers; colour is redundant emphasis, not the
  only signal.
- **Pointer and keyboard tuning.** Pointer speed, touchpad tap/scroll/typing behaviour,
  key repeat rate and delay are adjustable from Settings > Input.
- **Login is keyboard-only.** `tuigreet` runs with `--asterisks`, so password entry gives
  visible character-count feedback, and the session command is `start-hyprland`.
- **Confirmations do not trap focus.** Power actions require selecting the action again
  in a Fuzzel prompt with Cancel first, and the settings panel reports results with an
  inline status pill instead of a modal dialog.

## Measured contrast

Ratios are WCAG 2.1 relative luminance against the token's actual background.

| Foreground | Background | Ratio | Verdict |
| --- | --- | --- | --- |
| `#e2e8f0` primary text | `#000000` | 17.03:1 | AAA |
| `#e2e8f0` primary text | `#0a0d10` panel | 15.80:1 | AAA |
| `#b4f03a` accent text | `#000000` | 15.47:1 | AAA |
| `#f85149` error text | `#000000` | 6.26:1 | AA |
| `#d29922` warning text | `#000000` | 8.32:1 | AAA |
| `#3fb950` success text | `#000000` | 8.27:1 | AAA |
| `#6e7681` muted text | `#000000` | 4.57:1 | AA (normal text, barely) |
| `#6e7681` muted text | `#0a0d10` panel | 4.24:1 | **Fails AA for normal text** |

The muted token is a fixed part of the design language, so it was not changed in this
pass. Where it is used for small panel headings and secondary rows on elevated surfaces,
it falls below the 4.5:1 threshold. This is recorded as a barrier with a concrete
recommendation below rather than silently altering the palette.

## Text sizes

| Surface | Font | Size |
| --- | --- | --- |
| Waybar | Inter | 11pt |
| Fuzzel | JetBrains Mono | 11pt |
| kitty | JetBrains Mono | 11.0 |
| SwayNC | Inter | 11pt |
| Settings panel | Inter / JetBrains Mono | 10-13px |
| Lock screen status | JetBrains Mono | 13-15px |
| Lock screen clock | Inter | 132px |
| Greeter | console font | terminal default |

These are user-owned files and can be raised without a rebuild. There is no system-wide
text-size control; the display scale is the session-wide lever.

## Barriers that remain

1. **Muted small text on elevated surfaces fails AA.** Panel headings are 10px and row
   subtitles 11px at 4.24:1 on `#0a0d10`. Either the muted token needs a maintainer
   decision to lighten (for example to about `#8b949e`, which would clear 4.5:1), or
   those labels need to move to the primary text token.
2. **Window focus is colour-only.** The active window is distinguished by a lime border
   against `#1c2229`; there is no width, shape, or title-bar cue. Low-vision users who
   cannot separate those colours have no alternative signal.
3. **Waybar is not keyboard navigable and exposes no accessible objects.** Its modules
   answer pointer clicks only. The same actions are reachable through `flr-ctl`,
   `flr-keys`, and the settings panel, which is the mitigation, not a fix.
4. **The compositor and layer surfaces are not exposed to Orca.** Hyprland, Waybar,
   Fuzzel, SwayNC, and the lock screen do not publish AT-SPI trees. Orca can read GTK and
   Qt application content; it cannot read the bar or describe window layout.
5. **The lock screen has no screen reader and no large-text option.** `hyprlock` draws
   text at fixed sizes (13-15px status, 132px clock); the password field and failure text
   are visible but not assistive-technology accessible.
6. **The greeter is a terminal UI.** It is fully keyboard operable and shows password
   asterisks, but `tuigreet` offers no screen reader or magnification support.
7. **No high-contrast theme and no magnifier.** The palette is fixed; there is no
   high-contrast variant, and no screen magnifier is installed.
8. **No on-screen keyboard or switch-access tool** ships with the image.
9. **Reduced motion is partial.** It stops compositor animations; Waybar and SwayNC keep
   their 120ms CSS transitions, and GTK applications keep toolkit animations.
10. **Mixed-DPI scaling is uniform in the panel.** Settings applies one scale to every
    output; per-monitor scale is a `wdisplays` task and is not persisted automatically.

## Keyboard-only paths

| Task | Route |
| --- | --- |
| Open settings | `SUPER + comma`, or `SUPER + Escape` then Settings |
| Move around settings | `Tab` / `Shift+Tab`; `Enter` or `Space` activates; arrows adjust scales |
| See every binding | `SUPER + /` (`flr-keys`) |
| Launch applications | `SUPER + D` (Fuzzel), type to filter |
| Network | `SUPER + Escape` > Network Settings, or the bar module's pointer click |
| Bluetooth | `SUPER + Escape` > Bluetooth Devices |
| Audio | media keys, `SUPER + Escape` > Audio Mixer |
| Notifications | `SUPER + N`; `Shift+D` toggles Do Not Disturb inside the panel |
| Lock | `SUPER + L` |
| Log out, reboot, shut down | `SUPER + Escape` > session action; destructive actions ask for confirmation |
| Screen reader | `SUPER + Escape` > Screen Reader, or Settings > Accessibility |

## Scaling and text size

Display scale is available at 1.0, 1.25, 1.5, and 2.0 from Settings > Displays and
applies uniformly. The compositor scales Waybar, SwayNC, Fuzzel, and application windows;
fonts declared in points (kitty, Fuzzel, Waybar) follow the output scale. For a mixed
HiDPI pair, arrange per-output scale with `wdisplays` and capture it in a `kanshi`
profile; see `docs/CUSTOMIZATION.md`.

Font sizes are deliberately editable in user files: `kitty.conf` (`font_size`),
`fuzzel.ini` (`font`), Waybar `style.css` (`font-size`), and the settings panel's own CSS
are user-owned. There is no system-wide text-size slider.

## Not tested

- Orca with GTK4/libadwaita applications, AT-SPI bus activation on a real session, and
  speech output quality.
- Braille (`brltty` is not installed), switch access, head tracking, and magnification.
- Colour-vision deficiency with the lime/red/green status colours in the bar.
- The lock screen and greeter with any assistive technology.
- Reduced motion under a live compositor (the key and the apply path are tested; the
  visual result is not).
- Touchpad and keyboard behaviour on physical hardware.

## Recommended next steps

1. Decide the muted-token contrast question; it is the only measured AA failure in the
   shipped palette.
2. Add a non-colour active-window cue, or document a user-side border width/colour
   override in `local.lua`.
3. Ship and document a high-contrast stylesheet variant for Waybar, SwayNC, and the
   settings panel.
4. Package an on-screen keyboard and a magnifier only if the maintainer accepts the
   dependency; neither is in the image today.
5. Add accessibility cases to `TEST_PLAN.md` for Orca, keyboard-only installation, and
   reduced motion, so the claims move from configuration to evidence.
