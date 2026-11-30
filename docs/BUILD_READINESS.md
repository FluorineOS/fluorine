# Build readiness

This document answers one question: can this tree produce a FluorineOS ISO, and
what stands between the tree and a verified release? It is a static audit of the
build inputs. No ISO was built for it, no host was modified, and no boot gate or
installer run was executed.

`docs/BUILD.md` describes how the build is meant to work. This document records
what was verified to be true of the shipped files, what was repaired, and what
remains unproven.

## Verdict

**Statically ready to attempt a build; not proven to build.** Every declared
input exists, the version and identity derivation are consistent, the package
sets are complete for the documented architecture, and the release pipeline
calls the checks it claims to call. No P0 blocker was found by inspection.

No build was executed, so the runtime gates remain open: dependency resolution
from trixie and trixie-backports, the live-build hook phase, ISO assembly, the
UEFI firmware handoff, the headless live boot, and the Calamares install.

## Method and limits

Read-only inspection of:

- `auto/config`, `auto/build`, `auto/clean`
- `scripts/build-preflight.sh`, `scripts/build-info.sh`,
  `scripts/qemu-boot-gate.sh`, `scripts/release-verify.sh`
- `.github/workflows/build-iso.yml`, `.github/workflows/validation.yml`
- `config/archives/`, `config/package-lists/`, `config/hooks/normal/`,
  `config/bootloaders/`, `config/includes.chroot/`
- `tests/` and the static suite runner

The audit host is Windows Git Bash, which cannot run `lb`, `xorriso`,
`mksquashfs`, `dpkg-deb`, or QEMU. Anything that depends on those tools is
reported as runtime-unverified, not as passing.

## Required host environment

| Requirement | Value | Why |
| --- | --- | --- |
| Operating system | Debian 13 (trixie), amd64 | `lb config` pins trixie and amd64; the container in CI is `debian:trixie` |
| Privilege | root, normally through `sudo` | `auto/config` and `auto/build` run live-build as root; debootstrap and chroot need it |
| Filesystem | native Linux (`ext4`, `xfs`, `btrfs`, ...) | Windows and MSYS mounts lose mode bits and hard links, and squashfs metadata depends on them |
| Free space | at least 8 GiB, 12 GiB comfortable | Unpacked trixie root, chroot, and ISO assembly |
| Network | `deb.debian.org` (trixie, trixie-backports) and the project APT archive | Bootstrap, Hyprland from backports, the three FluorineOS packages if resolved from the archive |
| Virtualization | `/dev/kvm` for realistic boot-gate speed; TCG works but is slow | The QEMU gates fall back to TCG and warn |
| Firmware files | OVMF code and variables (`ovmf`) | The firmware boot gate loads OVMF |
| Clock | correct UTC time | Only used for the log name and `build_time_utc`; `SOURCE_DATE_EPOCH` defaults to the commit time |

A build tree on `/mnt/c/...` (WSL) or `/c/...` (MSYS) is refused by the preflight.
The repository may be edited there, but not built there.

## Exact dependencies

Package names are Debian trixie packages. Versions are not pinned in the tree:
live-build resolves them at bootstrap time and `scripts/build-info.sh` records
what actually landed, not what was requested.

| Package | Provides | Needed for |
| --- | --- | --- |
| `live-build` | `lb` | `lb config`, `lb build`, `lb clean` |
| `debootstrap` | `debootstrap` | First- and second-stage chroot bootstrap |
| `xorriso` | `xorriso` | ISO assembly and hybrid boot metadata |
| `squashfs-tools` | `mksquashfs` | Live root filesystem image |
| `grub-efi-amd64-bin` | `grub-mkstandalone`, EFI modules | EFI boot image |
| `grub-pc-bin` | GRUB BIOS modules | Bootloader payloads live-build reads |
| `isolinux` | ISOLINUX payloads | Bootloader payloads live-build reads |
| `syslinux-efi` | EFI syslinux payloads | Bootloader payloads live-build reads |
| `mtools` | `mcopy` | Writing the EFI system partition image |
| `dosfstools` | `mkfs.vfat` | Formatting that image |
| `qemu-system-x86` | `qemu-system-x86_64` | Firmware and live boot gates |
| `ovmf` | OVMF firmware blobs | Firmware boot gate |
| `ca-certificates` | CA bundle | HTTPS package sources |
| `git` | `git` | `SOURCE_DATE_EPOCH`, provenance, preflight tree checks |
| `sudo` | `sudo` | Running live-build as root |
| `dpkg` | `dpkg-query`, `dpkg-deb` | Preflight tool check and staged package validation |

`scripts/build-preflight.sh` verifies the required tools by name and reports the
providing package for each missing one.

Inside the image, `config/package-lists/installer.list.chroot` now names
`squashfs-tools` explicitly. Calamares unpacks the live squashfs during
installation and only Recommends it, so an offline install previously depended
on the install-recommends policy.

## Build procedure

On a prepared host, from the repository root:

```sh
bash scripts/build-preflight.sh
sudo ./auto/config
sudo ./auto/build
```

