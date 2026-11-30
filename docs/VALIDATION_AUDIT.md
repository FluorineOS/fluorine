# Pre-validation audit

Date: 2026-11-30
Scope: this repository (`FluorineOS/fluorine`): build configuration, hooks, Calamares
payload, staged packages, scripts, validation suites, workflows, and documentation.
The companion source repositories are outside this checkout; the three staged `.deb`
payloads were unpacked and inspected as artifacts.

Status: audit and static validation only. No ISO was built, no VM was booted, no
installation or hardware test was run, and no commit, tag, release, or deployment was
made.

## 1. Verdict

**Not ready for a validation release build.** One P1 blocker remains: the staged
`fluorine-desktop` and `fluorine-artwork` binaries are older than the documentation says
their sources are. No P0 defect was confirmed by inspection.

What is true today:

- The repository is clean and internally consistent after the low-risk corrections
  listed in section 6.
- The static suites pass 674 checks on the audit host. The five failing suites fail
  because this host lacks Linux validators or because MSYS ignores file modes; one
  additional assertion is a cross-repository content defect (section 7).
- The release workflow, boot gates, installer sequence, and version derivation are
  wired and agree with each other.
- No build, boot, install, encrypted boot, Snapper initialisation, hardware, or theme
  behaviour has been executed for the current tree. Those remain release gates, not
  proven results.

## 2. Repository state

| Item | Value |
| --- | --- |
| Branch | `main`, tracking `origin/main` |
| HEAD | `9780c41` (`chore(agents): ignore local AGENTS.md`), 2026-11-29 |
| Working tree | clean, no untracked files |
| Commits | 124 total; 74 since `v0.2.0` |
| Tags | `v0.0.1`, `v0.1.0`, `v0.2.0` |
| `VERSION` | `0.4.0` (unreleased) |
| Staged packages | desktop `0.15.1`, artwork `0.8.0`, keyring `0.0.2` |
| Public README | advertises `0.2.0`, the newest tag |
| Package lists | 103 entries across five manifests, no duplicates |
| Documentation | 24 documents under `docs/`, plus `TEST_PLAN.md` |
| Validation | 23 local suites plus the companion desktop suite |

The root also contains ignored build outputs (`*.iso`, `*.iso.sha256`, `test-disk.qcow2`,
`test-vars.fd`, `walls/`). They are not part of the tree and were not modified.

## 3. Method and environment limits

Read directly: `VERSION`, `auto/config`, `auto/build`, `auto/clean`, all hooks, every
Calamares module and `settings.conf`, all package lists and archive sources, the GRUB
configuration, the greetd and session files, all installer helper scripts, the scripts
under `scripts/`, every suite under `tests/`, both workflows, and all documentation.

The three staged `.deb` files were unpacked with a small read-only ar/xz extractor, so
the findings describe what the image will actually install, not what a companion source
tree is expected to contain.

This audit host is Windows with Git Bash. It has no `shellcheck`, `jq`, `luac`,
`dpkg-deb`, `visudo`, `desktop-file-validate`, or `rsvg-convert`, and `python3` resolves
to a Windows Store stub. A real Python 3.14 with PyYAML 6.0.3 was placed on `PATH` as
`python3` for the static run. MSYS also ignores `chmod 0600`/`0750` on files it creates,
which is why some installer fixtures fail here and pass on Linux. CI runs the same
suites on `ubuntu-24.04` with the validators installed; that run remains authoritative.

Not performed: ISO build, QEMU boot, installation, encrypted install, hardware checks,
`apt-cache` resolution against a live index, and any companion source build.

## 4. Change inventory

The 30 most recent commits and the 74 commits since `v0.2.0` were reviewed. They group
into the following work.

