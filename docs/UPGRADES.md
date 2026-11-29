# Upgrades and configuration lifecycle

FluorineOS upgrades are ordinary Debian package upgrades. There is no separate
migration service, no schema database, and no automatic rewrite of user files.
This document records what upgrades replace, what they never touch, how a user
checks a configuration after a release, and what a release must provide when a
default, key, or unit changes.

The project is small enough that an elaborate migration framework would add more
risk than it removes. The foundation here is a read-only validator, an explicit
default-comparison workflow, and a release contract that keeps changes additive.

## What an upgrade owns

| Path | Owner | Upgrade behaviour |
| --- | --- | --- |
| `/usr/bin/flr-*`, shaders, desktop entries, icons | Package | Replaced by `dpkg`; no user edit expected |
| `/etc/xdg/mimeapps.list` | Package conffile | `dpkg` keeps a modified copy and asks before replacing |
| `/etc/skel/.config/**` | Package defaults | Refreshed for new accounts; existing homes untouched |
| `~/.config/**`, `~/Desktop`, user scripts | User | Never replaced by a package |
| `/etc/systemd/system` drop-ins | User or admin | Survive unless a package ships the same path |
| `/etc/calamares`, installer configuration | Build image | Not used on an installed system; removed by the installer |
| Package-installed systemd units | Debian packages | Replaced with the package; local drop-ins still apply |

The compositor loads `~/.config/hypr/hyprland.lua` and then
`~/.config/hypr/local.lua`. `local.lua` is user-owned and is excluded from every
default comparison.

## What can break without being overwritten

These are the real upgrade risks, not file replacement:

1. **A key stops being applied.** `flr-config` ignores an unknown key and an
   invalid known value, then falls back to the shipped default. The file is
   intact, but the setting silently no longer does anything. `flr-config check`
   exists for this case.
2. **A default changes under a copied file.** A user who edited a shipped
   `hyprland.lua` keeps the old file; a new default in `/etc/skel` does not reach
   it. `flr-config defaults diff` shows the difference without merging.
3. **A keybinding or command is renamed.** A personal override in `local.lua` can
   point at a command that no longer exists. Nothing rewrites it, and the failure
   appears only when the binding is pressed.
4. **A package is removed.** Its desktop entry and binaries disappear; personal
   bindings or scripts that named it still fail at use. There is no catalogue
   rewrite, because guessing a replacement would be worse than the error.
5. **A systemd unit changes.** A local drop-in may keep an obsolete directive.
   `systemd-analyze verify` and `flr-doctor` are the checks; the unit itself is
   not edited.
6. **A generated file looks like drift.** `flr-config`, `flr-wall`, and
   `flr-shader` write into `hypridle.conf`, `hyprlock.conf`, and `config.lua`, so
   those files normally differ from `/etc/skel` even with no user edit.

## Checking a configuration

```sh
flr-config check                 # read-only; reports invalid and unknown entries
flr-config status                # effective values, after defaults
flr-config defaults              # same / differs / missing against /etc/skel
flr-config defaults diff [file]  # unified diff, packaged line is '-'
flr-config defaults new          # writes <file>.new, never the original
```

`flr-config check` treats an invalid known value as an error because the setting
is being ignored, and an unknown key as a warning because the file is user-owned
and may contain a note or a key from another tool. A missing key is a note: the
shipped default applies. It never writes to the file, and repeated runs produce
the same output.

A new release key is additive: an older `config.lua` without it remains valid,
`status` shows the default, and `check` says the key has no entry. Users keep the
old file until they choose to merge the new default.

## Compatibility boundaries

- Keys are added with a working default. A key is not reused for a different
  meaning.
- A renamed or removed key must keep its old name readable for one release, with
  a warning from `flr-config check`, or the release notes must name the exact
  replacement and the merge step. Silent removal is not allowed.
- Shipped files in `/etc/skel` may change; existing homes are never edited.
- User files are never deleted, truncated, or migrated automatically. Only
  `flr-config defaults new` writes a sibling `.new`, and only on request.
- Package configuration under `/etc` follows Debian conffile behaviour, including
  the prompt when both sides changed.
- The version number does not gate configuration. There is no per-version
  migration step to run, because no released schema change has required one.
- Snapshot rollback is a Snapper operation, not part of this process. An upgrade
  does not create, delete, or restore partitions.

## When a release changes configuration

The release that changes a default, key, unit, or command must:

1. Add the new key with a default that matches the shipped behaviour, so an old
   file does not change meaning.
2. If a key is renamed, keep the old name parsed for one release and make
   `flr-config check` report it as deprecated with the replacement.
3. Update `/etc/skel` only. Do not write into an existing home.
4. If a unit or command is removed, name the replacement and the user action in
   the release notes, and make `flr-doctor` or `flr-config check` report the old
   state where it can be detected.
5. Add a fixture to `fluorine-desktop/tests/run-tests.sh` for the old and new
   file, including a file with unknown and invalid entries.
6. Run `bash tests/run-all.sh`; the release consistency and identity checks must
   still pass.

The current key set is `gaps_in`, `gaps_out`, `border_size`, `idle_lock`,
`tap_to_click`, `natural_scroll`, `disable_while_typing`, `pointer_speed`,
`repeat_rate`, `repeat_delay`, and `reduce_motion`. No key has been renamed. The
only changed default so far is `idle_lock` (300 to 600), which older files keep by
value and newer files inherit only when they are created or merged.

## Not covered

- Upgrades of the running ISO or an installation were not executed for this
  document. The behaviour above is configuration and packaging analysis.
- Automatic rollback, partition changes, disk cleanup, and data migration are out
  of scope and are not implemented.
- Debian package conffile prompts were not exercised on a live system.
- A key that is deprecated today would need the one-release read-compatibility
  path described above; none exists yet because none is required.
