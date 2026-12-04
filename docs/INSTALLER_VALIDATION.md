# Installer validation

This document is the dedicated Calamares validation report for the current
installer configuration. It verifies each area the earlier audit flagged against
the files that ship today, records the one confirmed static defect that was
repaired, and defines the installation test matrix needed to close the runtime
gates.

No installation was executed for this report. No ISO was built, no VM was
booted, no disk was touched, and no privileged command was run. Every statement
below is either static inspection or a fixture test that runs against temporary
directories.

Related documents: `docs/INSTALLER.md` (contracts), `docs/VALIDATION_AUDIT.md`
(the earlier repository audit), `TEST_PLAN.md` (canonical runtime plan), and
`tests/validation/phase4-test.sh` (non-destructive installer fixtures).

## Verdict

**Statically coherent; not runtime-validated. No P0 defect was found.**

The installer configuration is internally consistent: LUKS1 is the only
encryption format offered, the initramfs is rebuilt after the live packages are
removed, the Btrfs subvolume layout matches the Snapper helper, cleanup removes
every live-only path, and the live sudo rule is scoped to one executable.

What is missing is execution. The last recorded full-disk install used ext4 with
a swap partition and an earlier module sequence; the current Btrfs, LUKS1, and
Snapper sequence has never been installed and booted. Those are P1 validation
gaps, not confirmed defects.

## Method and limits

Read directly:

- `config/includes.chroot/etc/calamares/settings.conf`
- every file under `config/includes.chroot/etc/calamares/modules/`
- `config/includes.chroot/usr/lib/fluorineos/snapper-init`,
  `installer-cleanup`, `installer-log-preserve`
- `config/includes.chroot/etc/default/grub`
- `config/package-lists/*.list.chroot`
- `config/hooks/normal/*.hook.chroot`
- `auto/config` (live boot and Secure Boot flags)
- `SOURCE_OF_TRUTH/PROJECT_CONTEXT.md`,
  `SOURCE_OF_TRUTH/ARCHITECTURE_GOTCHAS.md`,
  `SOURCE_OF_TRUTH/BUILD_STATUS.md`
- `docs/INSTALLER.md`, `docs/VALIDATION_AUDIT.md`, `docs/KNOWN_ISSUES.md`
- `tests/validation/phase4-test.sh`

Limits: the audit host is Windows Git Bash. It cannot run Calamares, mount a
filesystem, create a LUKS container, or execute the Btrfs helpers against a real
Btrfs filesystem. MSYS also ignores some permission modes, which makes several
installer fixtures fail here while they pass in CI. Those fixture failures are
recorded as environment limitations, not as installer defects.

## Issue-by-issue verification

The earlier audit's installer findings, checked against the current files.