| Area | Representative commits | Effect |
| --- | --- | --- |
| Installer remediation | `b26c611`, `0b73ce5`, `6cfda8a`, `c9a697a`, `39ebfd7` | LUKS1 only, `initramfscfg`/`initramfs` after `packages`, repository-owned module configs, cleanup, log preservation, operator contracts and fixtures |
| Storage | `e7db625`, `dd657e3`, `d3e33c5` | Btrfs `@`/`@home`/`@snapshots`/`@log`, Snapper initialisation, boot and timeline timers disabled |
| Hardware | `01146ac`, `0255e76`, `12d1fe5`, `bcecfc6`, `f8a3c35` | Firmware and microcode coverage, `upower`, `brightness-udev`, `input` group, hardware documentation |
| Services and security | `eda7e01`, `f5ce099`, `128d30b`, `e0bd439`, `6a614e2`, `1401bff` | Socket-activated CUPS, mDNS firewall rule, security baseline and assertions |
| CI and release | `9712423`, `7c44f0b`, `e440c0f`, `0b0dd25`, `7c78e15`, `28283c8`, `e33d908` | Shared QEMU boot gate, release verification, provenance, build preflight, pinned actions, static validation workflow |
| Documentation and QA | `2906cb8`, `4a0b2dd`, `1cc5b09`, `5d1d980`, `1f5a079`, `3bb74d1`, `e569132`, `14f7b85`, `561e895` | 24 subsystem documents, QA matrix, expanded test plan, issue and pull request templates, dependency inventory |
| Desktop and artwork payload | `dedb078`, `2aea3b1`, `0961958`, `f19eb51` and package builds outside this tree | Staged desktop `0.15.1` and artwork `0.8.0`; their sources have since advanced |

Net effect: the installer, hardware support, documentation, and CI are materially more
complete than the published `0.2.0` image. The payload has not been republished with the
latest companion fixes.

## 5. Documentation against implementation

| Claim | Implementation | Status |
| --- | --- | --- |
| One version source, generated into the image | `VERSION` -> generated file -> branding hook; `release-consistency-test.sh` | Consistent |
| Installer uses LUKS1 and Btrfs with four subvolumes | `partition.conf`, `settings.conf`, `docs/INSTALLER.md` | Consistent after this audit |
| Package removal precedes the initramfs rebuild | `settings.conf` executable order; fixture test | Consistent |
| Secure Boot unsupported, unsigned chain | `auto/config`, `bootloader.conf`, workflow release text | Consistent |
| Archive areas `main contrib non-free-firmware` | `auto/config` and `docs/HARDWARE.md` | Corrected in this audit |
| ISO name derives from the version without an architecture suffix | `auto/config` | Corrected in this audit |
| Staged packages are current | staged `0.15.1` / `0.8.0`; docs state `0.16.4` / `0.8.1` | **Mismatch, P1** |
| Idle lock default is 600 seconds | shipped `config.lua` and `flr-settings` default 300; `hypridle.conf` 600 | **Mismatch, P2** |
| Orca, `upower`, `qt6ct`, VA-API, firmware present | package lists and artwork `Depends` | Consistent |
| Vulkan not installed | package lists; `docs/HARDWARE.md` says manual | Consistent |
| README release `0.2.0` | newest tag `v0.2.0` | Consistent |

## 6. Findings

### P0 - blocks building, booting, installing, or using the OS

None confirmed. The two shapes that would be P0 were checked specifically:

- **Encrypted boot:** `partition.conf` is LUKS1, `GRUB_ENABLE_CRYPTODISK=y` is set,
  `initramfscfg` and `initramfs` follow `packages`, and `crypttabOptions` carries
  `keyscript=/bin/cat`. This is correct by inspection, but no encrypted install of this
  sequence has been booted. It is a runtime gate, not a confirmed P0.
- **Live-boot residue in the target:** `live-boot` depends on
  `live-boot-initramfs-tools`, and `packages.conf` removes `live-boot` but not the
  backend. Debian's backend hook exits early when `/bin/live-boot` is absent, so the
  remaining package produces an initramfs without live-boot support. No P0, but the
  target initramfs still needs a boot test.

### P1 - release-critical

#### VA-01 Staged desktop and artwork packages lag their documented sources

- Location: `config/packages.chroot/fluorine-desktop_0.15.1_all.deb`,
  `config/packages.chroot/fluorine-artwork_0.8.0_all.deb`;
  `docs/DEPENDENCIES.md` (Staged project packages), `docs/BUILD.md` (Remaining release
  blockers), `docs/UPGRADES.md` (configuration defaults).
