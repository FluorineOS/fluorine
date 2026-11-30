# Build system

How a FluorineOS image is produced, what it depends on, and what is still not
reproducible. `docs/VERSIONING.md` covers where the version comes from;
`docs/CI.md` covers the workflows; this document covers the build itself.

## Architecture

The image is a Debian `live-build` tree, not a custom builder. `auto/config`
calls `lb config` with the project's flags; `auto/build` calls `lb build`. Every
customisation is a file live-build already understands:

| Layer | Location | What it decides |
| --- | --- | --- |
| Build flags | `auto/config` | trixie, amd64, grub-efi only, ISO identity, live kernel command line |
| Repositories | `config/archives/*.list.*`, `*.pref.*`, `*.key.*` | Debian and backports sources, the Hyprland pin, the project archive and its key |
| Packages | `config/package-lists/*.list.chroot` | base, desktop, hardware, Hyprland, installer sets |
| Prebuilt packages | `config/packages.chroot/*.deb` | the three FluorineOS packages, installed from the tree |
| Files | `config/includes.chroot/` | Calamares modules, greetd, systemd units, skel, installer helpers |
| Hooks | `config/hooks/normal/*.hook.chroot` | identity, unit enablement, zram, the live installer rule |
| Boot menu | `config/bootloaders/grub-pc/grub.cfg` | live menu, Safe Graphics entry, integrity check |
| Generated identity | `config/includes.chroot/usr/share/fluorineos/version` | written by `auto/config`, read by the branding hook |

There are no binary hooks and no chroot package hook. Everything that must run
at build time runs in one normal hook phase, ordered by the numeric prefix.

## Build host dependencies

The container in `.github/workflows/build-iso.yml` installs this set; a local
build needs the same packages on a native Linux filesystem.

| Package | Needed for |
| --- | --- |
| `live-build` | `lb config`, `lb build` |
| `debootstrap` | the chroot bootstrap (a live-build dependency, named separately because a partial install fails late) |
| `xorriso` | ISO assembly |
| `squashfs-tools` | `mksquashfs` for the live filesystem |
| `grub-efi-amd64-bin` | `grub-mkstandalone`, the EFI image |
| `grub-pc-bin`, `isolinux`, `syslinux-efi` | the boot loader payloads live-build copies |
| `mtools` | `mcopy` for the EFI system partition image |
| `dosfstools` | `mkfs.vfat` for that image |
| `qemu-system-x86`, `ovmf` | the two boot gates, after a successful build |
| `ca-certificates` | HTTPS sources, including the project archive |
| `git` | version and provenance |
| `sudo` | `auto/config` and `auto/build` run live-build as root |

`scripts/build-preflight.sh` checks this list, the filesystem, free space, the
staged packages, the backports pin, CRLF endings, and stray secret files before
anyone starts a build. It is read-only and exits non-zero on a failed check.

## Environment requirements

- A native Linux filesystem. Building on a Windows mount loses mode bits and
  makes `mksquashfs` metadata wrong, so the build preflight refuses both WSL
  mounts (`/mnt/*`) and MSYS paths (`/c/*`), and rejects filesystem types that
  cannot carry Linux metadata (NTFS, FAT, exFAT, CIFS/SMB, 9p).
- Root, through `sudo`, for `auto/config` and `auto/build` only.
- About 8 GiB free: an unpacked trixie root, a chroot, and the ISO.
- Network access to `deb.debian.org` (trixie and trixie-backports) and to
  `https://fluorineos.github.io/apt-repo`.
- A clock. Nothing in the tree pins the build time; see below.
- `apt-get update` must have succeeded on the host at least once; live-build
  bootstraps from the host's configuration, not the tree's.

## Pipeline

1. `sudo ./auto/config` validates `VERSION`, writes the generated identity file,
   and runs `lb config` with the fixed flags.
2. `sudo ./auto/build` exports `SOURCE_DATE_EPOCH` from the commit when the
   caller did not set one, then runs `lb build` and tees the log to
   `build-<UTC>.log`.
3. The workflow renames the produced image to `FluorineOS-<version>-amd64.iso`,
   writes `FluorineOS-<version>-amd64.iso.sha256`, and verifies the sidecar.
4. Two boot gates run: UEFI firmware handoff, then a headless live boot to
   `graphical.target` (`scripts/qemu-boot-gate.sh`).
5. `scripts/build-info.sh --write build-info.txt` records provenance; the file is
   attached to the release beside the ISO and the checksum.

A downloaded release is checked with `scripts/release-verify.sh`; the naming
rules below, the checksum and signature distinction, and the verification
report are in `docs/RELEASE_ARTIFACTS.md`.

## Artifact naming

| Artifact | Name |
| --- | --- |
| Image | `FluorineOS-<version>-amd64.iso` |
| Checksum | `FluorineOS-<version>-amd64.iso.sha256` |
| Provenance | `build-info.txt` |
| Volume label | `FLUORINEOS_<major>_<minor>_<patch>` |
| ISO application id | `FluorineOS <version>` |
| EFI boot entry | `FluorineOS` |

The workflow normalises the live-build output name instead of assuming it, and
fails unless exactly one image matching `FluorineOS-*-amd64*.iso` exists and is
non-empty, so a stale artifact from an earlier run cannot be published. The
final name is asserted by re-reading the file before it is attached.

## Provenance

`scripts/build-info.sh` prints key=value lines: version, commit and describe
with a dirty flag, `SOURCE_DATE_EPOCH`, build time, host OS and kernel, the
versions of `lb`, `xorriso`, `mksquashfs`, `debootstrap`, and QEMU, and the
staged package versions. It reads; it creates nothing unless `--write` names a
path.