`auto/config` reads `FLUORINE_VERSION` if set, otherwise `VERSION`, validates
`MAJOR.MINOR.PATCH`, writes `config/includes.chroot/usr/share/fluorineos/version`,
and runs `lb config` with the fixed identity. `auto/build` derives
`SOURCE_DATE_EPOCH` from the commit when the caller did not set one, runs
`lb build noauto`, and tees output to `build-<UTC>.log`.

The release workflow (`build-iso.yml`, tags and manual dispatch) does the same in
a privileged `debian:trixie` container, then normalises the ISO name, writes and
verifies the checksum, runs the two QEMU gates, and attaches the ISO, sidecar,
and `build-info.txt` to the release.

Retry after a failed build:

```sh
sudo ./auto/clean
```

`auto/clean` preserves the bootstrap package cache and bootstrap stages; pass
`--purge` for a full wipe.

## Expected artifacts

| Artifact | Name | Produced by |
| --- | --- | --- |
| ISO | `FluorineOS-<version>-amd64.iso` | live-build, renamed by the workflow |
| Checksum | `FluorineOS-<version>-amd64.iso.sha256` | `sha256sum` in the workflow, or `scripts/release-verify.sh generate` |
| Provenance | `build-info.txt` | `scripts/build-info.sh --write` |
| Build log | `build-<YYYYMMDD>T<HHMMSS>Z.log` | `auto/build` |
| Verification evidence | `<evidence>/gate.txt`, `serial.log`, `<mode>.qemu.log` | `scripts/qemu-boot-gate.sh` |

live-build writes an intermediate image named
`FluorineOS-<version>-amd64.hybrid.iso`; the workflow requires exactly one
matching candidate and renames it.

## Expected artifact structure

Expected from the configuration, not observed, because no ISO was built:

| Path or property | Expected value | Source |
| --- | --- | --- |
| Live kernel | `/live/vmlinuz-*` | live-build, `--bootappend-live` |
| Live initrd | `/live/initrd.img-*` | live-build |
| Live root | `/live/filesystem.squashfs` | `squashfs-tools` |
| Live package manifest | `/live/filesystem.packages` | live-build |
| EFI boot image | `/boot/grub/efi.img` | `--bootloaders grub-efi` |
| EFI filesystem | FAT, holding `/EFI/BOOT/BOOTX64.EFI` | `grub-mkstandalone`, `mkfs.vfat` |
| El Torito | EFI boot catalog entry | `xorriso` |
| MBR | hybrid, so the same image boots from USB | live-build ISO options |
| Volume label | `FLUORINEOS_0_4_0` for version 0.4.0 | `auto/config` |
| Application id | `FluorineOS <version>` | `auto/config` |
| Boot entry label | `FluorineOS` | `config/bootloaders/grub-pc/grub.cfg` |
| Installed system | Calamares target with GRUB EFI, unsigned | `config/includes.chroot/etc/calamares/` |

`scripts/qemu-boot-gate.sh` depends on exactly one `live/vmlinuz-*` and exactly
one `live/initrd.img-*`; it fails the gate rather than guessing if either glob
matches zero or several files.

## Known failure points

| Failure | Symptom | Where it comes from | Detected by |
| --- | --- | --- | --- |
| Missing host tool | Build stops before bootstrap with an unfamiliar error | Partial package install on the host | `build-preflight.sh` |
| Windows or MSYS build tree | Wrong modes in the squashfs; hooks not executable | Building on `/mnt/*` or `/c/*` | `build-preflight.sh` |
| Network or removable filesystem | Wrong ownership, modes, and device numbers in the squashfs | Building on NTFS, FAT, exFAT, CIFS/SMB, or 9p | `build-preflight.sh` (`df -PT`) |
| Less than 8 GiB free | live-build fails late, often during ISO assembly | Host disk | `build-preflight.sh` |
| Missing staged `.deb` | Image builds with no desktop and no error | `config/packages.chroot/` incomplete | `build-preflight.sh` |
| Corrupt or duplicate staged `.deb` | dpkg fails inside the chroot after the bootstrap | Truncated copy or two versions of one package | `build-preflight.sh` |
| Staged package behind its source | Image ships old desktop or artwork | Release step not rerun after a bump | test suite (warning) |
| Missing backports pin | Hyprland resolves from trixie and the build fails | `config/archives/backports.pref.chroot` | `build-preflight.sh`, test suite |
| CRLF in hooks or archive lists | Shebang or list parsing fails at boot or bootstrap | Windows editor | preflight, test suite |
| Mirror drift | Different package versions than the previous build | Unpinned Debian mirrors and project archive | Provenance only, after the fact |
| Ambiguous ISO output | A stale ISO is renamed and published | Leftover file from an earlier run | Workflow now requires exactly one candidate |
| Wrong provenance version | Release notes name a version the image was not built from | `FLUORINE_VERSION` ignored by `build-info.sh` | Fixed in this pass; test suite asserts it |
| Unsigned boot chain | Secure Boot firmware refuses medium and installed system | Design decision, documented in `INSTALLER.md` | Not fixable without a signing key |

## Validation procedures

**Static, runnable on any host with Bash:**

```sh
bash scripts/build-preflight.sh
bash tests/run-all.sh
bash scripts/build-info.sh
```

