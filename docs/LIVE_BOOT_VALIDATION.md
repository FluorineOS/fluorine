# Live ISO boot validation

This document is the execution sheet for one live-medium boot pass. It covers
the bootloader, kernel and initramfs, desktop session, hardware, live
environment, and failure behaviour. Every test below is labelled with the
configuration it verifies, so a failure points at a file rather than at "the
ISO".

Nothing in this document was executed while it was written: no ISO was built,
no VM was booted, and no host was changed. The static companion is
`tests/validation/live-boot-config-test.sh`, which proves the shipped
configuration still matches these expectations. `TEST_PLAN.md` remains the
canonical runtime plan; this sheet expands the ISO, GRUB, LIVE, DM, HYPR, AUD,
NET, and SND areas into concrete live-boot steps and uses its own ID space so a
result can be recorded without colliding with an existing plan ID.

## How to use this sheet

1. Build one ISO from a known commit. Record the commit, `build-info.txt`, and
   the ISO checksum in the evidence directory.
2. Run the static suite before booting:

   ```sh
   bash tests/validation/live-boot-config-test.sh
   ```

3. Boot the ISO in the environment named under Preconditions. Record whether
   the boot was UEFI or legacy, and whether acceleration was available.
4. Run the read-only collector on the live desktop. It writes one directory of
   evidence and changes nothing:

   ```sh
   bash scripts/validation/live-boot-evidence.sh \
     --output /var/tmp/lbv-<run-id> --label "UEFI, KVM, <gpu>"
   ```

5. Execute each step, then replace the `TBD` in Actual result and Pass/Fail.
   Record a machine-readable result with the existing ledger:

   ```sh
   scripts/validation/record-result.sh --test-id LBA-03 --result PASS \
     --environment "UEFI, KVM, QEMU q35, virtio-vga" \
     --evidence /var/tmp/lbv-<run-id>/session.txt
   ```

   `PASS` and `FAIL` require evidence outside the repository; `BLOCKED` and
   `SKIP` require a note.

Severity meanings:

| Severity | Consequence |
| --- | --- |
| Critical | The medium does not reach a usable live desktop, or reaches it in an unsafe state |
| High | A primary path is broken: session start, installer launch, login, storage, network setup |
| Medium | A subsystem is degraded or a documented behaviour is wrong, with a workaround |
| Low | Cosmetic, informational, or hardware-specific with no blocked workflow |

Status values are `PASS`, `FAIL`, `BLOCKED`, and `SKIP`, matching
`scripts/validation/record-result.sh`.

## A. Bootloader

