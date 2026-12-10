# Default Applications

This document records what FluorineOS installs for each everyday role, how it is
wired into the session, and where a gap is known rather than hidden. It is the
reference for `docs/PERFORMANCE.md` (what runs) and `docs/HARDWARE.md` (what the
devices need).

The rule for this set is one application per role. Where two tools cover the same
role, the one that is not the default must justify its size: `pulsemixer` is a
terminal mixer beside `pavucontrol`, and `btop` is a terminal monitor beside the
system summary in `flr-settings`, so neither duplicates a GUI the other replaces.

## Roles and handlers

| Role | Application | Package | Wayland | Notes |
| --- | --- | --- | --- | --- |
| File manager | Thunar | `thunar` | native (GTK3) | Volumes through `gvfs` and `thunar-volman`, archives through `thunar-archive-plugin`, thumbnails through `tumbler` |
| Terminal | kitty | `kitty` | native | Registers itself as `x-terminal-emulator` (priority 20), so Thunar's terminal action and `exo-open` reach it |
| Text editor | Mousepad | `mousepad` | native (GTK3) | Also handles empty files |
| Archive manager | File Roller | `file-roller` | native (GTK4) | 7z support comes from `7zip`, which File Roller depends on; gzip, xz, zstd, lz4, and rar read through `libarchive` |
| Image viewer | Swayimg | `swayimg` | native (wlroots) | Marked `NoDisplay`, so it opens images without adding a launcher entry for a single-purpose viewer |
| PDF viewer | Zathura | `zathura` + `zathura-pdf-poppler` | native (GTK3) | Recoloured through `/etc/skel/.config/zathura/zathurarc` |
| Media player | mpv | `mpv` | native | Audio and video, hardware decode through the VA-API stack in `hardware.list.chroot` |
| Screenshot | `flr-shot` | `grim`, `slurp`, `wl-clipboard` | native | Region and full-screen capture, file plus clipboard, bound to Print and SUPER+SHIFT+S |
| Screen recorder | `flr-record` | `wf-recorder`, `slurp` | native (Wayland) | Region by default, full display with `--full`, bound to SUPER+SHIFT+R; Ctrl+C in Kitty stops it |
| Calculator | Galculator | `galculator` | native (GTK3) | |
| System monitor | `btop` | `btop` | terminal | The graphical summary lives in `flr-settings` |
| Settings | `flr-settings` | `fluorine-desktop` | native (GTK4) | Twenty-two sections grouped by area; every control delegates to the matching `flr-*` command, and `--page NAME` opens one directly |
| Bluetooth | Blueman | `blueman` | native (GTK3) | Waybar's Bluetooth module opens `flr-bt` |
| Network | `nmtui` via `flr-tui` | `network-manager` | terminal | Waybar's network module opens it; no separate GUI editor is installed |
| Audio | Pavucontrol | `pavucontrol` | native (GTK3) | Waybar's volume module opens it; `flr-osd` reports changes from the media keys |
| Clipboard | `clipman`, `cliphist`, and `wl-clipboard` | all | native | clipman persists plain-text selections across source-app exits; cliphist keeps text and image history for SUPER+C |
| Launcher | `flr-search`, Fuzzel | `fuzzel` | native (layer shell) | SUPER+D opens `flr-search`; Fuzzel still renders the menus (profile picker, system menu) with `icon-theme=Fluorine`, so entries resolve their icons through the shipped theme |
| Notifications | SwayNC | `sway-notification-center` | native (layer shell) | SUPER+N opens the panel |
| Workspace overview | `flr-overview` | `fluorine-desktop` | native (GTK4 layer shell) | SUPER+grave shows workspaces per monitor, moves windows with arrow keys, and ALT+TAB opens the most-recently-used switcher |
| File preview | `flr-quicklook` | `fluorine-desktop` | native (GTK4) | Thunar's Quick Look action, `flr-search` with Ctrl+Enter, or `flr-quicklook PATH`; read-only and never executes the file |
| File dialogs, screen share | XDG portals | `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk` | native | Declared as dependencies, not inherited from a Recommends |

## Web browser

No browser is installed, and that is a decision rather than an omission: the
image ships `flr-store`, whose Web category installs `firefox-esr` or
`epiphany-browser` from Debian in one step. Shipping a browser for every user
would add the largest single package on the medium for a choice most users want
to make themselves.

When Firefox is installed, the session selects its native Wayland backend.

The consequence is honest: nothing registers `x-scheme-handler/http` or
`x-scheme-handler/https`, so a link clicked in a PDF or another application does
nothing until a browser is installed. The default handler list deliberately does
not map those types to the store, because opening a storefront when a link is
clicked would be worse than doing nothing.

## Password management

There is no Secret Service provider in the image, so applications that expect one
keep their own credential store (Firefox and Chromium both do) and Flatpak
applications that ask the Secret portal receive no answer.

