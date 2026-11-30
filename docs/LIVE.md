# Live environment

The ISO boots a complete FluorineOS desktop, not a generic installer shell. This
document separates the live medium from the installed system: what starts, what is
live-only, what is removed at install time, and what still needs runtime testing.

The configuration below is inspected statically. No ISO, VM, or hardware boot was
performed for this document.

## Boot and login

- The GRUB menu is branded `FluorineOS` with the AMOLED tokens: foreground text
  `#e2e8f0`, muted labels `#6e7681`, and lime `#b4f03a` for the selected entry.
  The default entry starts the live session; a second entry forces software
  rendering for virtual machines without VirGL.
- There is no installer entry in the boot menu. The graphical installer runs
  inside the live session, so the menu does not offer a second, different
  install path.
- The live user is Debian's standard live account, `user`. Debian `live-config`
  installs a `getty@tty1` autologin for that account; the greetd drop-in carries
  `ConditionPathExists=!/run/live`, so greetd does not compete for tty1. The
  login shell on tty1 runs `start-hyprland` from
  `/etc/profile.d/zzz-flr-live-session.sh`.
- No password is requested. The installed system is the opposite: greetd on vt7
  authenticates every session and the live drop-in is removed.

## What the session shows

- Hyprland applies the shipped `hyprland.lua`, restores the default 4K wallpaper
  from the local artwork package, and starts Waybar, SwayNC, `hypridle`, kanshi,
  the clipboard watcher, and the first-login hint.
- The first live login shows one notification naming the installer path and the
  keybinding cheatsheet; the keybind sheet itself is not opened, because the live
  session has one job.
- Waybar prints `OFFLINE` with an explanatory tooltip when no connection exists.
  Audio, Bluetooth, and monitor rows degrade to disabled controls or explanatory
  text instead of empty values.
- No web browser is installed. `flr-store` installs one when a network is
  available; the live session is fully usable without it.

## Starting the installer

There are two sanctioned paths, both using the live-only sudo rule that permits
exactly `/usr/bin/calamares`:

| Path | Action |
| --- | --- |
| Launcher | `SUPER + D`, then **Install FluorineOS** |
| System menu | `SUPER + Escape`, then **Install FluorineOS** |

The launcher entry is
`/usr/local/share/applications/calamares.desktop`. It overrides Calamares'
packaged `calamares.desktop`, whose `pkexec` launch has no matching polkit rule
in this image and would fail. The entry runs `sudo /usr/bin/calamares` with the
three Wayland variables preserved by `env_keep`.

The live medium no longer ships a desktop shortcut. Hyprland draws no desktop
icons, so a file in `~/Desktop` was not discoverable; the launcher entry and the
system menu are visible. `installer-cleanup` still removes any legacy shortcut
found on media built before this change.

## Installed-system differences

| Area | Live medium | Installed system |
| --- | --- | --- |
| Login | tty1 autologin as `user`; greetd skipped | greetd on vt7, password required |
| Installer | Calamares available from launcher and menu | Calamares, its config tree, and the sudo rule removed |
| Live shims | profile hook and greetd drop-in active | both removed by `installer-cleanup` |
| Launcher entry | **Install FluorineOS** present | removed by `installer-cleanup` |
| Persistence | none; all changes are lost on reboot | normal disk state, snapshots, and updates |
| Updates | `flr-update` runs against the live overlay and is lost | updates persist; pre-update snapshot when Btrfs is available |
| Packages | live-boot, live-config, Calamares present | removed by the Calamares `packages` step |
| Network | NetworkManager starts empty; `OFFLINE` until configured | connection profiles created after install |
| Wallpaper and theme | local artwork package, same tokens | same |

## Persistence assumptions

There is no persistence option in the boot command line and no persistence
partition support in the configuration. The live session runs from the squashfs
with an overlay in RAM: installing packages, changing settings, or saving files
under `/home` does not survive a reboot. The live user's home is recreated on
each boot, which is also why the first-login hint returns each time.

## Cleanup at install time

Two mechanisms keep live-only material out of the target:

- The Calamares `packages` step removes `live-boot`, `live-config`,
  `live-config-systemd`, `calamares`, and `calamares-settings-debian`.
- `installer-cleanup` removes the live sudo rule, the launcher entry, the live
  profile hook and greetd drop-in, the Calamares configuration tree and Debian
  installer residue, and any legacy desktop shortcut in `/etc/skel` or user home
  directories.

The cleanup is idempotent and requires `--installed-target`, so it cannot run
against the live session and strand a running installer.

## What needs live testing

None of the following has been executed in this environment:

- BIOS and UEFI boot through the branded menu, including the safe-graphics entry.
- live-config autologin on tty1, greetd staying inactive, and `start-hyprland`
  replacing the login shell.
- The launcher and system-menu installer paths, with no password prompt.
- First-login notification, wallpaper restore, and `OFFLINE` bar state.
- Audio, Bluetooth, and display behaviour on physical hardware.
- Post-install absence of the launcher entry, live shims, sudo rule, and
  Calamares configuration.
- Installer completion with the network physically disconnected.

The static invariants are covered by `tests/validation/live-test.sh`; the items
above belong to LIVE-01 through LIVE-04 and CAL-04 in `TEST_PLAN.md`.
`docs/LIVE_BOOT_VALIDATION.md` turns them into an executable boot matrix with
per-test procedures, expected results, severity, and evidence, and
`scripts/validation/live-boot-evidence.sh` collects the read-only evidence on a
booted medium. `tests/validation/live-boot-config-test.sh` keeps that matrix
and this configuration consistent.