What it does not prove: that the published bytes were built from that commit.
A checksum of the ISO plus this file is an audit trail, not a signature. The
release assets are unsigned; the project's key signs the APT archive, not the
ISO.

## Known sources of non-determinism

| Source | Effect | Realistic mitigation |
| --- | --- | --- |
| Debian mirror state | Package versions change daily; the same tree builds different images on different days | Pin a snapshot via `snapshot.debian.org`; not done |
| `trixie-backports` | Hyprland moves within 0.55.x; the pin fixes the suite, not the version | Record `hyprland` version in provenance; enforcing it needs a snapshot |
| Project archive (`fluorineos.github.io/apt-repo`) | Mutable Pages content; a rebuild can pull a newer package than the one recorded | Record versions in provenance; sign and freeze per release |
| Build clock | ISO volume timestamps, file mtimes, archive member times | `SOURCE_DATE_EPOCH` set from the commit; tools honour it unevenly |
| Filesystem ordering | File order inside the squashfs follows directory traversal, which is not fixed by the tree | Compare two builds' contents; a `-sort` file would pin it, and none is configured |
| Host toolchain | `mksquashfs`, `xorriso`, `lb` versions change checksums | Recorded in provenance; pinning needs the same container digest for both builds |
| Locale, timezone, umask | Can leak into hooks that write files | Hooks write fixed content; not exhaustively verified |
| Compressor version and threads | xz output can vary with thread count | Single-threaded compression or fixed `-Xbcj` settings; not configured |
| Cached bootstrap | The workflow restores a package bootstrap cache keyed by config hash | Cache key includes the inputs; a stale cache is possible and would show as a version diff |

## Reproducibility assessment

**Bit-for-bit reproducibility is not demonstrated, and this document does not
claim it.** No two builds of this tree have been compared, no `.buildinfo`
format is produced, and several inputs above are still moving: the Debian
mirror, backports, and the mutable project archive.

What is realistic today:

1. The same commit, built on the same day from the same mirror state with the
   same container image, should produce identical checksums. This has not been
   tested.
2. `SOURCE_DATE_EPOCH` is now derived from the commit rather than the clock, so
   timestamps no longer differ between two builds of one commit.
3. Provenance records enough to explain a difference when one appears.

What would be needed for a real claim: a snapshot-pinned repository set, a
content-addressed container image for the build host, a second build in a clean
container, a comparison of both ISOs and their unpacked contents, and a recorded
result. None of that exists.

## Validation requirements

Each step below is documented and **unexecuted**; none of it was run for this
document.

**Static, runs now:**

```sh
bash tests/run-all.sh
bash scripts/build-preflight.sh
bash scripts/build-info.sh
```

**Before a release (requires a build host):**

```sh
sudo ./auto/config
sudo ./auto/build
sha256sum FluorineOS-<version>-amd64.iso
bash scripts/qemu-boot-gate.sh --mode firmware --iso <iso> --evidence-dir <dir> --accel kvm
bash scripts/qemu-boot-gate.sh --mode live --iso <iso> --evidence-dir <dir> --accel kvm
```

Interactive live and installer runs, disposable disk handling, snapshots, and
evidence layout are defined in `docs/VM_VALIDATION.md`.

**Reproducibility comparison (requires two clean hosts or two clean containers):**

```sh
# build A and build B from the same commit, same day, same container digest
sha256sum FluorineOS-<version>-amd64.iso > a.sha256   # in build A
sha256sum FluorineOS-<version>-amd64.iso > b.sha256   # in build B
diff a.sha256 b.sha256
# if they differ, compare contents, not bytes:
mkdir a b
xorriso -osirrox on -indev a.iso -extract / a
xorriso -osirrox on -indev b.iso -extract / b
diff -r a b | head
```

Record the result with `scripts/validation/record-result.sh` against ISO-01 or a
new test ID; do not mark a build reproducible without the diff output.

## Audit observations not acted on

| Observation | Status | Reason |
| --- | --- | --- |
| `curl` was installed in the build container and never used | Removed this pass | No step in the workflow calls it, and `apt` does not need it |
| `isolinux`, `syslinux-efi`, and `grub-pc-bin` are installed although the tree builds `grub-efi` only | Left in place | `config/bootloaders/README.md` records that live-build 20250505 reads `config/bootloaders/grub-pc` for both BIOS and UEFI; removing them needs a build to prove it |
| The bootstrap cache is keyed on config hashes, not on mirror state | Documented, not changed | A cached bootstrap can be older than the mirror; provenance records the package versions that actually landed |
| Version resolution exists in `auto/config` and again in the workflow | Kept | The workflow must work for a tag checkout and for a dispatch without trusting the tree; the suite checks both derive the same identity |
| No binary hooks and no chroot package hook exist | Intentional | All build-time work is one ordered normal hook phase; the suite checks prefix uniqueness |

## Remaining release blockers

| Blocker | Why it blocks |
| --- | --- |
| Staged `fluorine-desktop_0.15.1` behind source `0.16.4` | The image would ship none of the current desktop fixes |
| Newest tag `v0.2.0` behind `VERSION` 0.4.0 | The published artifact and the tree would disagree |
| No executed build in this review | Nothing here proves the flags, hooks, or package sets still produce a bootable image |
| Unpinned mirrors and mutable project archive | Two builds of one commit can differ; provenance explains it but does not prevent it |
| Unsigned boot chain | Secure Boot must be disabled; documented, not fixable without a signing key |