- Description: both binaries were built before the current companion sources. The
  package control metadata records `0.15.1` and `0.8.0`; the repository documentation
  records `0.16.4` and `0.8.1` as the source versions. The image installs the older
  binaries.
- Impact: the image would ship none of the desktop or artwork changes made after those
  builds, while the documentation describes them. A concrete visible case: the staged
  `config.lua` and `flr-settings` default `idle_lock` to 300 seconds, and `flr-config
  apply` rewrites the `hypridle` lock listener from that value. `docs/UPGRADES.md` says
  the default changed from 300 to 600, and `docs/HARDWARE.md` says the session locks at
  10 minutes, so the shipped image locks at 5 minutes while the documentation says 10.
- Evidence: `Version: 0.15.1` and `Version: 0.8.0` in the extracted `control` files;
  `docs/DEPENDENCIES.md` rows `0.15.1 staged; 0.16.4 source` and `0.8.0 staged; 0.8.1
  source`; `docs/BUILD.md` lists the staged desktop version as a release blocker; the
  extracted `etc/skel/.config/fluorine/config.lua` contains `idle_lock = 300`.
- Recommended fix: rebuild `fluorine-desktop` and `fluorine-artwork` from the current
  sources, publish both to the signed archive, replace the staged `.deb` files in
  `config/packages.chroot`, and rerun the static suites and `build-info.sh`. Do not
  build the ISO until the staged versions and the documentation agree.
- Verification: static for the package metadata and the documented versions; runtime
  for the effective idle timeout in a live or installed session.

### P2 - moderate defects and incomplete integration

#### VA-02 The static runner stopped at the first failing suite

- Location: `tests/run-all.sh`.
- Description: under `set -e`, the non-verbose branch ran the suite and captured `$?`
  afterwards, so a failing suite ended the runner before the summary. A second path
  ended the runner when the failure excerpt pipeline matched nothing.
- Impact: CI reported only the first failing suite and hid the rest, which is the
  opposite of a validation runner's purpose.
- Evidence: before the correction, `bash tests/run-all.sh` printed
  `== build-config-test` and exited 1 with no summary.
- Fix applied: record the suite status with `|| rc=$?` and tolerate an empty failure
  excerpt. The runner now completes all 23 suites.
- Verification: static; rerun of the runner.

#### VA-03 The ISO image name carried the architecture twice

- Location: `auto/config`, `--image-name`.
- Description: `--image-name "FluorineOS-${version}-amd64"` produced
  `FluorineOS-<version>-amd64-amd64.hybrid.iso`, because live-build appends the
  architecture itself. The repository's own architecture note, the workflow comment,
  and `README.md` all describe the single-suffix name.
- Impact: the produced filename disagrees with the README build instructions and the
  documented naming rule. The workflow's wildcard currently masks the difference, so a
  release would publish a correctly renamed file while a local build produces a
  different one.
- Fix applied: pass `--image-name "FluorineOS-${version}"`.
- Verification: static; one build is needed to confirm the produced name.

#### VA-04 The build enabled the `non-free` archive area

- Location: `auto/config`, `--archive-areas` and `--parent-archive-areas`;
  `docs/HARDWARE.md`.
- Description: both flags included `non-free`, while the project standard and the
  hardware documentation name only `main contrib non-free-firmware`. No package in the
  manifests requires `non-free`; the firmware and microcode entries resolve from
  `non-free-firmware`.
- Impact: the build would enable an archive area the project excludes, and a future
  package-list edit could pull proprietary software without a recorded decision.
- Fix applied: both flags now pass `main contrib non-free-firmware`, and the hardware
  document matches.
- Verification: static; a live `apt-get -s install` over the merged list is still needed
  to prove resolution.

#### VA-05 Software rendering is allowed on every live boot

- Location: `auto/config`, `--bootappend-live`.
- Description: `systemd.setenv=WLR_RENDERER_ALLOW_SOFTWARE=1` is applied to the default
  live entry, not only to the Safe Graphics entry. The flag also appears explicitly on
  that entry in `config/bootloaders/grub-pc/grub.cfg`.
- Impact: on real hardware, a broken GPU driver silently falls back to llvmpipe instead
  of failing visibly, turning a diagnosable problem into an unexplained slow desktop.