Every shell script and hook also passes `shellcheck -x` with zero warnings
(verified with ShellCheck 0.10.0 on the audit host).

**Host and artifact checks on a build host:**

```sh
sudo ./auto/config
sudo ./auto/build
bash scripts/release-verify.sh verify --dir . --version <version>
```

`release-verify.sh generate --dir <dir>` writes the sidecar and re-reads it; the
comparison now parses the digest and filename, so it accepts both the plain and
binary-mode SHA-256 formats.

**Boot gates, after a successful build:**

```sh
bash scripts/qemu-boot-gate.sh --mode firmware \
  --iso FluorineOS-<version>-amd64.iso \
  --sha256-file FluorineOS-<version>-amd64.iso.sha256 \
  --evidence-dir <dir-outside-repo> --accel kvm

bash scripts/qemu-boot-gate.sh --mode live \
  --iso FluorineOS-<version>-amd64.iso \
  --sha256-file FluorineOS-<version>-amd64.iso.sha256 \
  --evidence-dir <dir-outside-repo> --accel kvm
```

The firmware gate requires an OVMF `BdsDxe` boot attempt and rejects
`Boot Failed`, `No bootable option`, and `Failed to load image`. The live gate
requires the kernel banner, squashfs mount, `multi-user.target`, and
`graphical.target`, and rejects kernel panics, squashfs errors, and the
"no medium containing a live file system" failure.

**Release acceptance:** ISO present and non-empty, sidecar verifies, exactly one
ISO candidate, provenance records the expected version and a commit, both boot
gates pass with their evidence directories retained. A checksum is a
consistency check, not a signature; the release assets are unsigned.

## Changes made in this pass

| Severity | Finding | File | Change |
| --- | --- | --- | --- |
| High | Tag builds recorded the `VERSION` file value in provenance, not the tag passed in `FLUORINE_VERSION`; `release-verify.sh` would then fail its own release | `scripts/build-info.sh` | Prefer `FLUORINE_VERSION`; test suite asserts it |
| High | Release workflow selected the first matching ISO from two globs, so a stale artifact could be published | `.github/workflows/build-iso.yml` | Require exactly one candidate and a non-empty file |
| Medium | Build entry points assumed the caller's working directory, so a build from elsewhere wrote state and the version file in the wrong place | `auto/config`, `auto/build`, `auto/clean` | Resolve the repository root and `cd` there |
| Medium | Preflight accepted MSYS `/c/...` as a native filesystem | `scripts/build-preflight.sh` | Reject `/[A-Za-z]/*` as well as `/mnt/*` |
| Medium | Preflight could not see a network or Windows filesystem mounted on a Linux path | `scripts/build-preflight.sh` | Read the type with `df -PT` and reject NTFS, FAT, exFAT, CIFS/SMB, and 9p |
| Medium | Preflight hard floor was 6 GiB while the documented requirement is 8 GiB | `scripts/build-preflight.sh` | Raise the hard floor to 8 GiB |
| Medium | Preflight only counted staged `.deb` files; corrupt, wrong-architecture, or duplicate packages passed | `scripts/build-preflight.sh` | Validate control fields with `dpkg-deb` and reject conflicting versions |
| Medium | A failed `lb build` exited with no summary or partial-artifact warning | `auto/build` | Report status and log path, warn about leftovers, preserve exit status |
| Low | `sha256sum` in binary mode writes `*filename`, so the generate self-check failed on MSYS | `scripts/release-verify.sh` | Compare parsed digest and filename |
| Low | Boot-gate cleanup removed only the temporary directory, leaving the copied kernel and initrd | `scripts/qemu-boot-gate.sh` | Remove the temporary tree |
| Low | `squashfs-tools` was only a Recommends of Calamares, so offline `unsquashfs` was not guaranteed | `config/package-lists/installer.list.chroot` | Add it explicitly |

## Remaining blockers

| Blocker | Why it blocks | Owner |
| --- | --- | --- |
| No executed build | Nothing here proves the flags, hooks, and package sets produce a bootable ISO on the current trixie snapshot | Release engineer, on a Linux host |
| No boot-gate run | Firmware handoff and headless live boot are unproven for the current inputs | Release engineer |
| No installer run | Calamares partitioning, LUKS1, and dual boot are unverified by this audit | QA |
| Staged `fluorine-desktop_0.15.1` behind its source | The image would ship old desktop packages; the test suite warns, it does not fail | Companion repository release |
| Newest tag `v0.2.0` behind `VERSION` 0.4.0 | A tag build and the tree would disagree until a 0.4.0 tag exists | Maintainer |
| Unpinned mirrors and mutable project archive | Two builds of one commit can differ; provenance explains a difference but cannot prevent it | Maintainer |
| No static validation gate on tags | `validation.yml` runs on pull requests and `main`, not on tag pushes, so the release build does not require the suite to have passed | Maintainer |
| Unsigned boot chain | Secure Boot must be disabled for both the medium and the installed system | Maintainer, needs a signing key |

The last two rows are policy gaps, not build defects. They are recorded here so
a green release run is not mistaken for a validated one.
