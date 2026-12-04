# Desktop UX standards

These are the behavioural standards for the FluorineOS session. They complement
the visual contract in `DESIGN_SYSTEM.md`; a surface that satisfies the colours
but fails these rules is still unfinished.

## 1. Shell

- The bar is one 38px carbon strip with a single hairline. It has no floating
  islands, no centre module and no second accent.
- Left: workspaces 1–5, then the active window title, ellipsized at 36
  characters. Right: clock, mode, system, network, Bluetooth, volume, battery,
  notifications, tray, power.
- Every status module is icon + label except the bell, which keeps the same icon
  box and gains a lime dot when unread.
- Hover fills moss; it never draws an outline. The active workspace is the only
  permanent lime mark.
- A status that matters also changes text: `OFFLINE`, `MUTE`, `BT off`, `CHG`,
  `AC`. The glyph is a background image and cannot be recoloured.
- The clock opens the notification panel. Right-clicking the bell toggles Do Not
  Disturb.

## 2. Launcher

- `SUPER + D` opens Fuzzel with `Apps > ` and the placeholder
  `Search applications`.
- Ten rows, 24px line height, 8px padding, 40 columns, square 2px frame.
- Icons are the 24px Fluorine application glyphs. No 16px status glyph appears
  where an application identity belongs.
- Typing filters immediately. Enter launches the selection; Escape closes
  without side effects.
- Order is Fuzzel's match quality followed by launch frequency. The launcher is
  a search surface, not a static alphabetical application index; the best match
  is always the first row. The OS entry is named `Settings` so an exact
  `settings` query opens FluorineOS Settings before Qt or KDE configuration
  tools.
- The same surface is used for `flr-ctl`, `flr-keys`, clipboard history and the
  wallpaper/mode pickers, so one interaction model covers every menu.

## 3. Windows and workspaces

- Tiled by default. Floating is reserved for Settings, Store, Sync, the audio
  mixer, Bluetooth manager, display layout, screen reader, calculator, archive
  manager and the system monitor.
- Active border 2px lime; inactive 2px hairline. No shadow, no transparency, no
  rounded corner.
- `SUPER + arrows` and `SUPER + HJKL` move focus. `SUPER + SHIFT + arrows` swaps
  tiles. `SUPER + ALT + arrows` resizes. Pointer drag and resize are also bound.
- `SUPER + 1…0` switches workspace; the same chord with SHIFT moves the window.
- Workspace changes slide; they never scale or bounce.
- Closing a window preserves the split direction. This is deliberate: a layout
  that reshuffles on close makes keyboard resizing unpredictable.

## 4. Notifications

- The panel is 360px wide, carbon, square, 6px from the screen edge.
- Notification cards use a 3px urgency edge plus the summary colour. Colour is
  never the only signal.
- Low urgency is the transient confirmation from `flr-osd`, `flr-mode`,
  `flr-wall` and `flr-shader`; it carries the lime edge.
- Critical notifications do not auto-dismiss.
- `SUPER + N` opens history and Do Not Disturb. The bar bell also opens it;
  right-click toggles DND.
- The open panel keeps full text and control contrast even when it does not
  hold keyboard focus. An unfocused panel is still interactive.
- An empty panel says what the state is. It is not a blank rectangle.

## 5. Settings

- Ten sections: Appearance, Workstation, Input, Accessibility, Displays,
  Connectivity, Audio, Notifications, Power, System.
- Every control delegates to a `flr-*` command. The panel never holds a second
  copy of state that the command line cannot see.
- A successful change flashes the inline status pill; a failure uses a toast
  with the command's own message where one exists.
- A control that cannot work on this machine is disabled and explains why in a
  tooltip and a note. It is not silently absent.
- No dead controls, no placeholder tabs, no "coming soon".

## 6. Onboarding and first boot

- The live medium opens one notification naming the installer path. It does not
  open a wall of documentation.
- An installed first login opens the keybinding cheat sheet once. The marker is
  in the user's state directory, so the next login starts clean.
- `SUPER + /` always reopens the cheat sheet. Discoverability does not depend on
  the first-run hint.
- The desktop is usable before onboarding: the bar, launcher, terminal, files
  and settings all work without a wizard.
- No modal welcome flow, no account creation, no telemetry prompt.

## 7. Feedback and errors

- An action that takes longer than a frame reports progress. The Store and Sync
  use the inline status pill; installs also stream log output.
- An error names what failed and what the user can do. "Something went wrong"
  is not an error message.
- A destructive action requires an explicit confirmation: shutdown, restart,
  snapshot rollback, sync restore. The confirmation names the action, and the
  default selection is Cancel.
- A notification that confirms a change is transient and low urgency. It does
  not stack; `flr-osd` reuses one notification id.

## 8. Keyboard and accessibility

- Every shell action is reachable from the keyboard. Pointer gestures are an
  addition, not the only path.
- Focus is visible at 2px and is never removed without a replacement.
- Reduced motion stops compositor, GTK and SwayNC animation.
- Text is 11pt minimum in chrome and 10pt minimum in notification metadata. No
  10px application type.
- Body text is 13.1:1 on carbon; muted text is 6.4:1 and is metadata only.
- Orca reads GTK and Qt applications through AT-SPI. The compositor, bar, lock
  screen and greeter are not exposed; the Settings panel says so rather than
  implying full-session coverage.
- No action depends on colour alone.

## 9. Power and session

- Idle dims at 5 minutes, locks at 10, and suspends at 20 only while
  discharging.
- `SUPER + L` locks immediately. The lock screen uses the current wallpaper and
  the same palette as the session.
- Shutdown and restart are confirmed in `flr-ctl`; suspend is immediate because
  it is reversible.
- The live session skips greetd and starts Hyprland from tty1. An installed
  system uses greetd on vt 7.

## 10. Definition of done

A desktop change is done when:

1. The smallest coherent implementation is in the owning repository.
2. Both contract suites and the utility suite pass.
3. The change is committed and pushed to `main`.
4. A booted image shows the result, or the report says it was not viewed.
5. The design system, motion guide or UX standard is updated if the rule changed.
