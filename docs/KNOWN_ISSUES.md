# Known issues

This page lists every limitation the project knows about, in one place. Two
kinds appear, and they are not the same:

- **Design limit**: a decision made on purpose. The behaviour is what the
  configuration says, and changing it is a project change.
- **Unvalidated**: the configuration is written and reviewed statically, but the
  behaviour has not been executed. It may work; the project does not claim it
  does.

If a problem is missing here, report it with the template in
`.github/ISSUE_TEMPLATE/`.

## Boot and firmware

| Issue | Kind | Effect | Where |
| --- | --- | --- | --- |
| Secure Boot unsupported | Design limit | Firmware with Secure Boot enabled refuses the medium and the installed disk; both are unsigned | [INSTALLER](INSTALLER.md), [SECURITY](SECURITY.md) |
| UEFI only | Design limit | The image ships a `grub-efi` bootloader and no BIOS/CSM path; a legacy-only machine cannot boot it. The published 0.2.0 image reports a single UEFI El Torito entry | `auto/config`, [INSTALL](INSTALL.md) |
| Hibernation unsupported | Design limit | Suspend-to-disk has no resume path; suspend-to-RAM and zram work | [INSTALLER](INSTALLER.md) |
| Snapshots not in the GRUB menu | Design limit | `grub-btrfs` is not packaged for trixie; rollback runs from the running system or the live medium | [MAINTENANCE](MAINTENANCE.md) |
| LUKS2 not offered | Design limit | Encrypted installs use LUKS1 because GRUB 2.12 cannot derive an Argon2id keyslot | [INSTALLER](INSTALLER.md) |
| Installer not exercised end to end | Unvalidated | The current module sequence and partitioning are checked statically and with fixtures; no full install of this configuration has been run | [INSTALLER](INSTALLER.md) |
| Encrypted boot | Unvalidated | Declared release gate, not executed | `TEST_PLAN.md` LUKS-01, LUKS-02 |
| Dual boot | Unvalidated | `os-prober` is configured; no multi-OS install has been executed | [INSTALLER](INSTALLER.md) |

## Desktop

| Issue | Kind | Effect | Where |
| --- | --- | --- | --- |
| No web browser | Design limit | Links clicked in other applications do nothing until one is installed from `flr-store` | [DESKTOP](DESKTOP.md) |
| No Secret Service provider | Design limit | Flatpak applications that request the Secret portal get no answer; browsers keep their own store | [DESKTOP](DESKTOP.md) |
| No office, image, or video editor | Design limit | The role is left to the user through `flr-store` | [DESKTOP](DESKTOP.md) |
| Presentation mode disables lock-on-sleep | Design limit | A resumed session is unlocked while the mode is active | [SECURITY](SECURITY.md) |
| Greeter remembers the last user | Design limit | The previous account name is visible at the login screen | [SECURITY](SECURITY.md) |
| Fcitx5 does not start by default | Design limit | CJK fonts and input engines are installed; create `~/.config/fluorine/enable-fcitx5` to start the input method at login | [HARDWARE](HARDWARE.md) |
| Hardware paths are unvalidated | Unvalidated | Vulkan and CJK input have static coverage only; screen recording has stub tests but no Wayland-session run, and battery detection has no target-hardware run | [HARDWARE](HARDWARE.md), [compatibility matrix](HARDWARE_COMPATIBILITY.md) |

## Hardware

| Issue | Kind | Effect | Where |
| --- | --- | --- | --- |
| Proprietary NVIDIA driver not installed | Design limit | `nouveau` covers display and 2D; CUDA and vendor power management need a manual install | [HARDWARE](HARDWARE.md) |
| IPU6 webcams unsupported | Design limit | The `intel-ipu6` stack is not in the image | [HARDWARE](HARDWARE.md) |
| No AppArmor profiles | Design limit | Mandatory access control is not enabled | [SECURITY](SECURITY.md) |
| No firmware update tool | Design limit | `fwupd` is not installed; firmware updates are the vendor's procedure | [HARDWARE](HARDWARE.md) |
| Hardware compatibility unverified | Unvalidated | The image ships the Debian hardware stack; no machine has been tested for this configuration, and only QEMU results exist | [HARDWARE](HARDWARE.md), [compatibility matrix](HARDWARE_COMPATIBILITY.md) |

## Updates and recovery

| Issue | Kind | Effect | Where |
| --- | --- | --- | --- |
| Automatic security updates lack a pre-update snapshot | Design limit | Only Debian `trixie-security` updates install unattended; this path does not use `flr-update`'s Btrfs snapshot | [SECURITY](SECURITY.md), [MAINTENANCE](MAINTENANCE.md) |
| No `autoremove` | Design limit | Nothing is removed on the user's behalf; disk reclamation is manual | [MAINTENANCE](MAINTENANCE.md) |
| Upgrades stop at held packages | Design limit | `flr-update` uses `upgrade`, not `full-upgrade`; a package needing a removal stays held | [MAINTENANCE](MAINTENANCE.md) |
| Codename upgrades unsupported | Design limit | Moving from trixie to a later Debian release is not tested and the backports pin would need rewriting | [MAINTENANCE](MAINTENANCE.md) |
| Snapshot is not a backup | Design limit | Snapshots live on the same disk; a lost disk or passphrase loses them | [MAINTENANCE](MAINTENANCE.md) |

## Release and packaging

| Issue | Kind | Effect | Where |
| --- | --- | --- | --- |
| Releases are checksummed, not signed | Design limit | A sidecar proves integrity against itself, not publisher identity | [RELEASE_ARTIFACTS](RELEASE_ARTIFACTS.md) |
| The published 0.3.0 image ships older components than this tree | Process | The image is assembled from the staged `.deb` files in `config/packages.chroot/`, and that build ran before the current staging: the ISO carries `fluorine-desktop 0.17.0`, `fluorine-artwork 0.8.2` and `fluorine-keyring 0.0.2`, while the staged packages are 0.18.14, 0.9.3 and 0.0.4. Theme switching (`flr-theme`, `flr-themes`, the theme packs) and the newer desktop applications are therefore absent from the published medium, and the theme workflow cannot be executed on it | [MAINTENANCE](MAINTENANCE.md) |
| The APT archive is one desktop version behind the tree | Process | The archive publishes `fluorine-desktop 0.18.13`; `config/packages.chroot` stages 0.18.14, so `cross-repository-test.sh` reports the staged payload as not the archive payload and an installed system cannot upgrade to what the next image ships. Republishing the archive needs the signing key that is not in this repository | [CI](CI.md), [RELEASE_ARTIFACTS](RELEASE_ARTIFACTS.md) |
| A rebuild is required before the next image | Process | Re-staging alone is not enough: the image, its checksum, and the signed APT index all have to be rebuilt together, and re-signing the archive needs the key that is not in this repository. `build-iso.yml` now refuses an image whose components differ from the staged packages, so the next build fails until the packages are rebuilt | [CI](CI.md), [RELEASE_ARTIFACTS](RELEASE_ARTIFACTS.md) |
| Version label can lead the published image | Process | `VERSION` tracks the tree, the release tag tracks the published image; `release-consistency-test.sh` reports the difference | [VERSIONING](VERSIONING.md) |