Configuration under test: `config/bootloaders/grub-pc/grub.cfg`,
`config.cfg`, `theme.cfg`, `live-theme/theme.txt`, and the live-build flags in
`auto/config`.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LBA-01 | UEFI firmware accepts the boot entry | UEFI firmware, Secure Boot disabled, USB or virtual CD | Power on, open the firmware boot menu, select the medium; note the entry label | Firmware lists a removable/EFI entry and starts GRUB without an error screen | TBD | TBD | Critical | Firmware boot-menu photo, `serial.log`, `gate.txt` from `qemu-boot-gate.sh --mode firmware` |
| LBA-02 | GRUB menu is visible and branded | GRUB reached | Observe the menu for at least one countdown | Menu is readable at 800x600, titled FluorineOS, lime highlight `#b4f03a`, muted items `#6e7681` | TBD | TBD | Medium | Photo of the menu, `theme.txt` values |
| LBA-03 | Default entry boots the live system without input | GRUB menu shown | Do not touch the keyboard; let the countdown expire | Default entry (index 0) boots the live kernel and initrd; no manual selection needed | TBD | TBD | Critical | `serial.log`, `boot.txt` from the collector |
| LBA-04 | Live entry is the documented default | GRUB menu shown | Press `e` on the highlighted entry and read the `linux` line | Line contains `boot=live`, `components`, `quiet splash`, `nvidia_drm.modeset=1`, `nvidia_drm.fbdev=1`, and `WLR_RENDERER_ALLOW_SOFTWARE=1` | TBD | TBD | High | Photo of the edited entry, `/proc/cmdline` |
| LBA-05 | Safe Graphics entry exists and changes rendering | GRUB menu shown | Select "FluorineOS (Safe Graphics / VM Software Render)" | Entry boots; `WLR_RENDERER_ALLOW_SOFTWARE=1` is present twice in the command line; session starts without a hardware GL requirement | TBD | TBD | High | `/proc/cmdline`, `graphics.txt`, `journalctl -b` renderer lines |
| LBA-06 | Timeout behaviour is bounded | GRUB menu shown | Watch the countdown; repeat once pressing an arrow key | Menu boots the default at the configured timeout without input; a key press stops the countdown while the menu is open; menu never waits forever | TBD | TBD | Medium | Video or photo sequence, observed timeout in seconds |
| LBA-07 | Utilities submenu matches the medium | GRUB menu shown | Open "Utilities..." and inspect every entry | "UEFI Firmware Settings" is present on EFI; memory test and checksum verification are present only when their build flags are enabled; no entry fails when selected | TBD | TBD | Low | Photo of the submenu, `config/bootloaders/grub-pc/grub.cfg` |
| LBA-08 | No stale installer boot entries | GRUB menu shown | Inspect the top level and every submenu | No "Start installer", "Graphical install", or "Text install" entry exists; the installer is reachable only from the live session | TBD | TBD | High | Photos of all menus |
| LBA-09 | Single kernel and initrd are offered | GRUB menu shown | Compare the menu's kernel/initrd names with `/live/` on the mounted ISO | Exactly one live kernel and one live initrd, matching the menu; no recovery or alternate-kernel entry is claimed | TBD | TBD | Medium | `ls -l /run/live/medium/live` or mounted ISO listing, menu photo |
| LBA-10 | Legacy/CSM behaviour is understood | Firmware set to legacy/CSM only | Boot the same medium with UEFI disabled | Behaviour is recorded: either no bootable device, or GRUB starts; there is no claim of a BIOS boot path that was never tested | TBD | TBD | Medium | Firmware message photo, `docs/KNOWN_ISSUES.md` reference |
| LBA-11 | Secure Boot refusal is clean | UEFI firmware with Secure Boot enabled | Attempt to boot the medium | Firmware refuses the unsigned chain before any FluorineOS code runs, with no partial boot or installed-system mismatch | TBD | TBD | High | Firmware error photo, `docs/INSTALL.md` Secure Boot section |
| LBA-12 | Recovery options are intentionally absent | GRUB menu shown | Inspect every menu and submenu for a recovery or rescue entry | No recovery shell or rescue entry is offered; the documented recovery path is the Safe Graphics entry plus the tty1 shell, and a failed boot is diagnosed from the serial/console log | TBD | TBD | Medium | Menu photos, `docs/TROUBLESHOOTING.md` recovery section |

## B. Kernel and initialization

Configuration under test: `auto/config` boot parameters, `base.list.chroot`,
`installer.list.chroot`, `0400-live-calamares-polkit.hook.chroot`, and the
Calamares `packages.conf` live-package removal.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LBB-01 | Kernel starts without a panic | GRUB default entry selected | Watch serial console or `journalctl -b -k` | Kernel banner appears; no `Kernel panic`, no repeated oops, no stuck `A start job is running` beyond the documented wait | TBD | TBD | Critical | `serial.log`, `journal.txt` from the collector |
| LBB-02 | Initramfs finds the live medium | Kernel started | Watch initramfs output; check `/run/live/medium` | live-boot locates the medium and mounts the ISO without "Unable to find a medium containing a live file system" | TBD | TBD | Critical | `serial.log`, `boot.txt` |
| LBB-03 | Live root mounts from squashfs | Initramfs completed | Inspect `mount`, `findmnt /`, and `dmesg` for squashfs | Root is an overlay whose lower layer is the ISO's `live/filesystem.squashfs`; no squashfs read error | TBD | TBD | Critical | `boot.txt` (`findmnt`, `mount`), `journalctl -b` squashfs lines |
| LBB-04 | live-config applies the live identity | Live system running | Run `hostname`, `id`, `cat /etc/hostname`, `systemctl status live-config` | Hostname is `fluorine`, the live user exists, and live-config completed without a failed unit | TBD | TBD | High | `boot.txt`, `systemd.txt` |
| LBB-05 | Multi-user and graphical targets are reached | Live system running | `systemctl is-system-running`, `systemctl get-default`, `systemctl list-jobs` | System is `running` or `degraded` for a named reason, no stuck jobs; the graphical session is active | TBD | TBD | High | `systemd.txt` |
| LBB-06 | No unexpected failed units | Live desktop up | `systemctl --failed --no-legend` | Empty list, or only units documented in `docs/KNOWN_ISSUES.md` | TBD | TBD | High | `systemd.txt` |
| LBB-07 | Boot parameters reached userspace | Live system running | `cat /proc/cmdline` | Contains `boot=live`, `components`, `quiet`, `splash`, `nvidia_drm.modeset=1`, `nvidia_drm.fbdev=1`, `systemd.setenv=WLR_RENDERER_ALLOW_SOFTWARE=1`; no `persistence` | TBD | TBD | Medium | `boot.txt` |
| LBB-08 | zram swap is configured and active | Live system running | `zramctl`, `swapon --show`, `cat /etc/default/zramswap` | At least one zram device is active with zstd, sized near 50 percent of RAM; swap is on | TBD | TBD | Medium | `boot.txt` |
| LBB-09 | Firmware and microcode load cleanly | Live system running | Read `firmware.txt` or `journalctl -b -k`; filter for `firmware`, `microcode`, and `failed to load` | No missing-firmware failure for the machine's GPU, Wi-Fi, or audio device; early microcode is applied when the CPU needs it | TBD | TBD | Medium | `firmware.txt`, `journalctl -b -k` |
| LBB-10 | Clock and timezone are sane | Live system running | `timedatectl` | Time is within a few minutes of real time; NTP state is recorded; no year-1970 timestamps in the journal | TBD | TBD | Low | `boot.txt` (`timedatectl`) |
| LBB-11 | No persistence state is claimed | Live system running | `lsblk -f`, `cat /proc/cmdline`, `findmnt -t overlay` | No persistence partition or `persistence` parameter is present; the overlay is RAM-backed | TBD | TBD | High | `storage.txt`, `boot.txt` |

