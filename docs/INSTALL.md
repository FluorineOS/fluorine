# Installing FluorineOS

This is the user-facing installation guide. It describes what the shipped
installer does. It does not describe a completed installation of the current
configuration: `docs/INSTALLER.md` records that this configuration has been
validated statically and with fixtures, not by an install run.

Read [Known issues](KNOWN_ISSUES.md) before starting. Two of them decide whether
installation is possible at all: Secure Boot must be off, and the firmware must
be 64-bit UEFI.

## Before you start

| Requirement | Minimum | Notes |
| --- | --- | --- |
| Firmware | 64-bit UEFI | BIOS/CSM boot is not supported: the image ships a `grub-efi` bootloader only |
| Secure Boot | Disabled | The medium and the installed system are unsigned |
| Processor | x86_64 dual-core | `amd64` only; no 32-bit, no ARM |
| Memory | 4 GB | The installer refuses below 2.5 GiB RAM |
| Storage | 20 GB free | The installer refuses below 15 GiB |
| Graphics | DRM/KMS | Intel, AMD, or NVIDIA through `nouveau`; no proprietary driver is shipped |

A machine that cannot disable Secure Boot cannot run FluorineOS. A machine that
boots only in legacy BIOS mode cannot boot the medium.

## Download and verify

Download the image and its sidecar from the
[latest release](https://github.com/FluorineOS/fluorine/releases/latest):

```sh
sha256sum -c FluorineOS-<version>-amd64.iso.sha256
```

The command prints `OK` when the image matches. `scripts/release-verify.sh`
performs the same check together with naming and provenance checks; see
[Release artifacts](RELEASE_ARTIFACTS.md). A checksum proves the file matches the
sidecar it came with, not who published it.

## Write the medium

```sh
sudo dd if=FluorineOS-<version>-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Replace `/dev/sdX` with the whole target device, not a partition. Writing
destroys the target's contents. This is the only write method documented here;
other tools are untested by the project.

## Boot the medium

1. Enter the firmware boot menu and select the USB device as a UEFI entry.
2. The live session starts Hyprland directly; there is no login prompt on the
   medium.
3. If the desktop does not appear, select the Safe Graphics entry in the GRUB
   menu. It sets `WLR_RENDERER_ALLOW_SOFTWARE=1` and renders through
   `llvmpipe`, which is slow but proves the rest of the session.

## Run the installer

`SUPER + Escape` opens the system menu, and `SUPER + D` opens the launcher;
both list **Install FluorineOS** on the live medium only. The installer runs as
root through a single passwordless `sudo` rule that the install removes from the
target.

Pages, in order: welcome, locale, keyboard, partition, users, summary. The
partition page reflects the layout in `partition.conf`; the user page sets
hostname, account name, and password.

### Partitioning

| Option | Result |
| --- | --- |
| Erase disk | Btrfs with four subvolumes: `@` for `/`, `@home`, `@snapshots` at `/.snapshots`, `@log` at `/var/log` |
| Erase disk with encryption | The same layout inside a LUKS1 container, unlocked by GRUB |
| Manual partitioning | Any layout the installer accepts; dual boot is supported through `os-prober` |

Erase disk creates an EFI system partition and mounts it at `/boot/efi`; manual
partitioning needs an existing FAT32 ESP selected for that mount point. Existing
EFI boot entries are kept: GRUB adds its own and writes the fallback
`EFI/BOOT/BOOTX64.EFI`.

Encrypted non-Linux volumes (BitLocker, FileVault) are not detected. They appear
as unrecognised space, not as damaged partitions.

### Encryption limits

| Property | Status |
| --- | --- |
| Container format | LUKS1 only; LUKS2 is not offered |
| Passphrase prompts | One, in GRUB; the initramfs uses a keyfile |
| Minimum passphrase | 8 characters, enforced by the installer |
| TPM unlock | Not configured |
| Hibernation | Unsupported, encrypted or not |
| Recovery | The passphrase and a backup are the only recovery; there is no recovery key |

LUKS2 is unavailable because the GRUB that Debian 13 ships cannot derive an
Argon2id keyslot. An encrypted install that completes and then cannot boot is
the failure this avoids.

### Secure Boot

Not supported, and not claimed anywhere in the installer. The medium is not
shim-booted and the installed bootloader is unsigned, so the two make the same
statement. Firmware with Secure Boot enabled refuses both.

### What the installer does

- Unpacks the squashfs to the target and writes `/etc/fstab`, `/etc/crypttab`,
  hostname, locale, keyboard, and machine identity.
- Removes packages that only the live medium needs, then rebuilds the target
  initramfs so an encrypted root can unlock itself.
- Installs GRUB for UEFI, runs `os-prober` for other operating systems, and
  generates the menu.
- Creates a Snapper configuration on Btrfs; timeline snapshots are off and
  `flr-update` snapshots before each upgrade.
- Copies the installer log to `/var/log/fluorineos-install/` with credential
  values redacted.
- Removes the live passwordless `sudo` rule, the launcher entry, any legacy
  installer shortcut, the live session shims, and the installer itself from the
  target.
- Performs no network access: every package comes from the image.

## First boot

1. The greeter appears on the console. Log in with the account created during
   installation.
2. The first session shows the keybinding sheet once. Press `SUPER + /` at any
   time to see it again, and `SUPER + ,` for settings.
3. Connect to a network when you need one: `SUPER + N` opens notifications, the
   Waybar network module opens `nmtui`, or run `flr-tui nmtui` from a terminal.
   The desktop is fully usable before this step; see [`OFFLINE.md`](OFFLINE.md)
   for what works locally and what requires a mirror.
4. Install a browser: `SUPER + S` opens `flr-store`, whose Web category installs
   `firefox-esr` or `epiphany-browser`. No browser is installed by default, so
   links clicked in other applications do nothing until one is.
5. Update with `flr-update`. It snapshots first when Snapper is configured, and
   it installs nothing it would have to remove something for.

The desktop defaults are in [Default applications](DESKTOP.md); the upgrade and
rollback paths are in [Maintenance](MAINTENANCE.md).

## What has not been validated

| Area | Status |
| --- | --- |
| This installer configuration | Static and fixture checks only; not executed as a full install |
| Encrypted install and boot | Not executed; release gate in `TEST_PLAN.md` |
| Dual boot | Not executed |
| Physical hardware | No machine has been tested for this configuration |
| Secure Boot | Declared unsupported; no signed chain exists to test |
| Hibernation | Declared unsupported; no resume path is configured |

If installation fails, the log is at `/var/log/fluorineos-install/` on the
target when the install reached that step. On the live medium, Calamares writes
it under `/var/log/calamares/` or the user cache directory; the installer's log
preservation step searches both rather than assuming one path.
[Troubleshooting](TROUBLESHOOTING.md) describes what to collect.
