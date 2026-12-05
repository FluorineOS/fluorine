# Customization and Configuration Ownership

FluorineOS ships a working desktop, not a template to assemble. This document says
which files are the distribution's, which are yours, how an upgrade treats each, and
how to carry a personalization forward without losing it or breaking the defaults.

The short rule: **edit files in `$HOME`; never edit files installed by a package.**

## Ownership layers

| Layer | Location | Who owns it | On upgrade |
| --- | --- | --- | --- |
| Installed programs and assets | `/usr/bin/flr-*`, `/usr/share/fluorineos/`, `/usr/share/backgrounds/fluorine/`, `/usr/share/applications/`, `/etc/xdg/mimeapps.list` | Packages | Replaced wholesale; edits are lost |
| Default configuration for new users | `/etc/skel/.config/**` | `fluorine-desktop` package | Refreshed by the package; existing homes untouched |
| Your configuration | `~/.config/**` | You | Never touched by `dpkg` or the package |
| Generated session state | `~/.local/state/fluorine/**` (wallpaper, shader, onboarding marker) | The `flr-*` tools | Kept; regenerated if removed |
| Sync repository and archives | `~/.local/state/fluorine/sync/` (see `flr-sync`) | `flr-sync` | Kept |
| System-wide policy | `/etc/default/keyboard`, `/etc/greetd/`, `/etc/apt/`, `/etc/snapper/` | Root, set at install | Not user customization; change deliberately |

A new account is created by copying `/etc/skel` into the home directory. After that
moment the two copies are independent: the package can improve `/etc/skel` on every
upgrade, and your `~/.config` keeps exactly what you wrote. That is the safety property,
and it is also why an existing user does not automatically receive a changed default.

## Where each component is customized

| Component | Default file | How to change it |
| --- | --- | --- |
| Hyprland | `~/.config/hypr/hyprland.lua` | Put additions and overrides in `~/.config/hypr/local.lua`, loaded last |
| Keybindings | `hyprland.lua` | Rebind in `local.lua`; list the result with `flr-keys` (`SUPER + /`) |
| Window rules | `hyprland.lua` | Add rules in `local.lua`; they apply after the shipped rules |
| Monitors | `hyprland.lua`, `~/.config/kanshi/config` | Add an `hl.monitor` rule in `local.lua`, or a `profile` in kanshi |
| Startup applications | `hyprland.lua` `hyprland.start` block | Register an additional `hyprland.start` handler in `local.lua` |
| Idle and lock policy | `~/.config/hypr/hypridle.conf`, `hyprlock.conf` | Settings > Workstation, or edit the files |
| Wallpaper | `~/.config/hypr/hyprlock.conf`, state file | `flr-wall set <path>`, `SUPER + W`, or Settings > Appearance |
| Gaps, border, input, idle timeout | `~/.config/fluorine/config.lua` | Settings, or `flr-config set <key> <value>` |
| Waybar | `~/.config/waybar/config.jsonc`, `style.css` | Edit directly; it is a user file |
| Terminal | `~/.config/kitty/kitty.conf` | Edit directly; check with `kitty --debug-config` |
| Launcher | `~/.config/fuzzel/fuzzel.ini` | Edit directly |
| Notifications | `~/.config/swaync/style.css`; behaviour in `~/.config/swaync/config.json` | Edit directly; `swaync-client --reload-css` after a style change |
| Fonts | No font file | Install font packages; select the family in kitty, Waybar CSS, or the desktop's font settings |
| Themes | `fluorine-artwork` theme packs, `~/.config/fluorine/tokens.css` | Switch with `flr-themes` or `flr-theme set <name>`; it rewrites only the colour keys, so a font, padding, or keybind edit survives a theme change |
| Default applications | `~/.config/mimeapps.list` | Edit directly; `/etc/xdg/mimeapps.list` is the fallback |
| User scripts | `~/.local/bin` | Put an executable there; it is first on the session `PATH` |

Nothing requires a dotfile framework. Every file above is a normal configuration file
with a documented owner.

### The Hyprland override file

`hyprland.lua` ends by loading `~/.config/hypr/local.lua` when it exists. The file is
created empty for new users and is never replaced. A missing file is not an error, so an
account created before this layer existed keeps working.

```lua
-- ~/.config/hypr/local.lua
hl.bind("SUPER + B", hl.dsp.exec_cmd("firefox"))
hl.monitor({ output = "HDMI-A-1", mode = "2560x1440@144", position = "auto", scale = 1 })
hl.window_rule({ match = { class = "^(Spotify)$" }, workspace = "5 silent" })

hl.on("hyprland.start", function()
    hl.exec_cmd("my-status-script")
end)
```

Accounts created before this layer existed do not have `local.lua`. Create it from the
shipped template (`cp /etc/skel/.config/hypr/local.lua ~/.config/hypr/local.lua`) and
merge any changed `hyprland.lua` through the defaults workflow below. New accounts get
both automatically.