| Area | Earlier finding | Current implementation | Status | Runtime test | Severity if wrong |
| --- | --- | --- | --- | --- | --- |
| LUKS and GRUB compatibility | LUKS2 cannot be unlocked by Debian's GRUB; any LUKS2 path would install an unbootable disk | `partition.conf` sets `luksGeneration: luks1`; `GRUB_ENABLE_CRYPTODISK=y`; `luksbootkeyfile` runs after `fstab`; `initramfscfg` + `initramfs` run after `packages`; `crypttabOptions` carries `keyscript=/bin/cat` | Correct statically, never executed | INS-21, INS-22 | Critical |
| Secure Boot support | A shim-booted live medium with an unsigned target produced an install that would not boot | `auto/config` has no `--uefi-secure-boot`; `bootloader.conf` installs unsigned GRUB; `docs/INSTALLER.md` and `docs/INSTALL.md` state the limitation; no shim package in the image | Consistent; documented unsupported | INS-23 | Critical if support is claimed |
| Snapper and Btrfs initialization | `findmnt /` inside the chroot reported the live overlay, so Snapper silently skipped every installation | `shellprocess.conf` measures the mounted target with `stat -f -c %T "${ROOT}"` and passes `--root-fstype`; `snapper-init` validates with `snapper --no-dbus -c root list` and fails instead of reporting success | Correct statically; one warning bug fixed below | INS-25, INS-26 | High |
| Encrypted swap | Swap encryption and unlock were never verified; hibernation is not supported | Calamares creates LUKS swap when the user selects swap in an encrypted install; `fstab.conf` crypttab options apply to it; `luksbootkeyfile` registers the keyfile with every container; no `resume=` parameter | No explicit configuration, depends on the Calamares default and the user's swap choice | INS-24 | High |
| os-prober | Dual boot was configured but never exercised | `os-prober` is in `installer.list.chroot`; `/etc/default/grub` sets `GRUB_DISABLE_OS_PROBER="false"`; `grubcfg` stays out of the sequence so the shipped file is authoritative | Correct statically, never executed | INS-34 | Medium |
| Debian Calamares leftovers | Debian installer entries, branding, and autostart files could survive into the target | `installer-cleanup` removes the Debian desktop entries, pixmaps, `/etc/calamares`, Debian branding, and helper modules; fixtures assert the removals and that unrelated files are kept | Fixture-covered on Linux; not executed in a real target | INS-27 | High |
| Live sudo permissions | An earlier rule also granted `/usr/bin/env`, which is unrestricted root | The rule grants `NOPASSWD` only for `/usr/bin/calamares`, mode 0440, visudo-checked, with `env_keep` for three Wayland variables; cleanup removes it from the target | Correct statically and in fixtures | INS-13, INS-27 | Critical |
| Locale | `localecfg` is fatal on failure; `locales` had to be explicit | `locales` is in `base.list.chroot`; `locale.conf` disables GeoIP and inherits the live timezone; `localecfg` is in the exec sequence | Correct statically | INS-15, INS-17 | Medium |
| Keyboard | The localed path would leave `/etc/default/keyboard` unwritten in the target | `writeEtcDefaultKeyboard: true`, `useLocale1: false`, empty `convertedKeymapPath`; `keyboard-configuration` is installed | Correct statically | INS-16 | Medium |
| Installer logging | A failed install left no readable log in the target | `installer-log-preserve` copies the newest Calamares log to `/var/log/fluorineos-install/session.log`, redacts credential-shaped values, records context, and notes a missing log without failing the install | Fixture-covered | INS-28 | Medium |
| Hostname | The users module had to write `/etc/hostname` and the matching `/etc/hosts` entry | `users.conf` uses `location: EtcFile`, `writeHostsFile: true`, `template: fluorine`, and Calamares' built-in forbidden names; the live image writes the same pair | Correct statically | INS-33 | Medium |
| No-op or ineffective modules | Several packaged modules could rewrite authoritative files or configure nothing | `displaymanager`, `networkcfg`, `services-systemd`, `grubcfg`, and `luksopenswaphookcfg` are absent from the sequence with the reason recorded in `settings.conf`; `displaymanager.conf` is documentation only; `mount` keeps the packaged bind-mount list | No ineffective module found in the sequence | Static inspection; no separate runtime test | Medium |
| Staged payload (VA-01) | Staged desktop and artwork packages lagged their documented sources | Rebuilt and republished on 2026-12-01: `config/packages.chroot` carried `fluorine-desktop_0.17.0_all.deb` and `fluorine-artwork_0.8.1_all.deb`, and the signed archive served the same versions | Superseded by the 2026-12-02 payload below | Not an install step | Closed |
| Staged payload (2026-12-04) | The desktop visual overhaul and the phase 2 refinements changed the desktop package again | Rebuilt from the current sources and staged: `config/packages.chroot` carries `fluorine-desktop_0.18.10_all.deb` and `fluorine-artwork_0.9.3_all.deb` | Staged only; the signed APT archive still serves 0.17.0/0.8.1 until it is republished | Not an install step | Open |

## Confirmed defect fixed in this pass

### Snapper subvolume-boundary check compared device numbers

- Location: `config/includes.chroot/usr/lib/fluorineos/snapper-init`,
  `snapshots_is_separate_mount`.
- Defect: the check compared `stat -c %d` for `/` and `/.snapshots`. Every Btrfs
  subvolume of one filesystem reports the same `st_dev`, so the shipped
  `@snapshots` layout always logged "`/.snapshots` is not a separate subvolume
  mount", even when the subvolume was mounted correctly. That warning sends an
  operator looking for a layout problem that does not exist and weakens trust in
  the one log the installer writes.