## C. Desktop

Configuration under test: `zzz-flr-live-session.sh`, the greetd drop-in,
`greetd/config.toml`, `start-hyprland`, the shipped `hyprland.lua` from
`fluorine-desktop`, and the desktop package contents.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LBC-01 | tty1 autologin starts the session | Live medium booted, no input | Observe tty1; run `who`, `tty`, `loginctl` | The live user is logged in on tty1 without a password and the graphical session starts from that login | TBD | TBD | Critical | `session.txt`, tty1 photo |
| LBC-02 | greetd does not compete for tty1 | Live desktop up | `systemctl status greetd`, `cat /etc/systemd/system/greetd.service.d/live-session.conf` | greetd is inactive/skipped because `/run/live` exists; no second greeter or password prompt appears | TBD | TBD | High | `systemd.txt`, drop-in content |
| LBC-03 | Hyprland starts through the wrapper | Live desktop up | `pgrep -a Hyprland`, `pgrep -a start-hyprland`, `hyprctl version` | Hyprland is running under `start-hyprland`, on the Wayland session, and `hyprctl` answers | TBD | TBD | Critical | `session.txt`, `hyprctl version` output |
| LBC-04 | Compositor uses the Lua configuration and design tokens | Live desktop up | `hyprctl getoption general:border_size`, `decoration:rounding`, `decoration:shadow:enabled`, `decoration:active_opacity` | Border 2, rounding 0, shadow disabled, opacity 1.0, inactive border `rgba(1c2229ff)` | TBD | TBD | High | `hyprctl` output, screenshot of two windows |
| LBC-05 | Waybar runs and reflects state | Live desktop up | `pgrep -a waybar`, inspect the bar | One Waybar instance; network shows `OFFLINE` with a tooltip when no link exists; no blank or crashing module | TBD | TBD | High | Bar screenshot, `session.txt` |
| LBC-06 | Notification daemon and first-login hint | Fresh live boot | Open a test notification; hover the first-login hint | SwayNC owns `org.freedesktop.Notifications`; the first-login hint names the installer and keybindings and is shown once per boot | TBD | TBD | Medium | Screenshot, `notify-send` output, `session.txt` |
| LBC-07 | Wallpaper is restored | Fresh live boot | Inspect the background; `pgrep -a swaybg` | The default artwork is displayed at native resolution with no black fallback or stretched image | TBD | TBD | Low | Desktop screenshot, `swaybg` command line |
| LBC-08 | Terminal launches from the keybinding | Live desktop up | Press `SUPER + Return` | Kitty opens focused; a shell prompt appears; closing it returns focus to the previous window | TBD | TBD | High | Screenshot, `session.txt` |
| LBC-09 | Launcher opens and finds applications | Live desktop up | Press `SUPER + D`, type `kitty`, press Return; repeat typing `Install` | Fuzzel opens and lists applications; both `kitty` and "Install FluorineOS" are discoverable | TBD | TBD | High | Launcher screenshot |
| LBC-10 | Idle, lock, and clipboard utilities are present | Live desktop up | `pgrep -a hypridle`, `pgrep -a kanshi`, `pgrep -a wl-paste`, `pgrep -a hyprlock` (expected absent until idle) | hypridle, kanshi, and the clipboard watcher run; hyprlock is launched by hypridle after the configured idle timeout | TBD | TBD | Medium | `session.txt`, lock-screen screenshot |
| LBC-11 | Screenshot and region tools work | Live desktop up | Run the configured screenshot binding; select a region | grim/slurp write an image; no permission or portal error | TBD | TBD | Low | Saved image, `journalctl --user -b` excerpt |
| LBC-12 | Installed-system differences are absent on the live medium | Live desktop up | `ls /run/live`, `test -f /etc/sudoers.d/99-fluorine-live-installer`, check the installer entry | Live shims and the installer entry are present; no installed-system greeter flow appears | TBD | TBD | High | `session.txt`, file listing |
| LBC-13 | No unexpected desktop shortcut | Live desktop up | Inspect `~/Desktop` and `/etc/skel/Desktop` | No `install-fluorineos.desktop` shortcut is present; the launcher and system menu are the only installer paths | TBD | TBD | Low | `ls` output, screenshot |

