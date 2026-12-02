# Offline behaviour

FluorineOS is a local desktop first. This document states what works without a
network, what needs one, and how the shipped tools behave when the connection is
absent. It describes the current configuration; it is not a promise that an
online service will be available later.

## Works without a network

| Area | Why it is local |
| --- | --- |
| Boot, greeter, login | `greetd` and `tuigreet` run from local packages; no clock or account service is contacted |
| Hyprland session | `hyprland.lua`, `local.lua`, `hypridle`, and `hyprlock` are local files |
| Bar, launcher, notifications | Waybar, Fuzzel, and SwayNC run local binaries with local configuration |
| Wallpapers and lock screen | `fluorine-artwork` installs the 4K SVG wallpapers; `flr-wall` reads them from `/usr/share/backgrounds/fluorine` |
| Shader and appearance | `flr-shader` ships the GLSL files; no theme or font is fetched at runtime |
| Fonts and icons | Space Grotesk, Inter, JetBrains Mono, and the icon themes come from packaged files |
| Settings panel | Reads and writes `~/.config` through `flr-*` commands |
| Terminals and local tools | Kitty, Thunar, btop, `flr-doctor`, `flr-keys`, `flr-snapshot`, and snapshots are local |
| Documentation | `man` pages, `--help` text, and the files installed under `/usr/share/doc` |
| Local media and files | No desktop feature requires an online account |

No shipped desktop configuration contains a remote URL, and no startup step
waits for connectivity. `flr-doctor --offline` skips the one reachability probe
it would otherwise make.

## Requires a network

| Feature | Behaviour |
| --- | --- |
| `flr-update` | Needs a reachable APT mirror; it stops before touching apt when no default route exists |
| `flr-store` installs | apt, Flatpak, and `flr-box` all download; the store refuses to start an install without a default route |
| `apt` in a terminal | Works against the local package lists; fetching new packages needs a mirror |
| Browsers and streaming clients | Network applications by definition |
| Time synchronisation | `systemd-timesyncd` corrects the clock when a network is present; the desktop does not wait for it |
| Website and issue tracker | External services |

A default route is not proof that the internet is reachable. If a route exists
but DNS or the mirror is down, `flr-update` and `apt` report their own errors;
the preflight only removes the common disconnected case.

## Desktop startup

The session starts Waybar, SwayNC, `hypridle`, `kanshi`, the clipboard watcher,
and the wallpaper and shader restore without contacting anything. The Waybar
network module prints `OFFLINE` and a tooltip saying there is no active
connection, so a disconnected system is visible rather than looking broken.
`nmcli` is absent from the session start path; NetworkManager is only read when
the bar module or a settings row asks for its state.

Disconnecting after login does not stop the desktop, close applications, or
delay window management. Reconnecting is handled by NetworkManager; no session
restart is required.

## Package tools when disconnected

`flr-update` checks for a default route before running `apt-get update`. With no
route it prints:

```text
flr-update: no default network route is available.
Package metadata was not refreshed and no packages were changed.
Connect through nmtui (Waybar network module) and run flr-update again.
```

and exits non-zero. It never creates a snapshot, refreshes metadata, or starts an
upgrade in that state. `--check` is guarded the same way, so it cannot report a
stale list as current.

`flr-store` checks the same route before starting an apt, Flatpak, or `flr-box`
install. With no route it shows `No network route: <application> needs
connectivity to download` and leaves the install button unchanged. If `ip` is
not installed the check is skipped rather than blocking an install it cannot
judge.

Package lists on an installed system come from the ISO and remain usable for
`apt-cache`, `apt-cache policy`, and installing a `.deb` from disk. They are not
silently presented as current.

## Installer

The graphical installer is offline by design:

- `calamares/modules/packages.conf` sets `update_db: false` and configures no
  repository or mirror.
- The `networkcfg` module is deliberately absent, so live Wi-Fi credentials are
  never copied to the target.
- Every package the target needs comes from the squashfs on the ISO. The
  installer performs no network access.
- The installed system starts with an empty NetworkManager state; it does not
  inherit the live session's connections.

What this means in practice:

- A full installation can complete with no network. Connectivity is not checked
  before the installer starts, and no step asks for a mirror.
- The installer cannot install extra packages, add a browser, or apply updates.
  Those require a network after first boot.
- Package availability is fixed at ISO build time. An offline install receives
  exactly the versions on the medium; `flr-update` is the only supported way to
  move forward, and it needs a mirror.
- If the network is present during installation it is not used. There is no
  online-install path to document or promise.

This matches the statement in [`INSTALL.md`](INSTALL.md) that the installer
performs no network access.

## Failure behaviour

- No route: package tools stop with an explicit message and change nothing.
- Route but no DNS or mirror: apt prints its resolver or fetch error; no package
  is upgraded until `apt-get update` succeeds, and `flr-update` exits on that
  failure before the snapshot and upgrade steps.
- Missing package cache: apt reports which package could not be fetched; the
  desktop itself is unaffected.
- Notification, bar, and settings rows that read network state show
  `OFFLINE`, `unavailable`, or a disabled control instead of an empty value.

## Not verified in this environment

- A physical disconnect during a full install or a long upgrade.
- Calamares completing an offline install on hardware or a VM.
- apt resolver timing when a route exists but DNS is blackholed.
- NetworkManager reconnection behaviour across suspend and dock changes.

The configuration invariants above are checked by
`tests/validation/offline-test.sh`; the runtime behaviours need a live system.
