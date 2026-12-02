# Motion and interaction guidelines

Motion in FluorineOS is functional. It explains where a surface came from,
confirms that an action happened, and then gets out of the way. It is never a
performance, never delays input, and never runs when the user asked for less
motion.

## 1. Timing scale

All durations come from `fluorine-artwork/theme/tokens.json` (`motion`).

| Token | Value | Use |
| --- | --- | --- |
| `instant_ms` | 90 | Press feedback, colour change on a control that is already under the pointer |
| `hover_ms` | 120 | Bar module hover, workspace hover, button hover in the shell |
| `surface_ms` | 150 | Launcher, notification panel, menus, tooltips, layer fades |
| `window_ms` | 180 | Window open/close, workspace slide, focus border change |

Rules:

- A hover or press must acknowledge the pointer within one frame; 120ms is the
  outer limit for a hover fill.
- A surface may enter in 150ms. It must not take longer than 180ms to become
  usable.
- Exit is never slower than entry. A closing panel that lingers feels broken.
- Durations are linear multiples of a single scale, not per-widget inventions.
  A new component picks the nearest token instead of a new number.

## 2. Easing

Two curves, both monotonic and bounded by `[0, 1]` on the value axis:

| Name | Curve | Character |
| --- | --- | --- |
| `fluorineOut` | `cubic-bezier(0.16, 1.0, 0.30, 1.0)` | Decelerating; the default for windows, borders and surfaces |
| `fluorineOutFast` | `cubic-bezier(0.25, 1.0, 0.50, 1.0)` | Same shape with a flatter tail; exits and fades |

No springs. No overshoot. No bounce. No elastic. A control that overshoots its
own bounds reads as imprecise, which is the opposite of the product goal.

## 3. Surface matrix

| Surface | Motion | Owner | Duration |
| --- | --- | --- | --- |
| Window open | `popin 97%` + fade | Hyprland | ~180ms |
| Window close | `popin 97%` + fade | Hyprland | ~180ms |
| Window move/resize | compositor interpolation | Hyprland | ~180ms |
| Workspace change | slide | Hyprland | ~180ms |
| Focus border | colour interpolation | Hyprland | ~150ms |
| Bar module hover | background/colour | Waybar CSS | 120ms |
| Workspace hover/active | background, colour, underline | Waybar CSS | 120ms |
| Launcher | compositor layer fade | Hyprland | ~150ms |
| Notification panel | compositor layer fade + SwayNC slide | Hyprland / SwayNC | 150ms |
| Notification card dismissal | SwayNC transition | SwayNC | 150ms |
| GTK widget state change | toolkit transition | GTK | Toolkit default, disabled by reduced motion |
| Lock screen | none; it replaces the session | hyprlock | 0ms |
| Terminal | none | Kitty | 0ms |

Fuzzel exposes no animation setting. Its only motion is the compositor layer
fade. This is an upstream limit, not a missing configuration.

## 4. Reduced motion

Reduced motion is a session preference stored as `reduce_motion` in
`~/.config/fluorine/config.lua`. It is changed from **Settings → Accessibility**
or with:

```sh
flr-config set reduce_motion 1
```

`flr-config apply` then does all of the following:

1. Sets Hyprland `animations:enabled 0`.
2. Sets `gtk-enable-animations=false` in `~/.config/gtk-3.0/settings.ini` and
   `~/.config/gtk-4.0/settings.ini`. This covers GTK applications, Waybar and
   SwayNC CSS transitions.
3. Sets SwayNC `transition-time` to `0` in `~/.config/swaync/config.json` and
   reloads the daemon when it is running.

Turning it off restores `true` and `150` respectively. The operation is
idempotent: a login does not rewrite a file whose value already matches.

What reduced motion deliberately does **not** disable:

- The text cursor blink in a terminal or entry. It is a functional position
  indicator, not a transition.
- The compositor's instant frame on workspace change. The change still happens;
  it simply does not slide.
- Progress indicators. A progress state must still communicate that work is
  happening, or the interface becomes less usable.
- The lock screen. It is a security boundary and must appear immediately.

## 5. Interaction states

Every interactive surface implements this table. A missing state is a defect.

| State | Visual | Must also |
| --- | --- | --- |
| Rest | Carbon surface, hairline border, text `#E2E8F0` | Remain readable at 4.5:1 |
| Hover | Moss fill, border unchanged | Not shift layout |
| Focus | 2px accent ring, 2px offset | Be visible without relying on colour alone; keep the selected fill |
| Selected | Moss fill plus accent edge | Keep the label `#E2E8F0` |
| Pressed | Moss fill; accent label only on the pressed control | Release without a stuck state |
| Primary | Accent fill, black text/icon | Never place accent text on moss |
| Disabled | Muted at reduced opacity, hairline border | Not respond to hover or focus |
| Destructive | Error colour on the label or edge | Keep the fill carbon; require confirmation |
| Busy | Inline status pill or progress | Explain what is happening, not just spin |
| Empty | One sentence naming the state and the next action | Not leave a blank panel |

Focus is the state most often skipped. The GTK stylesheets and the notification
panel now ship a 2px ring; the compositor uses a 2px active border. A pointer
user never sees the ring in GTK 4 because it is `:focus-visible`; a keyboard user
always does.

## 6. What must not animate

- A control that the user is already dragging.
- Text reflow on hover. If a label changes width, the layout is wrong.
- The bar on workspace change. The workspace marker moves; the bar does not.
- Any animation that blocks input, including a modal fade that swallows the
  first keypress.
- Decorative loops, pulses or breathing effects in chrome.
- Window shadows or glows that grow on focus. Focus is a border, not a halo.

## 7. Verification

Static:

```sh
cd fluorine-artwork && python3 tests/design-system-test.py
cd fluorine-desktop && FLUORINE_ARTWORK=../fluorine-artwork \
    python3 tests/design-system-test.py
cd fluorine-desktop && bash tests/run-tests.sh
```

The desktop contract checks the 150ms SwayNC default, the 120ms Waybar hover,
the presence of `apply_motion`, the GTK key and the SwayNC rewrite. The utility
suite toggles `reduce_motion` on and off and checks all three surfaces.

Visual: open a window, switch a workspace, open the launcher and a notification,
then repeat with reduced motion enabled. Record the observations in
[`VISUAL_REGRESSION_PLAN.md`](VISUAL_REGRESSION_PLAN.md). Configuration alone is
not evidence of smoothness.