- Fix: compare Btrfs subvolume IDs reported by `btrfs subvolume show`, which are
  independent of the mount namespace (unlike `findmnt` inside a chroot). When
  the IDs cannot be read, the helper records nothing rather than a false
  warning.
- Verification added: `tests/validation/phase4-test.sh` asserts the helper uses
  `btrfs subvolume show` and no longer compares `stat -c %d`.
- Runtime verification: INS-26 on a real Btrfs install.

## Verified installer contracts

| Contract | Evidence |
| --- | --- |
| Exact module sequence and ordering | `phase4-test.sh` `sequence-exact` and nine `before` assertions |
| No effective packaged module overrides a repository-owned file | `sequence-excludes-*` for the five excluded modules |
| LUKS1 only | `partition-luks-generation luks1`, `partition-no-luks2` |
| initramfs rebuild after live package removal | sequence assertions `packages` before `initramfscfg` and `initramfs` |
| Keyfile path and single prompt | `fstab-crypttab-options`, `luksbootkeyfile` in sequence, `GRUB_ENABLE_CRYPTODISK=y` |
| Secure Boot not claimed | `autoconfig-no-secure-boot`, `packages-no-shim`, release text |
| Live sudo scope | `sudoers-single-command`, `sudoers-no-env-grant`, `desktop-exec` |
| Cleanup path list | fixtures remove eleven live-only paths and keep five unrelated files |
| Log redaction and modes | fixtures reject `password:` and `passphrase=` values, assert 0640/0750 |
| Snapper repair, seed, and failure paths | fixtures for create, idempotence, template seed, broken config, missing snapper |
| Offline package removal | `packages.conf` removes live-boot, live-config, calamares, and the Debian settings package with `update_db: false` |

## Installer test matrix

Every test is destructive only to a disposable VM disk. Never run these against
a real machine or real storage. Record each result with
`scripts/validation/record-result.sh`; evidence must live outside the
repository.

