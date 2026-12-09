# System Settings and Control Surfaces

Where every everyday setting lives, which component actually applies it, and what it
cannot do. The rule across the desktop is that a graphical control and its keyboard
equivalent write the same state; nothing in `flr-settings` reimplements a subsystem.

## Quick reference

| Setting | Where | Applies through |
| --- | --- | --- |
| Wallpaper | Settings > Appearance, `SUPER + W`, `flr-wall set <path>` | `flr-wall` (swaybg, hyprlock) |
| Display shader | Settings > Appearance, `SUPER + SHIFT + N` | `flr-shader`, Hyprland `decoration:screen_shader` |
| Window gaps, border width | Settings > Appearance, `flr-config set` | `flr-config` to `hyprctl keyword` |
| Workstation mode | Settings > Workstation, `SUPER + M` | `flr-mode` |
| Idle lock timeout | Settings > Workstation | `flr-config` (config.lua and hypridle) |
| First-login welcome | Settings > Workstation | `flr-welcome` marker file (`~/.local/state/fluorine/welcomed`) |
| Pointer speed | Settings > Input | `flr-config` to `hyprctl input:sensitivity` |
| Touchpad tap, scroll, typing | Settings > Input | `flr-config` to `hyprctl input:touchpad:*` |
| Key repeat rate and delay | Settings > Input | `flr-config` to `hyprctl input:repeat_*` |
| Keybinding list | Settings > Accessibility, `SUPER + /` | `flr-keys` (read-only, from `hyprctl binds`) |
| Screen reader | Settings > Accessibility, `SUPER + Escape` > Screen Reader | `orca` over AT-SPI for GTK and Qt applications |
| Reduced motion | Settings > Accessibility | `flr-config` key `reduce_motion`; Hyprland animation, GTK animations and the SwayNC transition |
| Monitor list and scale | Settings > Displays | `hyprctl monitors`, `hyprctl keyword monitor` |
| Monitor layout | Settings > Displays > Open wdisplays | `wdisplays`; `kanshi` restores profiles |
| Network status and connections | Settings > Connectivity, Waybar network module | `nmcli`, `nmtui` in a floating terminal |
| Bluetooth devices | Settings > Connectivity, Waybar module | `flr-bt` (GTK, over `bluetoothctl`); Blueman from the launcher; `flr-tui bluetoothctl` in a terminal |
| Volume and mute | Settings > Audio, media keys | `wpctl`; `flr-osd` reports key changes |
| Audio routing | Settings > Audio > Open mixer, or the Waybar audio module | `pavucontrol`; PipeWire/WirePlumber |
| Theme | `flr-themes` from the launcher, or `flr-theme set <name>` | `flr-theme`; rewrites the GTK token layer, the Qt palette, Fuzzel, hyprlock, and the Hyprland border, and reloads Waybar and SwayNC |
| Do Not Disturb | Settings > Notifications | `swaync-client --dnd-on/--dnd-off` |
| Power profile | Settings > Power, Waybar power badge | `power-profiles-daemon` |
| Battery state | Settings > Power | read-only from `/sys/class/power_supply` |
| Applications | `SUPER + S`, `flr-store` | Flatpak and the curated catalogue |
| Snapshots | Settings > System | `flr-snapshot` through `pkexec` |
| Updates | Settings > System, Waybar SYS right-click | `flr-update` (snapshot first) |
| Diagnostics | Settings > System, `flr-doctor` | read-only report, redacted export |
| System summary | Settings > System | `/etc/os-release`, `/proc`, `/sys`, `zramctl` |
| Identity and links | Settings > System | `VERSION_ID`, `VERSION_CODENAME`, `hyprctl version` or the package, `dpkg --print-architecture`, documentation and issue URLs |

`flr-settings` opens with `SUPER + comma`, is the Settings entry in `flr-ctl`
(`SUPER + Escape`), and floats at 880x720. Waybar modules open the same tools:
audio opens `pavucontrol`, network opens `nmtui`, Bluetooth opens `flr-bt`, SYS
opens `flr-ctl`, and the power badge cycles the profile.

## Configuration files