- Recommended fix: remove the variable from the default live append and keep it on the
  Safe Graphics entry, which is what that entry exists for.
- Verification: runtime; inspect `/proc/cmdline` and the renderer reported by
  `hyprctl systeminfo`.

#### VA-06 The idle lock has two sources of truth

- Location: shipped `etc/skel/.config/fluorine/config.lua` (`idle_lock = 300`),
  `flr-settings` default, `etc/skel/.config/hypr/hypridle.conf` (`timeout = 600`), and
  `docs/HARDWARE.md` / `docs/UPGRADES.md` (10 minutes, default 600).
- Description: `flr-config apply` rewrites the `hypridle` listener timeout from
  `config.lua`, so the literal 600 in the shipped `hypridle.conf` is not authoritative.
  The current payload therefore applies 300 seconds while the documentation and the
  literal file say 600.
- Impact: the settings panel and the documentation report a lock timeout the session
  does not honour. Locking earlier is not unsafe, but it is a documented promise that
  is wrong.
- Recommended fix: make 600 the single default in the desktop source, regenerate the
  skel file, and state in `hypridle.conf` that `flr-config` owns the listener timeout.
  This is part of VA-01's rebuild.
- Verification: runtime; set a timeout, log out and in, and time the lock.

#### VA-07 Stale LUKS2 references in validation and package documentation

- Location: `TEST_PLAN.md` (baseline paragraph and three LUKS test subsystem labels);
  `config/package-lists/fluorine.list.chroot` comment.
- Description: the plan said "LUKS2 automated partitioning" and labelled LUKS-02 to
  LUKS-04 as "LUKS2 encryption", while `partition.conf`, `docs/INSTALLER.md`, and the
  test procedures themselves require LUKS1. The package-list comment said "LUKS2 root
  unlocking".
- Impact: a tester could record the wrong expected format or treat a LUKS2 container as
  acceptable, which is the unbootable case the configuration avoids.
- Fix applied: the baseline and subsystem labels now say LUKS1, and the comment names
  encrypted-root unlocking without a format.
- Verification: static.

#### VA-08 The agent permission file grants broad privileged commands

- Location: `opencode.json`.
- Description: the file allows `external_directory: *`, `gpg *`, `reprepro *`,
  `sudo apt-get install *`, `sudo apt install *`, `chmod *`, and `cp *` without a
  prompt, and denies only the trivial `rm -rf /` forms.
- Impact: a future automation session can sign archive metadata, publish packages, and
  install arbitrary software without the human review gate those operations are meant
  to have.
- Recommended fix: move `gpg`, `reprepro`, and `sudo apt*` to `ask`; keep the read-only
  and repository commands allowed; add denies for recursive deletion outside the
  workspace.
- Verification: static; one dry run of a newly prompted command.

### P3 - minor issues, polish, and host-specific observations