## D. Hardware

Configuration under test: `hardware.list.chroot`, `hyprland.list.chroot`, the
kernel command line, and `0300-zram.hook.chroot`.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LBD-01 | Graphics stack initializes | Live desktop up | `glxinfo -B`, `hyprctl systeminfo`; read `graphics.txt` for the DRM driver and renderer lines | A hardware or software renderer is selected deliberately; desktop renders without corruption; the renderer is recorded | TBD | TBD | Critical | `graphics.txt`, screenshot |
| LBD-02 | Display resolution and layout are applied | Live desktop up, at least one output | `hyprctl monitors`, `kanshi` status | Every connected output has a resolution and scale; the internal panel and external monitor are laid out without overlap | TBD | TBD | High | `hyprctl monitors`, screenshot |
| LBD-03 | Keyboard layout is applied | Live desktop up | Type every key row; check the layout in the bar or `hyprctl devices` | Characters match the selected layout; modifier and function keys work; no stuck modifier after the session starts | TBD | TBD | High | Photo of `showkey`/layout test, `input.txt` |
| LBD-04 | Pointer and touchpad work | Live desktop up | Move, click, scroll; tap and two-finger scroll on a touchpad | Pointer moves, buttons map correctly, scroll works, tap-to-click behaves as configured | TBD | TBD | High | `input.txt`, short video |
| LBD-05 | USB hotplug and removable media | Live desktop up, USB stick | Insert the stick; open Thunar; mount and unmount it | Device appears in Thunar and mounts through udisks2 without root; eject leaves no busy mount | TBD | TBD | Medium | `storage.txt` before/after, Thunar screenshot |
| LBD-06 | Audio output and input | Live desktop up, speakers and microphone | Play a test tone; record and play back; press volume keys | PipeWire has a default sink and source; sound is audible; volume keys change the level; no fallback to a dummy device | TBD | TBD | High | `audio.txt`, `wpctl status`, screenshot |
| LBD-07 | Bluetooth adapter and radio | Live desktop up, adapter present | `rfkill list`, `bluetoothctl show`; scan for one device | Adapter is present, radio unblocked, scanning returns at least one device; no adapter means a documented SKIP | TBD | TBD | Medium | `bluetooth.txt` |
| LBD-08 | Network adapters are recognized | Live desktop up | `nmcli device status`, `ip -br link` | Every wired and wireless interface is listed; Wi-Fi scan works when a radio is present; no interface is stuck `unmanaged` without a reason | TBD | TBD | High | `network.txt`, `nmcli device wifi list` |
| LBD-09 | Network connection works when configured | Live desktop up, known network | Connect to wired or Wi-Fi; load a page or resolve a name | The connection reaches `connected`, DNS resolves, and the bar leaves `OFFLINE` | TBD | TBD | High | `network.txt`, `nmcli connection show --active` |
| LBD-10 | Power, battery, and backlight | Laptop | Check the bar battery row; change brightness; suspend and resume once | Battery percentage and AC state match the hardware; brightness changes; resume restores the session | TBD | TBD | Medium | `power.txt`, photos before/after |
| LBD-11 | Webcam and video capture | Live desktop up, webcam present | `v4l2-ctl --list-devices`; capture one frame | Device is listed and capture succeeds; absent hardware is a documented SKIP | TBD | TBD | Low | `v4l2-ctl` output, captured frame |
| LBD-12 | Unsupported or absent hardware degrades clearly | VM or machine with no Wi-Fi/Bluetooth | Inspect the bar and `flr-doctor` output | Missing hardware produces explanatory text or a disabled control, not a crash, empty value, or repeated error loop | TBD | TBD | Medium | Screenshot, `flr-doctor` output |