| File | Owner | Written by |
| --- | --- | --- |
| `~/.config/fluorine/config.lua` | `flr-config` | Settings, `flr-config set` |
| `~/.config/hypr/hyprland.lua` | `fluorine-desktop` skel | the user; the compositor reads it at login |
| `~/.config/hypr/local.lua` | the user | loaded after `hyprland.lua`; see [CUSTOMIZATION.md](CUSTOMIZATION.md) |
| `~/.config/hypr/hypridle.conf` | `fluorine-desktop` skel | `flr-config` rewrites only the lock listener timeout |
| `~/.config/hypr/hyprlock.conf` | `fluorine-desktop` skel | `flr-wall` rewrites the background path |
| `~/.config/kanshi/config` | `fluorine-desktop` skel | the user; see the commented docked profile |
| `~/.config/swaync/config.json` | swaync defaults | the user; the settings panel only toggles DND |

`flr-config` writes with `awk` into a temporary file and copies back over the original
inode, so the file mode and owner survive. It edits only the keys it owns and never
regenerates the file from scratch once it exists.

## What is deliberately not in the panel

- **Keyboard layout.** The layout, variant, and options are chosen during installation
  and stored in `/etc/default/keyboard`; the greeter, console, and compositor all read
  that file. A per-user override here would let the session disagree with the login
  screen, so the panel shows repeat behaviour and leaves the keymap to the system.
  Changing it after installation is `sudo dpkg-reconfigure keyboard-configuration`.
- **Per-monitor resolution and refresh rate.** `wdisplays` already edits the live layout
  with the compositor's own model; duplicating that UI would create a second source of
  truth. The panel shows each monitor's current mode and applies one uniform scale.
- **Audio device routing.** `pavucontrol` covers per-application streams and device
  selection. The panel controls the default sink and source only.
- **Network connection editing.** `nmtui` covers it; there is no separate GUI editor.
- **Notification rules.** Per-application behaviour lives in swaync's own JSON
  configuration. The panel exposes DND and the panel itself, not a second rule editor.
- **User accounts.** Username, password, and avatar are system administration; the panel
  does not pretend to manage them.

## Limitations

- **Uniform scale only.** The Displays scale applies to every connected output, which is
  wrong for a mixed-DPI pair. Use `wdisplays` for per-output scale; the setting is
  session-only unless a `kanshi` profile captures it.
- **Hotplug resets manual layouts.** `kanshi` applies the shipped wildcard profile when
  outputs change, so a `wdisplays` arrangement is not persisted automatically. Write an
  explicit profile in `~/.config/kanshi/config` to keep one.
- **Touchpad controls on a desktop.** There is no reliable cross-driver touchpad
  detection, so the switches are always enabled and simply have no effect without a
  touchpad. Values are stored either way.
- **Input state applies at login.** `flr-config` runs from the Hyprland start hook. A
  change made while the session is running applies immediately; without Hyprland the
  value is saved and applied at the next login.
- **Border width rounds.** Hyprland draws integer borders; the 1.5px choice renders as
  2px, and the panel says so.
- **Power profile depends on firmware.** Machines without an ACPI platform profile
  driver report `balanced` and the daemon rejects the other profiles.
- **Battery is read-only.** There is no charge threshold control; that is firmware and
  vendor specific.
- **DND requires swaync.** If the daemon is not running the switch is disabled rather
  than silently toggling a state nothing reads.
- **Accessibility has real limits.** The bar is not keyboard navigable or exposed to
  Orca, and window focus is a colour cue only. Muted text now measures 6.33:1 on carbon;
  [`ACCESSIBILITY.md`](ACCESSIBILITY.md) records the measurements and the remaining
  barriers.
- **Snapshots ask for a password.** Listing uses `pkexec` when not root, and creation
  opens `flr-snapshot` in a terminal so the prompt is visible.
- **Update status is not cached.** The System section shows the running version, base,
  desktop, and architecture, but not whether packages are current: that answer needs a
  metadata refresh. **Run System Update** runs `flr-update`, which refreshes, lists the
  incoming upgrades, and only then changes packages; with no route it stops before
  touching apt.

## Verification

`fluorine-desktop/tests/run-tests.sh` covers the commands the panel calls: pointer and
repeat validation, applying input state with and without a session, the keyboard layout
import, scale failure reporting, DND messaging, and the read-only helpers. The GUI
itself is not executed by the tests; the sections are verified by loading the module and
exercising its handlers, and a visual pass still requires a Hyprland session on
hardware. `tests/validation/integration-test.sh` and the docs-link suite in this
repository keep this document and the desktop references honest.
