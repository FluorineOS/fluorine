# FluorineOS design system

This is the source-of-truth index for the AMOLED Void desktop. The detailed
implementation contract is
`fluorine-desktop/SOURCE_OF_TRUTH/DESIGN_SYSTEM.md`; the image-facing summary is
[`docs/DESIGN_SYSTEM.md`](../docs/DESIGN_SYSTEM.md). If a stylesheet, icon, or
window rule disagrees with this file, the file wins.

## Colour

| Token | Value | Use |
| --- | --- | --- |
| Void | `#000000` | Desktop, terminal, application body |
| Carbon | `#0A0D10` | Bar, headers, panels, launcher |
| Hairline | `#1C2229` | Surface and inactive window borders |
| Lime | `#B4F03A` | Focus, active border, primary action, matched text |
| Moss | `#2A3812` | Hover and selected fills |
| Text | `#E2E8F0` | Primary text and monochrome icons |
| Muted | `#8B949E` | Secondary text |
| Success / warning / error | `#3FB950` / `#D29922` / `#F85149` | Functional states only |

Lime is never a decorative fill and never the resting border. Every functional
colour is paired with a label or icon so colour is not the only signal. Text on
lime is void black.

## Type

Space Grotesk for chrome and application body, JetBrains Mono for terminal
output and short machine labels. Weights are 400 and 600 only. Panel, launcher,
and notification type is 11pt; application body is 15px (GTK 11pt). All-caps is
reserved for short section labels and state words.

## Icons

The `Fluorine` theme is a 24x24 grid with 1.5px primary geometry, 2px active
details, square caps, and mitred joins. Application glyphs use `#E2E8F0` plus
one `#B4F03A` detail; symbolic variants use `currentColor`. Sizes are 16px in
the bar and navigation, 24px in the launcher, and 32px in Store rows and
notifications.

An application name must have an application glyph. A shell status glyph with
the same base name must not overwrite it. Every visible desktop entry resolves
inside the theme; Adwaita is inherited only for cursors and names the theme does
not define.

## Geometry

| Element | Value |
| --- | --- |
| Bar | 38px high; 30px controls; 16px icon box; 4px gaps |
| Window | 2px border; 4px inner and 6px outer gap |
| Launcher | 40 columns, 8px padding, 10 rows at 24px line height |
| Notification panel | 360px wide, 6px from screen edge |
| Application header | 48px |
| Application sidebar | 210px |
| Corner radius | 0 everywhere |

No shadows, glows, gradients, or pills. A hairline is 1.5px in desktop CSS, 2px
in the compositor and Fuzzel, and 1px in native GTK where the toolkit snaps
fractional widths.

## Toolkit rules

- GTK 3: `gtk-theme-name=Adwaita-dark`, `gtk-icon-theme-name=Fluorine`,
  `gtk-font-name=Space Grotesk 11`.
- GTK 4: `gtk-theme-name=Adwaita` plus `gtk-application-prefer-dark-theme=1`.
  GTK 4 has no separate `Adwaita-dark` variant.
- Qt 5/6: Fusion style, Fluorine icon theme, the shipped colour file, menu icons
  off.
- Fuzzel derives its icon box from the row line height. The row is 24px; do not
  rely on an unsupported `icon-size` key.

## Verification

```sh
cd fluorine-artwork && python3 tests/design-system-test.py
cd fluorine-desktop && FLUORINE_ARTWORK=../fluorine-artwork \
    python3 tests/design-system-test.py
```

The contracts cover icon names and stroke rules, GTK/Qt settings, bar and
launcher geometry, the application type scale, window sizes, colours, and
desktop entries. They do not render a toolkit; a booted image is still required
before a visual change is called verified.