## E. Live environment

Configuration under test: `live-config`, the live sudoers rule, the installer
entry, `installer-cleanup`, `packages.conf`, and `docs/LIVE.md`.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LBE-01 | Default live user and groups | Live desktop up | `id`, `getent passwd user`, `groups` | User `user` exists with the documented groups (sudo, audio, video, input, network, bluetooth as applicable); no root login is offered | TBD | TBD | High | `permissions.txt` |
| LBE-02 | Login requires no password, sudo is not blanket-passwordless | Live desktop up | `sudo -k; sudo id` (cancel the prompt); then `sudo -k; sudo /usr/bin/calamares --version` | Interactive login needs no password; arbitrary `sudo` is not granted without authentication; only `/usr/bin/calamares` has NOPASSWD | TBD | TBD | Critical | `permissions.txt`, terminal transcript |
| LBE-03 | Live sudoers rule is exactly scoped | Live desktop up | `cat /etc/sudoers.d/99-fluorine-live-installer`; try `sudo -n /usr/bin/env id` | Rule names only `/usr/bin/calamares`, mode 0440, and env_keep for the three Wayland variables; `sudo -n /usr/bin/env` is refused | TBD | TBD | Critical | File content, command output |
| LBE-04 | Installer launches from the launcher | Live desktop up | `SUPER + D`, choose "Install FluorineOS" | Calamares opens with no password prompt and the Wayland window is visible | TBD | TBD | High | Screenshot, `journalctl -b` calamares lines |
| LBE-05 | Installer launches from the system menu | Live desktop up | `SUPER + Escape`, choose "Install FluorineOS" | Same Calamares instance opens; no duplicate installer process is left behind | TBD | TBD | High | Screenshot, `pgrep -a calamares` |
| LBE-06 | Installer entry is discoverable | Live desktop up | Search the launcher for "Install" | Exactly one installer entry, named "Install FluorineOS", with the FluorineOS description | TBD | TBD | Medium | Launcher screenshot, `.desktop` content |
| LBE-07 | Persistence expectations hold | Live desktop up | Create a file in `$HOME`, change a setting, reboot the medium, inspect again | The file and setting are gone; `/home` is recreated; the first-login hint reappears | TBD | TBD | High | Before/after listing, reboot evidence |
| LBE-08 | Live-only material is removed after install | Installer completed in a test VM | Boot the target; check the sudo rule, launcher entry, live profile, greetd drop-in, Calamares tree | All live-only paths are absent; the installed system reaches its normal greeter | TBD | TBD | Critical | `installer-cleanup` log, target file listings |
| LBE-09 | Firewall policy is active | Live desktop up | `sudo ufw status verbose` (or read the recorded policy after authentication) | Default deny incoming, allow outgoing, mDNS 5353/udp allowed; no other inbound port opened | TBD | TBD | High | `security.txt`, `ufw status` output |
| LBE-10 | Shutdown and reboot are clean | Live desktop up | Reboot once, then power off from the bar/menu | Both complete without a hung job; the medium unmounts and the firmware returns; no dirty-overlay warning on the next boot | TBD | TBD | High | Shutdown log excerpt, second boot serial log |
| LBE-11 | Installer completes offline | Test VM with the network physically disconnected | Run the full install with no link | Install completes from the squashfs; no network error; the target boots | TBD | TBD | Critical | Calamares log, target boot log |

## F. Failure scenarios

These tests deliberately break one input on a test medium or a live session.
They are destructive only to the disposable live overlay or to a test VM. A
production medium must not be used.