| ID | Location | Finding | Fix | Verification |
| --- | --- | --- | --- | --- |
| VA-09 | `tests/validation/build-config-test.sh`, `scripts/build-preflight.sh` | The recursive CRLF check reported five LF-only archive files on the MSYS host; `git ls-files --eol` shows `i/lf w/lf` and a per-file grep finds no CR byte. | Replaced the recursive check with a per-file check (done). | Static |
| VA-10 | `scripts/release-verify.sh` | `generate` fails its own re-verification on MSYS because `sha256sum` writes the binary `*` marker; the sidecar is still valid for `sha256sum -c`. | Normalise the optional `*` before comparing, or compare digests only. | Static |
| VA-11 | `.gitattributes` | `config/archives/**` was not pinned to LF, so a Windows checkout could repeat the keyring CRLF failure for archive lists and preferences. | Added `config/archives/** text eol=lf` (done). | Static |
| VA-12 | Shipped desktop payload | `hyprland.lua` says `0.1.1`, `hypridle.conf` says `0.1.0`, and `kitty.conf` says `0.0.1`, while the package is `0.15.1`. | Remove version literals from static configuration headers. | Static |
| VA-13 | Shipped desktop payload, `hyprlock.conf` | Battery percentage reads `/sys/class/power_supply/BAT0/capacity` only. A second battery or `BAT1` shows nothing. | Sum or select `BAT*` with a small helper. | Runtime |
| VA-14 | Shipped desktop payload, `hyprland.lua` | `rounding = 4` and `decoration.shadow.enabled = true` are enabled; `README.md` documents hairline borders and a flat AMOLED canvas but neither value. | Document the deviation, or return to 0-2px and no shadow. | Runtime visual |
| VA-15 | `config/bootloaders/grub-pc/config.cfg` | The live menu forces `gfxmode=800x600`; the installed system sets `1920x1080,auto`. | Raise the live mode or document why it stays low. | Runtime visual |
| VA-16 | `config/bootloaders/grub-pc/` | Five `install*.cfg` files and `memtest.cfg` are dead under `--debian-installer none`. | Delete them or document them as live-build scaffolding. | Static |
| VA-17 | `README.md` | The QEMU example uses `-display gtk,gl=on`, the path the architecture notes say crashes under WSLg; the build dependency list omits `ca-certificates`, `ovmf`, and `qemu-system-x86`; the hardware table recommends NVIDIA although only `nouveau` ships. | Point at the non-GL path, add the missing build tools, and qualify the NVIDIA entry. | Static |
| VA-18 | `snapper-init` | `snapshots_is_separate_mount` compares `stat -c %d` values. Btrfs subvolumes on one filesystem share the same device, so a correct `@snapshots` mount always logs "not a separate subvolume mount". | Compare subvolume paths with `btrfs subvolume show` or read the mount table for the target. | Static |
| VA-19 | `tests/run-all.sh` | A suite that exits 0 without a `Summary` line is labelled "skipped (companion checkout absent)" even when it is a local suite. | Treat a missing summary as a failure unless the suite is known to skip. | Static |
| VA-20 | Companion `fluorine-desktop` test suite | The cloned desktop suite reports `flr-keys labels: killactive was not described`, and the staged `0.15.1` `flr-keys` has no label map at all. | Add the missing dispatcher label in the desktop repository and rebuild. | Static |
| VA-21 | `TEST_PLAN.md` known issues | The plan still says the desktop CI fails shellcheck on its Python utilities and the artwork CI lacks build dependencies. The companion repositories are outside this checkout, so this was not rechecked. | Recheck the companion CI before publishing and remove the note if it is no longer true. | Static |

## 7. Static validation results

Run on the audit host with a real Python 3.14.3 and PyYAML 6.0.3 supplied as `python3`.
This run supersedes the first pass and includes the suites added later in the pass.

| Result | Value |
| --- | --- |
| Suites | 24 |
| Passed | 20 |
| Failed | 4 |
| Skipped | 0 |
| Checks passed | 745 |
| Checks failed | 166 |

Every suite passed except the four below. The suites that shell out to `python3`
(`config-syntax`, `cross-subsystem`, `dependencies`, `docs-links`, `repo-templates`,
`shell-hygiene`, `test-matrix`) pass once the Windows Store placeholder is replaced by a
real interpreter; `release-verify` passes too, because the sidecar is now written in one
canonical form instead of relying on `sha256sum`'s platform-dependent output.

| Suite | Failures | Cause |
| --- | --- | --- |
| `phase2-test.sh` | 70 | `jq` is not installed on this host; the artifact inspector cannot run. |
| `phase3-test.sh` | 54 | MSYS refuses the fixture's symlinks, so its reduced `PATH` has no `bash` and the gate exits 127. |
| `phase4-test.sh` | 40 | MSYS ignores the fixture's `chmod 0750`/`0640`; helper runs stop at `install`. |
| `fluorine-desktop/tests` | 2 | One MSYS mode assertion (`0600` reports `644`); one real content assertion (`killactive` label missing, VA-20). |

None of the 166 failures is a failure of a Linux-only repository invariant. The
authoritative static run is the `validation.yml` job on `ubuntu-24.04`, which installs
the missing validators. The companion content failure is real and tracked as VA-20.

### Test-quality assessment

The suites are worth keeping:

- They are deterministic, unprivileged, and offline. The QEMU and installer suites use
  temporary directories and stub binaries, not a VM or a block device.