Environment notation: **UEFI** means UEFI firmware with Secure Boot disabled;
**BIOS** means legacy/CSM firmware; **VM** means a disposable virtual disk.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| INS-01 | Standard Btrfs installation completes | UEFI VM, 20 GiB disk, no encryption | Boot the live medium, start Calamares, choose erase disk, Btrfs, no swap, create user, install | Installer reaches the finished page with no failed job; no error dialog; target unmounted cleanly | TBD | TBD | Critical | Calamares `session.log`, `install-context.txt`, disk layout |
| INS-02 | Standard installation first boot | INS-01 completed | Reboot the VM from the installed disk | greetd appears on vt 7; after login Hyprland starts; no emergency shell or missing-root prompt | TBD | TBD | Critical | Boot log, greetd status, `hyprctl version` |
| INS-03 | Installer finishes without network | UEFI VM, network physically disconnected | Run INS-01 with no link | Install completes from the squashfs; no mirror or DNS error; target boots | TBD | TBD | Critical | Calamares log, `apt` lines, target boot log |
| INS-04 | EFI boot entry and fallback loader | INS-01 completed | `efibootmgr -v`; inspect the ESP; remove the NVRAM entry and boot again | NVRAM entry `FluorineOS` exists, points at `\EFI\FluorineOS\grubx64.efi`, and `\EFI\BOOT\BOOTX64.EFI` is present; the fallback path boots without NVRAM | TBD | TBD | Critical | `efibootmgr -v`, `find` on the ESP, boot photo |
| INS-05 | ESP is valid and self-contained | INS-01 completed, root mounted | `fsck.vfat -n` on the ESP; mount it and inspect `grub.cfg` | FAT filesystem is clean; `grub.cfg` names the installed kernel and initrd paths, not `/live/` paths | TBD | TBD | High | `fsck` output, `grub.cfg`, file listing |
| INS-06 | Automated partition layout | UEFI VM, blank disk | Choose erase disk with defaults; after install inspect `lsblk`, `parted -l`, `blkid` | GPT; ESP sized for the layout; root Btrfs; swap only if selected; no unpartitioned tail; partition types correct | TBD | TBD | High | `lsblk -f`, `parted -l`, `blkid` |
| INS-07 | Manual partitioning path | UEFI VM, blank disk | Create ESP and Btrfs root manually, keep `/boot` inside root, install | Module accepts the layout; conversion to Btrfs subvolumes succeeds; install completes; system boots | TBD | TBD | High | Partition screenshot, Calamares log, boot result |
| INS-08 | Filesystem creation and fstab | INS-01 completed | `findmnt`, `cat /etc/fstab`, `btrfs filesystem usage /` | fstab uses UUIDs, correct mount options, `subvol=` entries, and no stale live mount; Btrfs is healthy | TBD | TBD | High | `fstab`, `findmnt`, `btrfs filesystem usage` |
| INS-09 | Btrfs subvolumes match the layout | INS-01 completed | `btrfs subvolume list /`; `findmnt -t btrfs` | `@` at `/`, `@home` at `/home`, `@snapshots` at `/.snapshots`, `@log` at `/var/log`; each is a separate subvolume | TBD | TBD | High | `btrfs subvolume list`, `findmnt` |
| INS-10 | Bootloader installation and menu | INS-01 completed | Inspect `/boot/grub/grub.cfg`; boot every menu entry | GRUB starts from the ESP; menu has FluorineOS entries, a recovery entry, and no live-medium entries; kernel command line is `quiet splash` with no `resume=` | TBD | TBD | Critical | `grub.cfg`, boot photos, `/proc/cmdline` |
| INS-11 | Bootloader update path | INS-01 completed | `update-grub`; reboot | Regeneration succeeds, keeps the same entries, and does not add os-prober warnings when no other OS exists | TBD | TBD | Medium | `update-grub` output, diff of `grub.cfg` |
| INS-12 | User account creation | INS-01 completed | `getent passwd <user>`, `id`, `stat -c %a /home/<user>` | User exists with the chosen shell and home; home mode is 0700; root account is locked (`passwd -S root`) | TBD | TBD | High | `getent`, `id`, `passwd -S`, `stat` |
| INS-13 | Installed sudo permissions | INS-01 completed | `sudo -l`, `cat /etc/sudoers.d/10-installer`, attempt `sudo id` | User is in `sudo`; `/etc/sudoers.d/10-installer` grants the expected policy; no live-only `/usr/bin/calamares` rule remains | TBD | TBD | Critical | `sudo -l`, sudoers file, cleanup log |
| INS-14 | Password policy enforcement | Calamares users page | Try a 7-character password, then an 8-character password, then an empty password | 7 and empty are rejected with a clear message; 8 is accepted; no character-class rule blocks a long passphrase | TBD | TBD | High | Screenshots of each rejection/acceptance |
| INS-15 | Locale generation | INS-01 completed | `locale`, `locale -a`, `cat /etc/locale.gen`, `cat /etc/default/locale` | The chosen locale is generated and active; no `localecfg` failure in the log; unrelated locales are not forced | TBD | TBD | Medium | Command output, Calamares log |
| INS-16 | Keyboard configuration | INS-01 completed | `cat /etc/default/keyboard`, `localectl status`, type in the console and session | Layout and model match the selection; console keymap works on tty; Wayland session uses the same layout | TBD | TBD | Medium | File content, `localectl`, typed-key evidence |
| INS-17 | Timezone and clock | INS-01 completed | `timedatectl`, `readlink /etc/localtime`, `hwclock --show` | Chosen timezone is applied; local time and UTC are consistent; no America/New_York fallback | TBD | TBD | Low | `timedatectl`, `hwclock` |
| INS-18 | Networking after installation | INS-01 completed | `nmcli device status`, `nmcli connection show`; connect to a network | NetworkManager runs; no live Wi-Fi profile was copied; a new connection can be created and reaches the internet | TBD | TBD | High | `nmcli` output, connection test |
| INS-19 | Installed package set | INS-01 completed | `dpkg --audit`, `dpkg -l` for live and installer packages; `apt-get -s upgrade` | No half-configured packages; `live-boot`, `live-config`, `calamares`, and the Debian settings package are absent; the desktop stack is present | TBD | TBD | High | `dpkg --audit`, package list, apt simulation |
| INS-20 | Desktop session after installation | INS-02 passed | Log in; check Hyprland, Waybar, notifications, wallpaper, terminal, launcher | The same session starts as on the live medium, without the live installer entry or live profile shim | TBD | TBD | High | `hyprctl`, process list, screenshot |
| INS-21 | Automated LUKS1 encryption | UEFI VM, blank disk | Choose erase disk with encryption; install; reboot | `cryptsetup luksDump` reports `Version: 1` and PBKDF2; GRUB asks for the passphrase once; initramfs asks once; desktop starts | TBD | TBD | Critical | `luksDump`, boot photos, `crypttab`, initramfs listing |
| INS-22 | Manual LUKS1 encryption | UEFI VM, blank disk | Create an encrypted root manually; install; reboot | Same result as INS-21; the manual page and automated page produce the same container format and unlock count | TBD | TBD | Critical | `luksDump`, Calamares log, boot photos |
| INS-23 | Secure Boot refusal is consistent | UEFI VM with Secure Boot enabled | Try the live medium, then the installed disk from INS-01 | Firmware refuses both with a verification error; neither partially boots; no silent post-install failure | TBD | TBD | Critical | Firmware photos for both attempts |
| INS-24 | Encrypted swap | INS-21 completed with swap selected | `swapon --show`, `cat /etc/crypttab`, `dmsetup ls`, try hibernate | Encrypted swap is active and unlocked from crypttab; no `resume=` parameter; hibernation is not offered or documented as working | TBD | TBD | High | `swapon`, `crypttab`, `dmsetup`, `/proc/cmdline` |
| INS-25 | Snapper configuration on Btrfs | INS-01 completed | `test -f /etc/snapper/configs/root`, `snapper --no-dbus -c root list`, `systemctl status snapper-*` | Config exists with `SUBVOLUME="/"` and `TIMELINE_CREATE="no"`; list works; boot and timeline timers are disabled; cleanup timer remains | TBD | TBD | High | Config, snapper list, timer state, `snapper.log` |
| INS-26 | Snapper subvolume warning is accurate | INS-01 completed | Inspect `snapper.log` for the subvolume warning; `btrfs subvolume show /.snapshots` | No false "not a separate subvolume mount" warning when `@snapshots` is separate; a genuine same-subvolume layout does warn | TBD | TBD | Medium | `snapper.log`, `btrfs subvolume show` |
| INS-27 | Installed cleanup | INS-01 completed | Check the live sudo rule, launcher entry, profile hook, greetd drop-in, `/etc/calamares`, Debian entries, shortcuts | All live-only paths are absent; `/etc/sudoers.d/10-installer` and user desktop files remain | TBD | TBD | Critical | `cleanup.log`, file listings |
| INS-28 | Installer log preservation | INS-01 completed | `ls -l /var/log/fluorineos-install`, read each file, grep for the test password | `session.log`, `install-context.txt`, `snapper.log`, and `cleanup.log` exist; modes 0640/0750; no password or passphrase value appears | TBD | TBD | Medium | Directory listing, file excerpts, grep results |
| INS-29 | Too-small disk is blocked | UEFI VM, 10 GiB disk | Start the installer and continue past welcome | Welcome page blocks with the storage requirement; no partition table is written; no installer job runs | TBD | TBD | High | Welcome screenshot, `session.log`, disk unchanged |
| INS-30 | Package-step failure aborts before bootloader | Test ISO with a deliberately failing removal, VM disk | Run the install with the injected failure | Installer fails at `packages`; bootloader is not installed; target is not presented as bootable; the error is logged | TBD | TBD | High | Calamares log, target inspection |
| INS-31 | Cancelled installation leaves no boot entry | UEFI VM | Start the install, cancel after partitioning, reboot the firmware | No FluorineOS NVRAM entry is created before the bootloader step; the live medium remains bootable | TBD | TBD | Medium | `efibootmgr -v`, boot result |
| INS-32 | Reboot from the finished page | INS-01 completed | Choose reboot on the finished page | The live session shuts down cleanly, the disk is unmounted, firmware starts, and the installed system boots without a dirty-overlay warning | TBD | TBD | Critical | Shutdown log, boot serial log |
| INS-33 | Hostname and `/etc/hosts` | INS-01 completed | `hostname`, `cat /etc/hostname`, `cat /etc/hosts`, run `sudo true` | Chosen hostname is set; `127.0.1.1` names it; sudo prints no "unable to resolve host" warning | TBD | TBD | Medium | Command output, `hosts` excerpt |
| INS-34 | Dual boot with os-prober | VM with a second installed OS, UEFI | Install FluorineOS beside the existing OS; boot the installed system | GRUB lists the other OS; existing EFI entries are preserved; selecting it boots | TBD | TBD | Medium | `grub.cfg`, `efibootmgr -v`, boot photo |
| INS-35 | Reinstall repairs Snapper | INS-01 completed | Install again over the existing Btrfs system | Existing `/etc/snapper/configs/root` is repaired and verified; `snapper.log` records the existing configuration; install completes | TBD | TBD | Medium | `snapper.log`, config diff |

