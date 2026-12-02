# Application integration guidelines

An application is part of FluorineOS when it inherits the session's colour,
type, icon and focus rules without losing its upstream behaviour. The rule is
integration, not reimplementation: do not fork an upstream application to move
one button.

## 1. What the system owns

| Layer | Source | Installed by |
| --- | --- | --- |
| Colour tokens | `fluorine-artwork/theme/tokens.css` and `tokens.json` | `fluorine-artwork` |
| GTK 3/4 palette and focus | `skel/.config/gtk-3.0/gtk.css`, `gtk-4.0/gtk.css` | `fluorine-artwork` |
| GTK settings | `settings.ini` in both toolkit directories | `fluorine-artwork` |
| Qt palette | `qt/colors/fluorine.conf` + qt5ct/qt6ct | `fluorine-artwork` |
| Icons | `Fluorine` theme | `fluorine-artwork` |
| Flr application CSS | inline block in each `flr-*` Python utility | `fluorine-desktop` |
| Window rules | `hyprland.lua` | `fluorine-desktop` |

The application owns its content and behaviour. It does not own a second
palette, a second icon family, a rounded corner, or a drop shadow.

## 2. GTK applications

GTK 3 and GTK 4 applications receive the palette automatically when
`fluorine-artwork` is installed:

- GTK 3 selects `Adwaita-dark` explicitly. The dark preference alone is not
  honoured by every XFCE/GTK3 application; Thunar opened light without it.
- GTK 4 selects `Adwaita` plus `gtk-application-prefer-dark-theme=1`. GTK 4 has
  no separate `Adwaita-dark` variant.
- Both import `../fluorine/tokens.css` from the user's config directory. The
  relative import is deliberate: it resolves without a hard-coded absolute path
  and works in a live session, an installed system and a test home.
- Focus is a 2px accent ring. Do not replace it with a shadow or a colour-only
  change.

An upstream GTK application that ships its own stylesheet may override these
names. That is acceptable when the override is part of the application's
identity (a code editor's syntax colours, an image viewer's canvas). It is not
acceptable to reintroduce a light surface, a blue selected row or a different
icon family in chrome.

## 3. Flr applications

`flr-settings`, `flr-store` and `flr-sync` are single-file GTK 4 utilities. Each
one loads the shared token provider, then its own stylesheet:

```python
def install_tokens():
    """Load the shared token layer below the application stylesheet."""
    provider = Gtk.CssProvider()
    for candidate in TOKEN_FILES:
        ...
    display = Gdk.Display.get_default()
    if display is not None:
        Gtk.StyleContext.add_provider_for_display(
            display, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION - 1
        )
```

Rules for a new screen:

1. Use `@flr_canvas`, `@flr_carbon`, `@flr_hairline`, `@flr_accent`,
   `@flr_moss`, `@flr_text`, `@flr_muted` and the functional tokens. A raw hex
   colour in application CSS fails the desktop contract.
2. Use 15px body, 13px secondary, 12px mono value, 11px micro label. No 10px
   type and no 500/700 weight.
3. Square corners only. A panel is a `1.5px` hairline on carbon, not a card.
4. A control that changes state must report it. Use the inline status pill for
   success and a toast for a failure that needs the user's attention.
5. A destructive action needs a confirmation. A disabled control needs a
   tooltip that says why it is disabled.
6. An empty list is a sentence, not an empty box. Name the state and the next
   action.
7. Add the token provider once, at application activation, before the app CSS.

The embedded `FALLBACK_TOKENS` block exists for a bare development checkout and
for the window between a desktop upgrade and an artwork upgrade. It is a
fallback, not a second palette; the contract requires it to define every token.

## 4. Qt applications

Qt 5 and Qt 6 use Fusion with the Fluorine colour file, the Fluorine icon theme
and `menus_have_icons=false` to match GTK. `QT_QPA_PLATFORMTHEME=qt6ct` is set in
`hyprland.lua`. A Qt application that hard-codes its own palette is an upstream
decision; do not patch the toolkit to win the argument.

Known limit: Qt widgets do not share GTK metrics. The system standardises fonts,
icons, colours and square geometry; it does not pretend the two toolkits render
identically.

## 5. Icons

- Application identity uses an `apps/` glyph on the 24px grid. Full colour, one
  lime detail.
- Shell chrome uses the symbolic variant, which follows `currentColor`.
- A status glyph must not overwrite an application glyph with the same base
  name. `tests/design-system-test.py` in `fluorine-artwork` checks this.
- If a name is missing, add it to `tools/generate-icons.py` and the alias list;
  do not let an Adwaita multicolour icon appear in the launcher.

## 6. Window integration

Floating is reserved for modal utilities. The compositor rule and the
application's `set_default_size` must agree; the desktop contract checks
Settings, Store and Sync. A new floating utility needs a rule in
`hyprland.lua`, a default size in the application, an entry in the design
system and a contract check.

Tiled applications open where the layout puts them. Do not centre a tiled
window, and do not give it a fixed size that fights the tile.

## 7. Adding an application: checklist

- [ ] Installs on Debian 13 without a new runtime dependency.
- [ ] Uses the Fluorine icon theme, or ships a glyph that follows the grid.
- [ ] GTK/Qt palette resolves to carbon/void, not a light default.
- [ ] Header is 48px carbon with a 1.5px bottom hairline.
- [ ] Focus is visible at 2px.
- [ ] Empty, busy, error and destructive states are defined.
- [ ] Keyboard reachable: Tab order, Enter/Escape, and no pointer-only action.
- [ ] Window rule and default size agree, if it floats.
- [ ] Contract suites pass.
- [ ] A booted screenshot is added to the visual evidence before calling it done.