Because the loader runs after every shipped rule, a later bind or rule wins. Keep the
file small: overrides only. If a default bind still behaves unexpectedly, list the live
binds with `flr-keys` and rebind the same combination in `local.lua`; keep
`hyprland.lua` as the shipped baseline so a defaults merge cannot erase your work.

## How upgrades interact with your files

- `dpkg` replaces package files only. Files in `$HOME` are not conffiles and are never
  rewritten by an upgrade.
- `/etc/skel` is refreshed, so **new accounts** get the current defaults. An existing
  account keeps its copy, including a copy that predates a new option.
- `flr-config` and `flr-wall` make narrow, reversible edits to user files: the idle
  timeout line in `hypridle.conf`, the background path in `hyprlock.conf`, and the keys
  they own in `config.lua`. Everything else in those files is preserved.
- A default that is removed or renamed keeps working in your copy until you merge; the
  shipped default stops producing it. `flr-config defaults diff` is where that shows up.

### Checking what changed

`flr-config defaults` compares your `~/.config` against the packaged defaults in
`/etc/skel/.config`. It is read-only:

```sh
flr-config defaults                    # same, differs, or missing, per file
flr-config defaults diff               # unified diff for every file that differs
flr-config defaults diff waybar/config.jsonc
flr-config defaults new                # stage <file>.new beside each difference
```

`defaults new` never replaces anything. It writes a sibling such as
`~/.config/kitty/kitty.conf.new` and leaves the original in place. Merge the parts you
want, then delete the `.new` file. An existing `.new` is left alone rather than
overwritten. `~/.config/hypr/local.lua` is excluded from the comparison because it is
yours by definition.

Three files normally differ because the tools own narrow parts of them:
`hypridle.conf` (the idle timeout), `hyprlock.conf` (the background path), and
`config.lua` (the keys `flr-config` writes). Read their diffs as generated state, not as
drift you caused by hand.

The typical merge:

```sh
flr-config defaults diff hypr/hyprland.lua
flr-config defaults new
diff -u ~/.config/hypr/hyprland.lua ~/.config/hypr/hyprland.lua.new
# apply the parts you want by hand, then:
rm ~/.config/hypr/hyprland.lua.new
hyprctl reload
```

For `config.lua`, the merge is simpler: newer versions add keys such as
`tap_to_click`, `natural_scroll`, `pointer_speed`, `repeat_rate`, `repeat_delay`, and
`reduce_motion`.
A missing key already falls back to the shipped default, so the session works; add the
keys from the diff to make them visible and editable. Settings writes a key the first
time you change it.

### Before and after

- Take a snapshot before a large personalization: `flr-snapshot create manual`
  (asks for authentication) or `flr-sync backup` for the configuration alone.
- `flr-sync` exports the tracked configuration (`~/.config/fluorine`, `hypr`, `waybar`,
  `kitty`, `fuzzel`, `swaync`, `kanshi`, `mimeapps.list`, and the shell startup files)
  into a versioned archive with a local Git history, supports a dry-run restore, and
  takes a Btrfs pre-restore snapshot. It is the supported backup path;
  `flr-config defaults` is the supported defaults comparison path. They solve different
  problems and neither replaces the other.
- To undo a single file, copy the shipped default over your copy while keeping a backup:
  `cp ~/.config/kitty/kitty.conf ~/.config/kitty/kitty.conf.bak-$(date +%s)` then
  `cp /etc/skel/.config/kitty/kitty.conf ~/.config/kitty/kitty.conf`.
- To undo a merge, delete the `.new` file; nothing was applied until you copied it.

### Validation

| Check | Command |
| --- | --- |
| Compositor configuration errors | `hyprctl configerrors` |
| Live keybinding list | `flr-keys` |
| Session and repository health | `flr-doctor` |
| Kitty merged configuration | `kitty --debug-config` |
| Waybar configuration | start it in a terminal: `waybar` prints the parse error and exits |
| Invalid or unrecognized config keys | `flr-config check` |
| Configuration drift | `flr-config defaults` |
| Configuration backup state | `flr-sync status` |

## Deprecation policy

When a shipped default is removed or renamed:

1. The replacement is added to the template and to the settings panel in the same
release. The release-level checklist is in [`UPGRADES.md`](UPGRADES.md).
2. The old key or setting keeps working in existing user copies for at least one
   release, or the release notes name the exact replacement. `flr-config check`
   reports a key it no longer recognizes, so a silent ignore is visible.
3. `flr-config defaults diff` shows the removal. Nothing is rewritten automatically,
   because a silent migration of a file the user owns is exactly what this layer exists
   to prevent.
4. Documentation and the settings panel name the replacement; a removed option that has
   no replacement is reported in the release notes.

## What not to do

- Do not edit anything under `/usr/share`, `/usr/bin`, or `/etc/xdg`; the next package
  upgrade replaces it.
- Do not copy the whole `/etc/skel` tree over an existing home directory; it overwrites
  every personalization, including `local.lua`.
- Do not run an unverified dotfile installer against this tree; it bypasses the
  ownership rules above.
- Do not use `pkexec` or root to edit a file in `$HOME`; nothing here requires it.