- They assert contracts, not file existence alone: the exact Calamares exec sequence,
  ordering constraints, version derivation, archive key copies, boot-gate exit codes,
  release sidecar format, documentation links, and security defaults.
- They fail closed on missing configuration and skip (rather than pass) on a missing
  optional validator.

Their limits:

- A missing validator turns a core check into `SKIP`. A local run without `shellcheck`,
  `luac`, `PyYAML`, or `desktop-file-validate` is not equivalent to CI.
- The companion checkout is discovered by a sibling path. A machine without it reports
  `SKIP` instead of failing, and a moving companion default branch can change the
  result without a commit here.
- `release-consistency-test.sh` compares installer branding only when an artwork
  checkout is present; a bare clone skips that comparison.
- The suite cannot prove package resolution, package installation, boot, install,
  encryption, hardware behaviour, or visual output.

## 8. Verification that needs runtime

These items cannot be cleared by inspection and must be recorded in `TEST_PLAN.md` with
evidence from one identified build.

| Area | What remains unproven |
| --- | --- |
| ISO build | `auto/config` with the corrected archive areas and image name, hook execution, squashfs assembly, El Torito catalog |
| Firmware | OVMF handoff, GRUB rendering at the configured mode, Secure Boot refusal on firmware with verification enabled |
| Live session | Autologin, Hyprland, Waybar, installer entry points, greeter skip on `/run/live` |
| Installer | Full Btrfs layout, LUKS1 automated and manual paths, one-passphrase boot, dual boot with `os-prober` |
| Target finalisation | Snapper root config, timer state, cleanup of live privilege and launcher, log preservation and redaction |
| First boot | greetd on vt 7, user groups, hostname resolution, `flr-doctor`, onboarding sheet |
| Desktop | Effective idle timings, lock screen, shader and wallpaper restore, Qt palette, Orca |
| Hardware | Firmware load, Wi-Fi, Bluetooth, audio, backlight, keyboard backlight, suspend, NVIDIA nouveau |
| Themes | Plymouth script, GRUB theme staging, Calamares QML and stylesheet |
| Upgrades | In-place package upgrade, pre-update snapshot, rollback |

## 9. Prioritized validation checklist

Complete in this order. Do not start a later stage until the previous one passes.

### Before the build

- [ ] Rebuild `fluorine-desktop` from the current source and publish it to the signed
      archive; replace `config/packages.chroot/fluorine-desktop_*.deb` (VA-01).
- [ ] Rebuild `fluorine-artwork` from the current source, publish it, and replace the
      staged `.deb` (VA-01).
- [ ] Confirm the shipped `config.lua` and `flr-settings` default and the documentation
      agree on the idle lock (VA-06).
- [ ] Decide the software-rendering boot parameter (VA-05) and the `opencode.json`
      permission policy (VA-08).
- [ ] Run `bash tests/run-all.sh` in the CI container or an equivalent Linux host; the
      run must be clean apart from documented environment skips.
- [ ] Run `bash scripts/build-preflight.sh` on the native ext4 build host.
- [ ] Confirm `VERSION`, the staged package versions, the Calamares branding, and the
      intended tag agree.
- [ ] Record the start commit and the three package versions in the validation log.

### Build and boot gates

- [ ] `sudo ./auto/config` and `sudo ./auto/build` in a fresh tree.
- [ ] Confirm the produced name is `FluorineOS-<version>-amd64.hybrid.iso` and the
      checksum verifies.
- [ ] `scripts/qemu-boot-gate.sh --mode firmware` passes.
- [ ] `scripts/qemu-boot-gate.sh --mode live` reaches `graphical.target`.
- [ ] Inspect the ISO volume label, application id, and single UEFI boot entry.

### Installation

- [ ] Install with the default Btrfs layout and no encryption.
- [ ] Install with LUKS1 automated partitioning and boot with one passphrase prompt.
- [ ] Confirm `@`, `@home`, `@snapshots`, and `@log` are separate subvolumes.
- [ ] Confirm `/etc/snapper/configs/root` exists and `snapper --no-dbus -c root list`
      works.