| Test ID | Test name | Preconditions | Procedure | Expected result | Actual result | Pass/Fail | Severity if failed | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| LBF-01 | A missing desktop package degrades, does not hang | Test ISO built without `waybar` (test build only) | Boot to the desktop, inspect the session | Hyprland still starts; the bar is absent; the failure is visible in the journal; the rest of the session is usable | TBD | TBD | High | `systemd.txt`, screenshot, variant build info |
| LBF-02 | A failed service is reported, not fatal | Live desktop up | `systemctl --user stop waybar`; then stop a system unit with `sudo systemctl stop NetworkManager` | The session keeps running; `systemctl --failed` and `flr-doctor` name the failure; no login loop or black screen | TBD | TBD | High | `systemd.txt`, `flr-doctor` output |
| LBF-03 | A wrong boot parameter fails predictably | Test medium, console access | At GRUB press `e`, add `nomodeset` (or remove `components`) and boot | The failure mode is specific and documented: either a working software-rendered session or a clear initramfs/kernel error, never a silent hang | TBD | TBD | High | Photo of the edited entry, `serial.log` |
| LBF-04 | Missing session configuration is diagnosable | Live desktop up | Move `~/.config/hypr/hyprland.lua` aside; restart the session from tty1 | `start-hyprland` exits with an error written to the journal/tty; tty1 remains usable for recovery | TBD | TBD | High | Terminal transcript, `journalctl --user -b` |
| LBF-05 | Unsupported graphics falls back | VM without VirGL 3D or a GPU without a working driver | Boot the default entry, then the Safe Graphics entry | Default either works or fails visibly; Safe Graphics starts a software-rendered desktop | TBD | TBD | High | Both `serial.log` files, `graphics.txt` |
| LBF-06 | Broken session startup does not trap the user | Live medium, console access | Make `start-hyprland` fail (for example a bad Lua file); log in on tty1 | The shell returns after the failure; the user can edit the file and retry; greetd does not seize tty1 | TBD | TBD | High | tty1 transcript |
| LBF-07 | Corrupt or truncated medium is rejected clearly | Test copy with a truncated ISO or wrong checksum | Boot the copy; compare with the published sidecar | Boot fails with a checksum/squashfs error and a readable message; no half-started desktop | TBD | TBD | High | `serial.log`, `sha256sum -c` output |
| LBF-08 | Overlay exhaustion does not corrupt the session | VM with minimal RAM, live desktop up | Fill the overlay with a large temporary file; continue working | Writes fail with `No space left on device`; the running session survives; reboot restores a clean medium | TBD | TBD | Medium | `df -h /`, terminal transcript |
| LBF-09 | Missing firmware is explained | Machine whose Wi-Fi/GPU needs absent firmware | Inspect `dmesg`, the bar, and `flr-doctor` | Missing firmware is named in the log and surfaced as a limitation; the rest of the desktop works | TBD | TBD | Medium | `firmware.txt`, `flr-doctor` output |

## Evidence collection

`scripts/validation/live-boot-evidence.sh` writes one directory containing:

| File | Contents |
| --- | --- |
| `summary.txt` | Key=value facts: live medium detected, user, kernel, hostname, system state, failed-unit count |
| `boot.txt` | `/proc/cmdline`, `findmnt`, `mount`, `swapon`, `zramctl`, `timedatectl`, `lsblk -f` |
| `systemd.txt` | `systemctl --failed`, `is-system-running`, `get-default`, greetd/live-config status, journal error lines |
| `session.txt` | Login records, tty, session environment, Hyprland/Waybar/hypridle/kanshi process list |
| `graphics.txt` | PCI display devices, kernel DRM lines, `hyprctl monitors`/`systeminfo` when available |
| `input.txt` | Input devices, keyboard layout, `hyprctl devices` |
| `audio.txt` | PipeWire/WirePlumber status, sinks and sources, ALSA cards |
| `network.txt` | `nmcli device status`, links and addresses, routes, DNS |
| `bluetooth.txt` | `rfkill`, `bluetoothctl show` when present |
| `storage.txt` | Block devices, filesystems, removable mounts |
| `permissions.txt` | User, groups, sudoers rule listing, file modes |
| `packages.txt` | FluorineOS package versions and the key live packages |
| `firmware.txt` | Microcode and firmware load messages |

The collector never installs, removes, mounts, or writes outside the directory
given with `--output`, and it never uses `sudo`. Commands that are unavailable
are recorded as `absent` rather than treated as failures, so one run works on a
VM and on physical hardware.

## Known limits of this framework

- It validates the live medium only. Installed-system behaviour is covered by
  `TEST_PLAN.md` sections B and C.
- BIOS boot is recorded, not claimed. The build enables `grub-efi` only; a
  legacy result is evidence for the documentation, not a release promise.
- Failure tests use test media or a disposable overlay. Running them against a
  release ISO invalidates that medium.
- The static suite proves the configuration matches the matrix; it does not
  prove any boot result.