## Result recording

```sh
scripts/validation/record-result.sh --test-id INS-21 --result PASS \
  --environment "UEFI, KVM, q35, 20 GiB qcow2, LUKS1 automated" \
  --evidence /var/tmp/install-validation/INS-21
```

`PASS` and `FAIL` require an evidence path outside the repository. `BLOCKED`
and `SKIP` require a note that names the missing environment.

## Unresolved P0 and P1 issues

### P0

None confirmed by inspection. The two shapes that would be P0 were checked:
the encrypted boot chain is internally consistent, and no configuration path
produces LUKS2 or a signed/unsigned mismatch.

### P1

| ID | Issue | Why it blocks | Required closure |
| --- | --- | --- | --- |
| IV-01 | No encrypted installation has been executed against the current module sequence | LUKS1, the GRUB cryptodisk, the keyfile, and the initramfs ordering are correct only by inspection; any ordering or keyfile regression produces an install that completes and then cannot boot | INS-21 and INS-22 on a disposable VM, with `luksDump`, one-prompt boot, and initramfs contents recorded |
| IV-02 | No Btrfs/Snapper installation has been executed | The subvolume layout and the Snapper helper have fixture coverage but no real Btrfs target; a silent skip or a validation failure would leave the installed system without snapshots | INS-09, INS-25, INS-26, and INS-35 |
| IV-03 | The current module sequence has never completed a full install | The last recorded install used ext4 with swap and an earlier sequence; the current sequence has changes in ordering and target finalisation | INS-01 through INS-05 and INS-27 through INS-33 |
| IV-04 | Staged payload was older than its documented source | **Closed 2026-12-01.** `fluorine-desktop` 0.17.0 and `fluorine-artwork` 0.8.1 were rebuilt from source, verified with lintian, staged, and published; the remaining work is the ISO rebuild that consumes them |