- [ ] Confirm the live installer rule, launcher, profile hook, and greetd drop-in are
      absent from the target.
- [ ] Confirm `/var/log/fluorineos-install/` contains the redacted session log.
- [ ] Confirm dual boot lists another installed OS.

### Installed system

- [ ] greetd on vt 7 and Hyprland after login.
- [ ] Effective dim, lock, and suspend timings.
- [ ] Wallpaper, shader, and lock-screen restore.
- [ ] `flr-doctor` reports no unexpected failure.
- [ ] Qt application uses the shipped palette; Orca launches.
- [ ] Printing over mDNS, network browsing, Bluetooth, audio, backlight, and suspend.
- [ ] NVIDIA nouveau and at least one Intel or AMD machine.

### Release

- [ ] Update `README.md`, the organization profile, and the website with the new image
      size and digest only after the artifact is final.
- [ ] Rebuild the QA matrix if `TEST_PLAN.md` changed.
- [ ] Obtain explicit approval before pushing the release tag.

## 10. Readiness statement

The tree is a coherent pre-release candidate: its build flags, installer sequence,
version derivation, package manifests, documentation, and validation suites agree after
the corrections in this audit, and the static suites cover the contracts that can be
checked without a machine.

It is not ready to produce a validation ISO because the payload is stale (VA-01), the
idle lock is documented incorrectly for the shipped package (VA-06), and three
behavioural decisions remain open (VA-05, VA-08, and the recurring package rebuild).
Once the two packages are rebuilt and published, the tree can enter the build-and-boot
stage; every item in section 8 still needs executed evidence before any release claim.

## 11. Follow-up (2026-12-01)

Findings closed after this audit, and what remains. The sections above are kept as the
record of the state they describe.

| Finding | Status | Evidence |
| --- | --- | --- |
| VA-01 staged payload lag | **Closed** | `fluorine-desktop` 0.17.0 and `fluorine-artwork` 0.8.1 were rebuilt from the current companion sources on native ext4 with `scripts/publish-deb.sh`, lintian raised no errors, both were restaged in `config/packages.chroot`, and the signed archive now serves 0.17.0, 0.8.1, and 0.0.2. |
| VA-06 idle-lock sources disagree | **Closed** | The shipped `etc/skel/.config/fluorine/config.lua` and `flr-settings` now carry `idle_lock = 600`, matching `hypridle.conf` (600 s) and the documentation. |
| VA-20 `flr-keys` has no `killactive` label | **Closed** | The 0.17.0 `flr-keys` maps `killactive` to "close this window"; the staged package contains it. |
| Unsigned release sidecar under MSYS | **Closed** | `release-verify.sh` writes one canonical two-space form instead of depending on `sha256sum` output. |
| `validation.yml` never ran | **Closed (new finding)** | GitHub rejected the workflow because workflow-level `env` used the `runner` context; every run failed in 0 s with no jobs. The log path now uses `github.workspace`, and the upload path stays inside the workspace. |
| A build could publish a stale ISO | **Closed (new finding)** | `auto/build` now fails unless exactly one ISO exists, is non-empty, and is newer than the build start. |
| No ISO had been built from the current tree | **Closed** | Workflow dispatch run 46488116477 (commit `6988b14`) built `FluorineOS-0.4.0-amd64.iso`, 1,763,031,040 bytes, and verified its sidecar inside CI. The image contains desktop 0.17.0 and artwork 0.8.1. |
| No boot gate had run for the current inputs | **Closed** | The same run passed the OVMF firmware handoff (ISO-03) and the headless live boot to `graphical.target` (ISO-04); both steps reported `BOOT-GATE PASS`. |

Remaining, unchanged by the fixes:

- VA-05 (software rendering on every live boot) and VA-08 (`opencode.json` permission
  breadth) are still maintainer decisions.
- No installation, interactive live session, or hardware run has been executed. The build and both automated boot gates ran on 2026-11-30 (run 46488116477); the rest of section 8 remains the gate.
- The published image and README still describe 0.2.0; a 0.4.0 image does not exist yet.
- `VERSION` 0.4.0 and the newest tag `v0.2.0` still differ, which is expected until the
  next release is tagged but blocks a version-consistency claim today.
