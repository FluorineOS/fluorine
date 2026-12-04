# Desktop UI change checklist

Use this checklist before opening a change that adds or alters a desktop
surface. It is the acceptance gate for a new panel, dialog, application,
notification or shell module. A change that cannot tick a line must say why in
the pull request, not silently omit it.

## Contract

- [ ] Colours come from `fluorine-artwork/theme/tokens.css` or `tokens.json`;
      no raw hex value was added to a surface stylesheet.
- [ ] A new semantic role was added to both token files and documented in
      `DESIGN_SYSTEM.md` before a component used it.
- [ ] Type uses the approved scale: 11pt chrome, 15px GTK application body,
      10pt metadata minimum. No weight outside 400/600.
- [ ] Geometry uses square corners, 1.5px desktop hairlines, 2px compositor
      and Fuzzel borders, 8px shell rhythm, and the documented window size.
- [ ] Icons are Fluorine 24x24 glyphs at the documented 16/24/32px size. No
      Adwaita multicolour fallback, no 16px status glyph as an application.
- [ ] The component does not introduce a second accent, shadow, glow, gradient,
      transparent surface or rounded pill.

## Interaction

- [ ] Rest, hover, focus, selected, pressed, disabled, busy and empty states
      are implemented where they apply.
- [ ] Keyboard focus is visible at 2px and keyboard-only operation reaches
      every action.
- [ ] Escape closes the surface without side effects; Enter activates the
      current control; the default destructive action is Cancel.
- [ ] The control reports success and failure; no dead control, placeholder or
      “coming soon” state ships.
- [ ] Motion uses the 90/120/150/180ms scale and an approved ease-out curve.
      Nothing blocks input, bounces or overshoots.
- [ ] Reduced motion is respected through the existing `reduce_motion` path,
      not by adding a second preference.

## Integration

- [ ] A floating utility has a Hyprland window rule with matching
      `set_default_size`, and the desktop contract was updated.
- [ ] GTK 3, GTK 4 and Qt behaviour was checked in a real toolkit; upstream
      differences are documented rather than forced with a broken override.
- [ ] File dialogs, context menus, tooltips, scrollbars and authentication
      dialogs were inspected if the component opens them.
- [ ] No duplicate configuration or unused service, asset or animation was
      introduced.

## Verification

- [ ] `python3 tests/design-system-test.py` passes with the artwork checkout.
- [ ] `bash tests/run-tests.sh` passes.
- [ ] The component was rendered on a booted ISO at 1920x1080, not inferred
      from CSS alone.
- [ ] The visual regression set was updated with the affected surface IDs.
- [ ] The commit is focused, has a message that names the user-visible change,
      and is pushed to `main`; the push is verified.

## Review questions

1. Does this look like it was designed for FluorineOS, or merely placed on it?
2. Is any text clipped, dimmed without a state reason, or below the type floor?
3. Can a keyboard user discover, operate and dismiss it?
4. Does it still behave when opened twice, closed mid-transition or opened
   while another panel is visible?
5. Is every value traceable to the design system or a documented upstream
   limit?