### P2

| ID | Issue | Required closure |
| --- | --- | --- |
| IV-05 | Encrypted swap depends on the user selecting swap; no static configuration pins the choice | INS-24, including crypttab and absence of `resume=` |
| IV-06 | Dual boot is configured but unexecuted | INS-34 |
| IV-07 | Locale, keyboard, timezone, hostname, and log preservation are fixture-only | INS-15, INS-16, INS-17, INS-28, INS-33 |
| IV-08 | Debian installer residue removal is fixture-only | INS-27 on a real target |
| IV-09 | Failure recovery paths are untested | INS-29 through INS-31 |

### P3

| ID | Issue | Status |
| --- | --- | --- |
| IV-10 | Snapper subvolume warning compared `st_dev` and always fired for a correct layout | Fixed in this pass; INS-26 verifies at runtime |
| IV-11 | `live-boot-initramfs-tools` remains installed after `live-boot` is removed | Debian's hook exits early when `/bin/live-boot` is absent; the target initramfs is the real proof and is covered by INS-02 and INS-21 |

## What was changed in this pass

- `config/includes.chroot/usr/lib/fluorineos/snapper-init`: subvolume-boundary
  detection now compares Btrfs subvolume IDs instead of `st_dev`, and cannot
  emit the false warning when the IDs are unavailable.
- `tests/validation/phase4-test.sh`: asserts the new detection method and the
  absence of the device-number comparison.
- This document: issue-by-issue verification, runtime matrix, and P0/P1 list.

Nothing was built, installed, or booted. Every P0/P1 row above remains open
until its named test is executed and recorded.