`gnome-keyring` provides that service on Debian and is D-Bus activated
(`org.freedesktop.secrets`), so it costs nothing until something asks. It is not
added here because it pulls `dbus-user-session` into the session, and that
changes how the session bus is started: without
`dbus-update-activation-environment` at session start, a portal started on the
user manager's bus does not see `WAYLAND_DISPLAY`. That is a session
architecture decision with a runtime failure mode (portals silently unavailable),
so it belongs in a change that can be verified on hardware, not in a static
package pass.

## MIME defaults

`/etc/xdg/mimeapps.list` and `/etc/skel/.config/mimeapps.list` are identical
copies; the first covers every account, the second is the copy a new account
starts with. Both list only types that the named application declares in its own
desktop entry, so no association can point at a handler that cannot open the file.

Types that inherit from a mapped type are left out. `text/markdown` is the worked
example: it inherits `text/plain`, so Mousepad opens a markdown file without an
entry of its own.

The types were taken from the installed desktop entries rather than guessed:
`grep '^MimeType='` in the extracted packages for Thunar, Zathura, Swayimg, File
Roller, Mousepad, mpv, kitty, and Galculator. Each one was then confirmed to be a
type in trixie's `shared-mime-info` rather than an alias some application lists:
`audio/opus`, `image/jpg`, and `video/mkv` are aliases and are not mapped for
that reason.

## First login

`flr-onboard` runs once per account at session start and opens the welcome
window, `flr-welcome`. The window itself decides what to show: it reads
`/run/live`, the same marker the greetd drop-in and the live session profile
use, and adds the live-only panel and install action when it is present.
Dismissing the window writes `~/.local/state/fluorine/welcomed`, so a launch
that fails is retried next login instead of the introduction silently never
appearing.

- **Live medium.** The window adds a *Running from the live medium* panel and an
  **Install FluorineOS** button that starts Calamares; the same installer is a
  pinned desktop tile and an entry in the system menu (`SUPER + Escape`) and the
  launcher (`SUPER + D`). The live user's home is recreated on the next boot, so
  the window returns on every live boot and never appears on an installed
  system.
- **Installed system.** The same window summarises the desktop, lists the
  shortcuts worth knowing, and points at Settings and the system menu. Once it
  is closed the marker keeps it from appearing again.

The installer is in the launcher, the system menu and the live welcome window.
Fuzzel lists `/usr/local/share/applications/calamares.desktop`, installed on the
live medium as **Install FluorineOS**; it runs `sudo /usr/bin/calamares` under
the live sudoers grant. `flr-ctl` gates the same action on `/run/live`, which is
why the system menu shows it only there. The local entry overrides Calamares'
packaged `calamares.desktop`, whose polkit launch has no matching rule in this
image and would fail. `installer-cleanup` removes the launcher entry, the live
desktop shortcut, the live session shims and the installer itself from the
installed system.

Nothing on this path needs the network, an account, or a telemetry call. Help
after the first login is in the system menu as well: **Keybinding Cheatsheet**
(`SUPER + /`), **Settings** (`SUPER + ,`), and **System Diagnostics**
(`flr-doctor`), which reports package state, disk space and snapshot availability
without privileges. The cheat sheet prints what each bind does ("close this
window", "run kitty") rather than Hyprland's dispatcher name, and still lists a
bind it does not recognise.

## Visual system

Every shipped surface follows [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md): the AMOLED
canvas, carbon chrome, one lime accent reserved for state, 1.5px hairlines,
square corners, and an 11pt Space Grotesk UI scale. The bar, launcher,
notification centre, Settings, Store, and Sync share one geometry; GTK and Qt
applications share the icon theme, font family, and square surfaces through
`fluorine-artwork`. Application icons are 16px in navigation, 24px in the
launcher, and 32px in Store rows and notifications.

## Verification

| Check | Command | Expected |
| --- | --- | --- |
| A default is registered | `gio mime image/tiff` | `swayimg.desktop` |
| An archive default | `gio mime application/gzip` | `org.gnome.FileRoller.desktop` |
| Inheritance still works | `gio mime text/markdown` | `org.xfce.mousepad.desktop` |
| Desktop entries are valid | `desktop-file-validate /usr/share/applications/*.desktop` | no output |
| Icons resolve | open Fuzzel and search for "Settings" | the Fluorine gear icon, not a generic square |
| Portals are present | `busctl --user list \| grep -i portal` | `xdg-desktop-portal` and `xdg-desktop-portal-hyprland` |
| Flatpak file dialog | install a Flatpak application, open a file | the GTK file chooser appears |
| No secret service | `busctl --user introspect org.freedesktop.secrets /` | fails, as documented above |
| Terminal action | Thunar: right-click a folder, Open Terminal Here | kitty opens in that directory |
| Double-click matrix | open one file of each mapped type in Thunar | the documented handler opens |

## Deliberate omissions

- **No second file manager, terminal, editor, or PDF reader.** The role is
  filled; a second application would double the maintenance and the menu.
- **No office suite, no image editor, no video editor.** These are large,
  opinionated choices that `flr-store` leaves to the user.
- **No GUI network editor.** `nmtui` covers connections, and NetworkManager's
  `nm-connection-editor` would add a GTK dependency for a task the terminal does
  correctly.
- **No password manager application.** A Secret Service provider is the
  integration point, and the application on top is a user choice.
