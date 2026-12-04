# Optional application packaging decision

Status: decided 2026-12-04. Applies to the installer optional-application
selection feature (Phase A2) and to the future Fluorine Software app.

## Decision

The installer stays **offline-first**. Optional applications are installed only
from packages that ship on the ISO. Calamares must not perform network fetches,
mirror refreshes, or remote downloads. A package that is not present in the
local apt cache at install time is not installed by the installer.

## Consequences

- Optional applications are packaged into the ISO's local apt repository
  (`config/packages.chroot` / the bundled archive) at build time. The build
  pipeline owns availability; the installer owns selection.
- The optional-application manifest lists each candidate with its Debian Trixie
  package name, install size, and an `available_offline` flag that the build
  sets from the actual package index of the produced image.
- At runtime, Calamares presents only packages whose `available_offline` flag
  is true as selectable. Unavailable packages are shown greyed out with the
  text "Available after installation via Fluorine Software" and are never
  silently skipped.
- Selected available packages are installed into the target system through the
  existing Calamares `packages` module against the local apt cache, exactly
  like required system packages. No parallel package installer is introduced.
- A package that becomes unavailable between builds (renamed, dropped from
  Trixie, size regression) fails the build's manifest check rather than
  appearing as a dead checkbox.
- Fluorine Software (the installed-system app manager) is the only place that
  may reach the network for applications, and only after first boot, with
  explicit user consent per operation.

## Verification required before Phase A2 ships

1. Confirm every curated application exists in Debian 13 Trixie for amd64.
2. Record exact package names, transitive dependency sizes, and licenses.
3. Remove duplicates with packages already in `base.list.chroot`,
   `fluorine.list.chroot`, `hardware.list.chroot`, and `installer.list.chroot`.
4. Confirm the ISO size budget still holds after bundling the selected set
   (target: under the current 1.64 GiB image size + a documented increment).

## Non-goals

- No remote installation scripts.
- No third-party repositories added by the installer.
- No network access during Calamares execution.