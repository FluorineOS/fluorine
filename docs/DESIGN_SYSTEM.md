# Desktop Design System

FluorineOS has one visual language for the session, the shell, and the
applications shipped with the image. This page is the short reference; the
canonical, component-by-component specification lives in
[`fluorine-desktop/SOURCE_OF_TRUTH/DESIGN_SYSTEM.md`](https://github.com/FluorineOS/fluorine-desktop/blob/main/SOURCE_OF_TRUTH/DESIGN_SYSTEM.md).

## Tokens

The eleven values below are defined once in
`fluorine-artwork/theme/tokens.css` and imported by GTK 3/4, Waybar, SwayNC and
the Flr applications. Hyprland, Fuzzel, hyprlock, Kitty and Qt use the same
values in formats that cannot import CSS; `theme/tokens.json` is the
machine-readable mirror the contracts check. A raw hex colour in a surface
stylesheet is a defect.

| Token | Hex | Role |
| --- | --- | --- |
| Void | `#000000` | Desktop, application pages, terminal |
| Carbon | `#0A0D10` | Bar, headers, panels, launcher, notifications |
| Hairline | `#1C2229` | 1.5px borders and separators; inactive window frame |
| Lime | `#B4F03A` | Active workspace, focus, selection edge, primary action, unread dot |
| Accent ink | `#000000` | Text and icons on a lime fill |
| Moss | `#2A3812` | Hover and selected fill |
| Text | `#E2E8F0` | Primary text and monochrome icons |
| Muted | `#8B949E` | Metadata, inactive labels, disabled content |
| Success | `#3FB950` | Functional success only |
| Warning | `#D29922` | Functional warning only |
| Error | `#F85149` | Functional failure and critical notifications only |

Lime is a state colour, not a surface colour. It marks what the user has
selected, focused, or can act on, and nothing else. No other accent is added
without a functional role and a label or icon so colour is never the only
signal.

## Geometry

- Corner radius is **0** on every shell surface, window, panel, tooltip, and
  notification card.
- Hairlines are 1.5px in desktop CSS, 2px in the compositor and Fuzzel, and 1px
  in native GTK stylesheets. No surface mixes widths or uses 3px.
- Spacing uses **4, 8, 12, 16, 24px** only.
- The bar is 38px high with 30px controls, 16px glyphs at x=8, labels at x=32,
  and 10px after the label. The bar has a 4px vertical and 8px horizontal
  inset.
- Window gaps are 4px inner and 6px outer; the active window has a 2px lime
  frame and the inactive window a 2px hairline.
- No drop shadows, glows, gradients, or rounded pills. The bar, launcher, and
  notification panel may use the compositor's small blur because they float
  over content; window content stays opaque.

## Type

| Role | Family | Size |
| --- | --- | --- |
| Bar, launcher, notifications | Space Grotesk | 11pt |
| Application body | Space Grotesk | 15px |
| Application secondary | Space Grotesk | 13px |
| Window titles, metadata, section labels | JetBrains Mono | 13px / 11px |
| Terminal | JetBrains Mono | 11pt |

Weights are 400 and 600. All-caps is reserved for 11px mono section labels and
short state words. Nothing is smaller than 10pt (13px).

## Icons

The `Fluorine` icon theme is the only family in the shell. It is a 24x24 grid
with 1.5px primary geometry, 2px active details, square caps, and mitred joins.
Full-colour application icons use `#E2E8F0` plus one `#B4F03A` detail; symbolic
variants use `currentColor` so hover and selection recolour them.

Sizes: **16px** in the bar and navigation, **24px** in launcher results,
**32px** in Store rows and notifications. The theme inherits `Adwaita,hicolor`
only for names it does not draw; a missing name is added to the theme rather
than filled with an unrelated family. Application identities keep a dedicated
app-grid glyph; a shell status glyph never overwrites the launcher artwork.

GTK 3 selects `Adwaita-dark`, GTK 4 selects `Adwaita` with the dark preference,
and Qt 5/6 use Fusion with the same icon theme and colour file. The explicit
GTK 3 variant is required because Thunar ignored the dark preference alone.

## Components

- **Panel:** workspaces and the window title on the left; clock, workstation
  mode, SYS, network, Bluetooth, volume, battery, notifications, tray, and power
  on the right. The clock heads the status cluster rather than being centred, so
  it cannot collide with the modules at 1280-1440px. Every module is icon +
  label; the notification bell is the only icon-only control and gains a lime
  dot when unread.
- **Launcher:** one square carbon panel, `Apps > ` prompt, 10 rows at a 24px
  line height, 24px icons, 8px padding, lime on the matched text only. Fuzzel
  derives the icon box from the line height, so the row height is also the
  icon-size control.
- **Notifications:** 360px panel inset 6px from the screen edge, 32px icons,
  1.5px card hairline with a 3px urgency edge, lime reserved for low-urgency
  confirmations and the unread dot.
- **Applications:** 48px carbon header, 210px sidebar, 16px page padding,
  carbon panels with 1.5px hairlines, square controls, and lime only for the
  selected row and primary action. Default floating sizes: Settings 880x600,
  Store 980x680, Sync 920x620.

## States

| State | Treatment |
| --- | --- |
| Hover | Moss fill; no border width change |
| Focus | 2px lime frame or lime underline |
| Selected | Moss fill plus lime edge; text stays `#E2E8F0` |
| Primary | Lime fill with black text |
| Disabled | Muted text at 50% opacity; no hover |
| Destructive | Error colour on the label or edge; fill stays carbon |

Focus is always visible through a 2px accent ring, underline, or fill in
addition to colour. The 2px ring is the GTK and notification-panel standard; a
1px outline was too easy to lose on the black canvas.

## Motion

Motion uses four durations: 90ms press feedback, 120ms hover, 150ms surfaces
and 180ms windows. Both curves are monotonic ease-out; nothing bounces or
overshoots. Reduced motion disables Hyprland animation, GTK transitions (GTK 3
and 4, including Waybar and SwayNC CSS) and the SwayNC slide. The full contract
is [`SOURCE_OF_TRUTH/MOTION_AND_INTERACTION.md`](../SOURCE_OF_TRUTH/MOTION_AND_INTERACTION.md).

## Verifying a change

The companion repositories carry static contracts:

```sh
cd fluorine-artwork && python3 tests/design-system-test.py
cd fluorine-desktop && FLUORINE_ARTWORK=../fluorine-artwork \
    python3 tests/design-system-test.py
```

These check icon names and stroke rules, GTK/Qt settings, the shared token
layer, bar and launcher geometry, the application type scale, window-rule
sizes, colours, motion defaults, and desktop entries. They do not render GTK or
Waybar; a booted ISO is still required before claiming a visual change is
verified. See the [visual regression plan](../SOURCE_OF_TRUTH/VISUAL_REGRESSION_PLAN.md)
for the capture matrix, and the [experience audit](../SOURCE_OF_TRUTH/EXPERIENCE_AUDIT.md)
for what remains open.
