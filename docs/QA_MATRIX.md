# Quality assurance matrix

This is the coverage view of `TEST_PLAN.md`. The test plan remains the canonical
source for procedures and IDs; this document answers three questions the plan
alone does not: which release gate a test belongs to, what is still unverified,
and what a result must carry to count.

`TEST_PLAN.md` section 30 onward was written for this matrix: hardware graphics
and input, session and service health, security assurance, the application
inventory, and the regression floor. Everything below indexes all 153 tests.

Nothing in this document has been executed. Every test is `NOT TESTED`, and the
matrix says so rather than implying coverage that does not exist.

## Status values

| Status | Meaning |
| --- | --- |
| NOT TESTED | Default. No run recorded for this artifact. |
| PASS | Executed in the stated environment, evidence stored, every pass criterion met. |
| FAIL | Executed, at least one pass criterion failed, evidence stored. |
| BLOCKED | Cannot be executed. The reason and the missing prerequisite are recorded. |
| NOT APPLICABLE | The build or hardware cannot exercise the test. Record why. |

The result ledger uses `SKIP` for both `NOT APPLICABLE` and a deliberate skip;
`scripts/validation/record-result.sh --result skip` is the mechanism. Do not
record a test as `NOT APPLICABLE` because it is inconvenient: hardware tests are
`BLOCKED` without the hardware, not `N/A`.

## Priority

| Priority | Definition | Count in matrix |
| --- | --- | --- |
| Release-blocking | Listed in the release gate (section 35). FAIL or BLOCKED stops the release. | 42 |
| Critical | Data loss, boot, privilege, or release integrity, outside the named gates. | see severity column |
| High | A documented feature is broken or unsafe; blocks subsystem sign-off. | see severity column |
| Routine | Every remaining behavioural test. Failures may ship with a recorded exception. | see severity column |
| Optional compatibility | Hardware and third-party paths: graphics vendors, printers, `vdirsyncer`-style integrations. A missing platform is recorded, not assumed. | D-prefixed rows |

By severity the matrix holds 39 Critical, 72 High, 37 Medium, and 5 Low tests.

Severity in the matrix is the plan's severity, not the priority. A test can be
severity High and still be routine for release purposes if its gate does not list
it; the gate is the authority for blocking decisions.

## Release-blocking checklist

Tick each row only with the evidence named in the plan. A blocked gate test means
the release does not happen, regardless of how many routine tests pass.

- [ ] ISO-01 checksum matches every published digest.
- [ ] ISO-02 metadata, volume label, and El Torito entry are correct.
- [ ] ISO-03 firmware handoff: `gate.txt` shows the boot entry started.
- [ ] ISO-04 headless live boot reaches `graphical.target`.
- [ ] ISO-05 interactive live desktop starts.
- [ ] VER-01 every version source agrees with `VERSION`.
- [ ] GRUB-01 live menu and theme render.
- [ ] DM-01 greetd owns vt7 with no getty conflict.
- [ ] DM-03 valid authentication succeeds and invalid fails.
- [ ] HYPR-01 Hyprland loads with no configuration error.
- [ ] AUD-01 PipeWire and WirePlumber active.
- [ ] NET-01 wired networking and DNS resolve.
- [ ] LIVE-03 firewall denies inbound except mDNS.
- [ ] IDLE-02 the session locks after ten minutes.
- [ ] IDLE-04 lock screen authenticates and refuses a wrong password.
- [ ] APT-01 through APT-04 archive, metadata, and payload integrity.
- [ ] CAL-02 six-step sequence and password policy.
- [ ] CAL-03 fully offline installation completes.
- [ ] CAL-04 live-only files are removed from the target.
- [ ] CAL-06 module sequence and configuration ownership.
- [ ] CAL-07 installer log preserved under `/var/log/fluorineos-install`.
- [ ] PART-01 automatic layout produces the documented subvolumes.
- [ ] PART-03 installed `fstab` is correct.
- [ ] BTRFS-01, BTRFS-02 subvolumes and snapshot isolation.
- [ ] SNAP-00 the installer created the root snapshot configuration.
- [ ] LUKS-01, LUKS-02, LUKS-04 encryption, unlock, and key hygiene.
- [ ] BOOT-01 ESP and firmware entry on the installed system.
- [ ] FIRST-01 first boot reaches the greeter and login works.
- [ ] FIRST-04 no live-only state survives installation.
- [ ] SNAP-03 rollback and recovery works.
- [ ] REC-04 offline root rollback from the live medium.
- [ ] SVC-01 no failed units after boot, live and installed.
- [ ] SVC-03 cupsd stays inactive until the first print.
- [ ] SEC-01 locked root, password-required sudo, no live rule left behind.
- [ ] SEC-03 installer runs unprivileged and leaves no root password.
- [ ] APP-02 the installed inventory matches the live one.
- [ ] REG-01 the static suites pass on the tagged commit.
- [ ] REG-04 no undocumented live-to-installed divergence.

## Regression checklist

- [ ] REG-01 `bash tests/run-all.sh` on the exact commit that will be tagged; record
      commit, suite count, check count, and every `WARN`.
- [ ] REG-02 the six previously fixed defects: keyboard layout in `flr-config`,
      `flr-mode` opacity, `flr-config`/`hypridle` ordering, the `debian/install`
      glob, `/etc/hosts` resolution, and the release-note Secure Boot claim.
- [ ] REG-03 dependency simulation shows no base-package removal and no
      unresolvable dependency.
- [ ] REG-04 live-to-target diff matches `docs/INSTALLER.md`.
- [ ] UPG-01 dry-run upgrade summary is sane on the previous release.
- [ ] UPG-02 in-place upgrade creates the pre-update snapshot and completes.
- [ ] Prior release's known fixes listed in the release notes are re-read against
      this build; a fix that silently regressed is a FAIL here even if its own
      subsystem test passes.

## Hardware compatibility checklist

Record the platform on every row: GPU vendor and model, Wi-Fi and Bluetooth chip,
panel resolution and scale, laptop or desktop, firmware mode.

- [ ] GRAPH-01 Intel graphics, firmware, and decode.
- [ ] GRAPH-02 AMD graphics, firmware, and decode.
- [ ] GRAPH-03 NVIDIA through nouveau, including the Safe Graphics fallback.
- [ ] GRAPH-04 hybrid graphics enumeration and offload.
- [ ] INPUT-01 touchpad options and gestures.
- [ ] INPUT-02 exFAT and ext4 removable media, USB hotplug.
- [ ] INPUT-03 suspend and resume, lock on wake.
- [ ] MON-01 hotplug applies the kanshi profile.
- [ ] MON-03 fractional scaling at 125 percent and 150 percent.
- [ ] NET-02 Wi-Fi scan and connect; NET-03 radio states.
- [ ] BT-01 through BT-03 adapter, manager, pair, and state.
- [ ] BRT-01 brightness keys; BRT-02 no-backlight behaviour.
- [ ] AUD-01 through AUD-03 output, keys, microphone.
- [ ] IDLE-03 battery-only suspend after twenty minutes.
- [ ] E4-only rows are `BLOCKED`, never `PASS`, in a VM run.

## Installer validation checklist

- [ ] CAL-01 branding, links, and version on the welcome page.
- [ ] CAL-02 the six steps, and the 8-character minimum with no character class.
- [ ] CAL-03 offline install; CAL-05 unsuitable-disk refusal.
- [ ] CAL-04 cleanup; CAL-06 module order; CAL-07 log preservation.
- [ ] PART-01 automatic layout; PART-02 manual layout.
- [ ] PART-03 `fstab`; PART-04 swap and ZRAM on the target.
- [ ] BTRFS-01 through BTRFS-03 subvolumes, isolation, mount options.
- [ ] LUKS-01 through LUKS-04, including wrong-passphrase handling.
- [ ] BOOT-01 ESP and NVRAM; BOOT-03 refusal under Secure Boot.
- [ ] FIRST-05 account and groups; FIRST-06 locked root; FIRST-07 no autologin.
- [ ] FIRST-08 hostname resolution; FIRST-09 locale and keyboard survive.
- [ ] REC-06 an interrupted installation leaves no half-configured target.
- [ ] SEC-03 the installer itself is unprivileged.
- [ ] REG-04 live-to-installed parity.

## Coverage against the brief

| Requested area | Tests |
| --- | --- |
| A. Boot configuration, live session, desktop startup, live user, network, applications, cleanup | ISO-01 to ISO-05, GRUB-01 to GRUB-04, LIVE-01 to LIVE-04, HYPR-04, NET-01 to NET-04, APP-01, CAL-04, REG-04 |
| B. Installer startup, workflow, configuration, user creation, locale, storage, encryption, bootloader, Secure Boot, errors, logs, interruption, cleanup | CAL-01 to CAL-07, PART-01 to PART-04, BTRFS-01 to BTRFS-03, LUKS-01 to LUKS-04, BOOT-01 to BOOT-03, FIRST-05 to FIRST-09, REC-06, REG-04 |
| C. First boot, login, permissions, desktop, applications, networking, audio, Bluetooth, display, storage, updates, services | FIRST-01 to FIRST-09, DM-01 to DM-04, HYPR-01 to HYPR-05, WB, LAUNCH, TERM, NOTIF, AUD, NET, BT, BRT, MON, SHOT, CLIP, IDLE, UTIL-01 to UTIL-19, APT, UPG, SNAP, SVC-01 to SVC-03, APP-02, SEC-04 |
| D. Intel, AMD, NVIDIA, hybrid, laptops, desktops, multi-monitor, HiDPI, Wi-Fi, Bluetooth, touchpad, USB, audio, suspend | GRAPH-01 to GRAPH-04, INPUT-01 to INPUT-03, MON-01 to MON-03, NET-02, BT-01 to BT-03, AUD-01 to AUD-03, BRT-01, BRT-02, IDLE-03 |
| E. Permissions, sudo, polkit, services, firewall, boot security, installer security, user separation, privacy | SEC-01 to SEC-05, LIVE-03, SVC-01 to SVC-03, BOOT-03, FIRST-05, FIRST-06, UTIL-05 |
| F. Previously fixed issues, existing configurations, integration, dependency changes, installer parity | REG-01 to REG-04, UPG-01 to UPG-02, CAL-04, FIRST-04, SNAP-03 |

Deliberate omissions: nothing in the brief is untested by design. Two areas are
thin because the implementation is thin: there is no desktop environment choice
(so no test for one), and no printer hardware is assumed (CUPS is covered by
SVC-02, SVC-03, and the driverless path in docs/HARDWARE.md rather than by a
print test).

### Full matrix

Area letters: **A** boot and live environment, **B** installer and storage, **C** installed system and session, **D** hardware, **E** security, **F** regression and release identity.

| Test ID | Area | Test objective | Preconditions | Procedure | Expected result | Severity if failed | Status | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| ISO-01 | A | Verify the published checksum | ISO and its `.sha256` downloaded from the release page. | Run `sha256sum -c FluorineOS-<version>-amd64.iso.sha256`, then `sha256sum` the ISO and compare with the release notes, `README.md`, and the organization profile. [Plan detail](../TEST_PLAN.md#iso-01-verify-the-published-checksum) | The sidecar prints `OK`. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| ISO-02 | A | Inspect ISO metadata and boot records | `xorriso` and `isoinfo` installed on the inspection host. | Run `xorriso -indev <iso> -pvd_info` and `xorriso -indev <iso> -report_el_torito as_mkisofs`. [Plan detail](../TEST_PLAN.md#iso-02-inspect-iso-metadata-and-boot-records) | Volume label `FLUORINEOS_<version with underscores>`, application `FluorineOS <version>`, publisher containing `https://github.com/FluorineOS`, and one UEFI El Torito entry pointing at ... | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| ISO-03 | A | UEFI firmware handoff | OVMF firmware and a writable `OVMF_VARS` copy available. | Automated: `scripts/qemu-boot-gate.sh --mode firmware` with a 60 second stage timeout. [Plan detail](../TEST_PLAN.md#iso-03-uefi-firmware-handoff) | `BdsDxe: starting Boot<NN>` appears and the GRUB menu is reached. | Critical | NOT TESTED | gate.txt, serial.log, and the QEMU log for that run |
| ISO-04 | A | Headless live boot to graphical target | Same as ISO-03. | Automated: `scripts/qemu-boot-gate.sh --mode live` with a 90 second stage timeout. [Plan detail](../TEST_PLAN.md#iso-04-headless-live-boot-to-graphical-target) | Kernel banner, squashfs mount, `multi-user.target`, then `Reached target graphical.target`. | Critical | NOT TESTED | gate.txt, serial.log, and the QEMU log for that run |
| ISO-05 | A | Interactive live desktop | Graphical QEMU display (or VNC) at 1920x1080. | Boot normally and observe the first 60 seconds. [Plan detail](../TEST_PLAN.md#iso-05-interactive-live-desktop) | The live session reaches Hyprland with Waybar and an `Install FluorineOS` launcher entry, with no greeter prompt. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRUB-01 | A | Verify the live menu and theme | ISO booted to the GRUB menu. | Inspect the rendered menu and both entries. [Plan detail](../TEST_PLAN.md#grub-01-verify-the-live-menu-and-theme) | The FluorineOS theme renders on a black canvas with carbon entry panels. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRUB-02 | A | Safe graphics entry boots software rendering | VM without VirGL 3D acceleration. | Select the safe-graphics entry, then inspect `cat /proc/cmdline` inside the live session. [Plan detail](../TEST_PLAN.md#grub-02-safe-graphics-entry-boots-software-rendering) | The command line contains `systemd.setenv=WLR_RENDERER_ALLOW_SOFTWARE=1` and the session starts. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRUB-03 | A | Plymouth splash covers the boot transition | The `fluorine` Plymouth theme is installed and selected. | Boot and watch from GRUB handoff to the greeter/desktop. [Plan detail](../TEST_PLAN.md#grub-03-plymouth-splash-covers-the-boot-transition) | Black canvas, lime hexagon emblem and progress bar, no boot text on the primary entry. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRUB-04 | A | Installed system GRUB configuration and theme | Completed installation from CAL-01 through CAL-05. | Inspect `/etc/default/grub`, `/boot/grub/grub.cfg`, and `/boot/grub/themes/fluorine/theme.txt`. [Plan detail](../TEST_PLAN.md#grub-04-installed-system-grub-configuration-and-theme) | `quiet splash` on the primary entry only, recovery verbose, theme staged under `/boot`, and the primary entry boots the installed system. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LIVE-01 | A | Live autologin starts the desktop on tty1 | ISO booted normally. | After boot, check `systemctl status greetd`, `tty`, and `echo "$WAYLAND_DISPLAY"` from the live session. [Plan detail](../TEST_PLAN.md#live-01-live-autologin-starts-the-desktop-on-tty1) | Greetd is skipped on live media by its drop-in (`ConditionPathExists=!/run/live`), the live user is on tty1, and `start-hyprland` has replaced the shell. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LIVE-02 | A | ZRAM swap is active with the configured policy | Live session with 4 GB RAM. | Run `zramctl`, `swapon --show`, `cat /etc/default/zramswap`, and `sysctl vm.swappiness`. [Plan detail](../TEST_PLAN.md#live-02-zram-swap-is-active-with-the-configured-policy) | Zram uses zstd at roughly 50 percent of RAM, priority 100, and `vm.swappiness=180`. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LIVE-03 | A | Firewall default policy | Live session. | Run `ufw status verbose`. [Plan detail](../TEST_PLAN.md#live-03-firewall-default-policy) | Status active, default deny incoming, default allow outgoing. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LIVE-04 | A | Installer entry launches without a password | Live session, no installer running. | Open Fuzzel with `SUPER + D` and select `Install FluorineOS`. [Plan detail](../TEST_PLAN.md#live-04-installer-entry-launches-without-a-password) | Both entries show the installer and Calamares opens with no password prompt. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| DM-01 | C | greetd owns vt7 without getty conflict | Installed system booted. | Check `/etc/greetd/config.toml`, `systemctl status greetd`, and `systemctl status getty@tty7`. [Plan detail](../TEST_PLAN.md#dm-01-greetd-owns-vt7-without-getty-conflict) | `vt = 7`, `user = "_greetd"`, greetd active, no getty on tty7, greeter visible and accepting input. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| DM-02 | C | Greeter theme and text | Greeter visible on vt7. | Inspect the screen and the wrapper `/usr/local/bin/fluorineos-greeter`. [Plan detail](../TEST_PLAN.md#dm-02-greeter-theme-and-text) | Tuigreet with clock, greeting `FluorineOS // sign in`, asterisk password input, AMOLED palette from `/etc/vtrgb`, ASCII only. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| DM-03 | C | Valid and invalid authentication | User account created during installation. | Attempt a wrong password twice, then the correct password. [Plan detail](../TEST_PLAN.md#dm-03-valid-and-invalid-authentication) | Wrong password returns to the prompt with an error. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| DM-04 | C | Session exit returns to the greeter | Logged into a working session. | Log out through `flr-ctl`, then reboot and repeat once through `systemctl restart greetd`. [Plan detail](../TEST_PLAN.md#dm-04-session-exit-returns-to-the-greeter) | Greeter returns cleanly each time. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| HYPR-01 | C | Configuration loads without errors | Logged-in session. | Run `hyprctl configerrors` and inspect `journalctl --user -b -u hyprland` (or the compositor log) for option warnings. [Plan detail](../TEST_PLAN.md#hypr-01-configuration-loads-without-errors) | No config errors. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| HYPR-02 | C | Keybinding matrix | At least one terminal and one GUI application installed. | Exercise Return, D, E, S, Q, V, F, C, Shift+S, Shift+N, W, slash, Escape, comma, M, L, arrow keys, H/J/K/semicolon, 1-9, and Shift+1-9. [Plan detail](../TEST_PLAN.md#hypr-02-keybinding-matrix) | Every chord performs its documented action. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| HYPR-03 | C | Window borders, gaps, and floating rules | Two windowed applications. | Focus between windows. [Plan detail](../TEST_PLAN.md#hypr-03-window-borders-gaps-and-floating-rules) | Lime active border and `#1c2229` inactive border at 2 px, 4 px rounding, black shadow, gaps 4 in / 6 out, calculator and File Roller float at their configured sizes. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| HYPR-04 | C | Session autostart set | Fresh login. | Run `pgrep -a` for waybar, swaync, lxpolkit, hypridle, kanshi, wl-paste, and check `hyprctl clients`. [Plan detail](../TEST_PLAN.md#hypr-04-session-autostart-set) | Every autostart entry ran once. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| HYPR-05 | C | Toolkit and scaling environment | A Qt application, an Electron application, and an X11 client available. | Run `env \| grep -E 'QT_QPA\|ELECTRON\|XCURSOR\|HYPRCURSOR'`. [Plan detail](../TEST_PLAN.md#hypr-05-toolkit-and-scaling-environment) | `QT_QPA_PLATFORMTHEME=qt6ct`, `ELECTRON_OZONE_PLATFORM_HINT=auto`, cursor size 24, XWayland with zero scaling. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| WB-01 | C | Bar layout and modules | Logged-in session. | Inspect the bar and `waybar` journal for module load errors. [Plan detail](../TEST_PLAN.md#wb-01-bar-layout-and-modules) | 38 px top bar with workspaces and window title on the left, and clock, mode, SYS, network, Bluetooth, audio, battery, notifications, tray, and power in the status cluster on the right. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| WB-02 | C | Module click actions | NetworkManager, Bluetooth, and PipeWire running. | Left-click network, Bluetooth, audio, SYS, mode, and power. [Plan detail](../TEST_PLAN.md#wb-02-module-click-actions) | Nmtui opens in a floating Kitty window, the Bluetooth manager opens, pavucontrol opens, flr-ctl opens, the mode picker opens, the power profile cycles, and flr-update opens in a terminal. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| WB-03 | C | Scroll and secondary-click behaviour | Audio sink present. | Scroll on the volume module. [Plan detail](../TEST_PLAN.md#wb-03-scroll-and-secondary-click-behaviour) | Volume changes in 5 percent steps, middle-click toggles mute, and right-click toggles the Wi-Fi radio with an OSD confirmation. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| WB-04 | C | Bar theme, icons, and transparency | Session with the Fluorine icon theme installed. | Inspect the bar at 100 percent scale. [Plan detail](../TEST_PLAN.md#wb-04-bar-theme-icons-and-transparency) | `#0a0d10` background, 1.5 px `#1c2229` bottom border, lime underline on the active workspace, all icons resolve from the Fluorine theme, no shadow or alpha. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LAUNCH-01 | C | Fuzzel opens with the shipped theme | Session running. | Press `SUPER + D`. [Plan detail](../TEST_PLAN.md#launch-01-fuzzel-opens-with-the-shipped-theme) | Fuzzel opens with Space Grotesk 11, `Apps > ` prompt, 10 lines, width 40, 24px icons, 2 px border, no rounding or shadow. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LAUNCH-02 | C | Search, icons, and launch | At least three desktop entries installed. | Type partial names for a terminal, a file manager, and a settings app. [Plan detail](../TEST_PLAN.md#launch-02-search-icons-and-launch) | Results filter as typed, each row shows its Fluorine icon, and the selected application starts. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LAUNCH-03 | C | Cancellation and empty input | Session running. | Open Fuzzel, press Escape. [Plan detail](../TEST_PLAN.md#launch-03-cancellation-and-empty-input) | Escape closes without launching. | Low | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| TERM-01 | C | Kitty theme and font | Session running. | Press `SUPER + Return`. [Plan detail](../TEST_PLAN.md#term-01-kitty-theme-and-font) | Kitty opens with `#000000` background, `#e2e8f0` text, lime cursor, moss selection, JetBrains Mono, fully opaque. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| TERM-02 | C | Shell environment and aliases | A login shell for the installed user. | Open a login shell and run `echo "$PATH"`, `type -a flr-doctor`, and `bash -n ~/.bashrc`. [Plan detail](../TEST_PLAN.md#term-02-shell-environment-and-aliases) | `~/.local/bin` precedes system paths, `flr-*` resolve from `/usr/bin`, and the shell files parse without errors. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| TERM-03 | C | Copy, paste, and selection colours | Kitty open with text. | Select text, copy with `Ctrl+Shift+C`, paste into a second Kitty window with `Ctrl+Shift+V`. [Plan detail](../TEST_PLAN.md#term-03-copy-paste-and-selection-colours) | Selection uses `#2a3812` background, paste inserts the exact text, and bracketed paste works for multi-line input. | Low | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NOTIF-01 | C | Notification rendering and severity | Swaync running. | Run `notify-send "Test" "Body"`, then `notify-send -u critical "Critical" "Body"` and `-u low`. [Plan detail](../TEST_PLAN.md#notif-01-notification-rendering-and-severity) | Cards appear on the carbon surface with a 1.5 px hairline and a 3 px severity edge in success/warning/error colours. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NOTIF-02 | C | Do Not Disturb toggling | Session running. | Run `swaync-client -d`, send a notification, then toggle back. [Plan detail](../TEST_PLAN.md#notif-02-do-not-disturb-toggling) | DND suppresses new notifications and the mode switch enables DND. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NOTIF-03 | C | Actions, history, and single daemon | Swaync running. | Send a notification with an action button. [Plan detail](../TEST_PLAN.md#notif-03-actions-history-and-single-daemon) | The action runs, history is listed, and exactly one daemon runs. | Low | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| AUD-01 | C | PipeWire and WirePlumber are active | Installed system with an audio device (or QEMU `intel-hda`). | Run `systemctl --user status pipewire wireplumber` and `wpctl status`. [Plan detail](../TEST_PLAN.md#aud-01-pipewire-and-wireplumber-are-active) | Both units active. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| AUD-02 | C | Volume keys and OSD | Audio sink present. | Press volume up three times, down once, then mute. [Plan detail](../TEST_PLAN.md#aud-02-volume-keys-and-osd) | 5 percent steps, mute toggles, and a transient card reports the state. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| AUD-03 | C | Microphone mute | A capture source present. | Press `XF86AudioMicMute` twice. [Plan detail](../TEST_PLAN.md#aud-03-microphone-mute) | The default source toggles mute and the OSD shows the muted state. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NET-01 | C | Wired networking and DNS | QEMU user networking or a bridged interface. | Run `nmcli device status`, `ip -brief address`, and `getent hosts deb.debian.org`. [Plan detail](../TEST_PLAN.md#net-01-wired-networking-and-dns) | The interface is managed and connected, an address is assigned, DNS resolves. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NET-02 | C | Wi-Fi scan and connect through nmtui | Wi-Fi hardware and a test access point. | Click the Waybar network module (or run `flr-tui nmtui`), scan, join the AP, and reopen the connection editor. [Plan detail](../TEST_PLAN.md#net-02-wi-fi-scan-and-connect-through-nmtui) | A floating Kitty window hosts nmtui. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NET-03 | C | Waybar network states and radio toggle | Wi-Fi and Ethernet available. | Disconnect, connect, and toggle the radio with a right-click on the module. [Plan detail](../TEST_PLAN.md#net-03-waybar-network-states-and-radio-toggle) | `OFFLINE`, `WIFI <essid>`, and `ETH <ifname>` states render correctly. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| NET-04 | C | Reach the project HTTPS endpoints | Network access. | Run `curl -fsS https://fluorineos.github.io/apt-repo/dists/trixie/Release` and open `https://fluorineos.pages.dev`. [Plan detail](../TEST_PLAN.md#net-04-reach-the-project-https-endpoints) | Release downloads with a valid signature path. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BT-01 | C | Service and adapter availability | A machine with a Bluetooth adapter and no soft block. | Confirm the service is disabled and inactive at boot, then open `blueman-manager` and run `bluetoothctl show`. [Plan detail](../TEST_PLAN.md#bt-01-service-and-adapter-availability) | Bluetooth starts through D-Bus only when requested, and the adapter remains user-controllable. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BT-02 | C | flr-bt opens a usable manager | Blueman installed on the first run. | Run `flr-bt` with blueman present, then hide `blueman-manager` from `PATH` and run it again. [Plan detail](../TEST_PLAN.md#bt-02-flr-bt-opens-a-usable-manager) | Blueman-manager opens when available. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BT-03 | C | Pair, connect, and reflect state | A known pairable device (headset or input device). | Pair and connect it, run `bluetoothctl info <address>`, read the Waybar Bluetooth module, then disconnect. [Plan detail](../TEST_PLAN.md#bt-03-pair-connect-and-reflect-state) | Pairing and connection succeed, the module reports `BT <n>` with the device listed, and a headset appears as an audio sink. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BRT-01 | C | Brightness keys and OSD | A backlight device under `/sys/class/backlight`. | Press brightness up and down three times. [Plan detail](../TEST_PLAN.md#brt-01-brightness-keys-and-osd) | 5 percent steps, OSD card reports the new percentage, no error dialog. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BRT-02 | C | Graceful behaviour without a backlight | VM without a backlight device. | Press both brightness keys. [Plan detail](../TEST_PLAN.md#brt-02-graceful-behaviour-without-a-backlight) | The command fails quietly, prints no stack trace, and creates no OSD. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BRT-03 | C | Rapid volume and mic input | Audio device present. | Press volume up/down 20 times quickly, then mute and unmute five times. [Plan detail](../TEST_PLAN.md#brt-03-rapid-volume-and-mic-input) | OSD updates without queueing stale cards. | Low | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| MON-01 | C | Hotplug applies the kanshi profile | One output active. | Connect a second display. [Plan detail](../TEST_PLAN.md#mon-01-hotplug-applies-the-kanshi-profile) | The new output is enabled at preferred mode, auto position, scale 1. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| MON-02 | C | Manual layout with wdisplays | Two outputs. | Run `wdisplays` from the system menu. [Plan detail](../TEST_PLAN.md#mon-02-manual-layout-with-wdisplays) | The window opens floating and the layout changes immediately. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| MON-03 | C | Fractional scaling and XWayland | A display that supports 1.25 or 1.5 scaling. | Apply the documented scale example. [Plan detail](../TEST_PLAN.md#mon-03-fractional-scaling-and-xwayland) | Hyprland scales correctly and XWayland clients stay crisp with zero forced scaling. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SHOT-01 | C | Interactive region capture | Desktop visible. | Press `SUPER + Shift + S`, drag a region, then run `ls -l ~/Pictures/Screenshots` and paste into an image viewer. [Plan detail](../TEST_PLAN.md#shot-01-interactive-region-capture) | `fluorine-<timestamp>.png` written, correct region captured, image on the clipboard. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SHOT-02 | C | Full-screen capture | Desktop visible. | Run `flr-shot --full`. [Plan detail](../TEST_PLAN.md#shot-02-full-screen-capture) | One PNG at full output resolution, copied to the clipboard. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SHOT-03 | C | Cancelled selection | Desktop visible. | Run `flr-shot` and press Escape during selection. [Plan detail](../TEST_PLAN.md#shot-03-cancelled-selection) | No file is created and no partial image is left behind. | Low | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CLIP-01 | C | Text history capture | `wl-paste --watch cliphist store` and `wl-paste -t text --watch clipman store` running. | Copy three distinct strings from different applications, then run `cliphist list`. [Plan detail](../TEST_PLAN.md#clip-01-text-history-capture) | All three entries appear, newest first. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CLIP-02 | C | Pick from history with SUPER + C | At least two history entries. | Press `SUPER + C`, choose an older entry, paste into Kitty. [Plan detail](../TEST_PLAN.md#clip-02-pick-from-history-with-super--c) | The Fuzzel list shows 10 lines with the `Clip > ` prompt and the chosen entry becomes the clipboard content. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CLIP-03 | C | Image history | An image file and an image viewer that copies. | Copy an image, then pick it from `SUPER + C` and paste into an image-capable application. [Plan detail](../TEST_PLAN.md#clip-03-image-history) | The image is stored and restored intact. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CLIP-04 | C | Restore text after source exit and login | Clipboard watchers running. | Copy plain text, close its source, paste elsewhere, log out and back in, then paste again. [Plan detail](../TEST_PLAN.md#clip-04-restore-selection-after-source-exit) | Both pastes match the copied text; clipman does not preserve rich formatting. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| IDLE-01 | C | Display dims after five minutes | Backlight device. | Leave the machine idle for 300 seconds without touching input. [Plan detail](../TEST_PLAN.md#idle-01-display-dims-after-five-minutes) | The backlight drops to 10 percent at 300 seconds and restores the previous level on activity. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| IDLE-02 | C | Session locks after ten minutes | Hypridle running. | Idle for 600 seconds without input. [Plan detail](../TEST_PLAN.md#idle-02-session-locks-after-ten-minutes) | Hyprlock covers the session at 600 seconds. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| IDLE-03 | C | Battery-only suspend after twenty minutes | A machine with a battery, on AC and then on battery. | Idle for 1200 seconds on AC. [Plan detail](../TEST_PLAN.md#idle-03-battery-only-suspend-after-twenty-minutes) | No suspend on AC. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| IDLE-04 | C | Lock screen authentication and failure state | Session locked with hyprlock. | Enter a wrong password twice, then the correct one. [Plan detail](../TEST_PLAN.md#idle-04-lock-screen-authentication-and-failure-state) | Lime ring while authenticating, red ring plus `Authentication failed` on failure, and unlock on success. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BAT-01 | C | Battery-free and non-BAT0 lock screen | VM without a battery and system exposing a battery other than `BAT0`. | Lock the session and run `flr-control` on both. [Plan detail](../TEST_PLAN.md#bat-01-battery-free-and-non-bat0-lock-screen) | No error without a battery; a dynamically discovered battery is reported when present. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| IDLE-05 | C | Present mode disables idle locking | Hypridle running. | Run `flr-mode present`, wait past 600 seconds. [Plan detail](../TEST_PLAN.md#idle-05-present-mode-disables-idle-locking) | Present mode stops hypridle so the screen cannot lock. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-01 | C | flr-box | Rootless Podman and Distrobox installed. | Run `flr-box init debian`, `flr-box enter` (then exit), `flr-box list`, and `flr-box export <binary>`. [Plan detail](../TEST_PLAN.md#util-01-flr-box) | A box is created and recorded as current, `enter` opens a shell, `export` publishes into `~/.local/bin`, and root is refused with exit 1. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-02 | C | flr-bt | Bluetooth adapter present. | Run `flr-bt` with blueman installed, then hide `blueman-manager` from `PATH` (or test on an image without it) and run it again. [Plan detail](../TEST_PLAN.md#util-02-flr-bt) | Blueman-manager opens when available. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-03 | C | flr-config | Session running. | Run `flr-config status`. [Plan detail](../TEST_PLAN.md#util-03-flr-config) | Status prints key/value lines. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-04 | C | flr-ctl | Session running. | Open `flr-ctl` with `SUPER + Escape`. [Plan detail](../TEST_PLAN.md#util-04-flr-ctl) | Every row launches its target application or action. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-05 | C | flr-doctor | Installed system. | Run `flr-doctor`, then `NO_COLOR=1 flr-doctor`. [Plan detail](../TEST_PLAN.md#util-05-flr-doctor) | Sections for OS and boot, desktop components, configuration files, graphics and session, audio and connectivity, system services including failed units, packages and commands, recent errors, and ... | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-06 | C | flr-keys | Session running. | Run `flr-keys`. [Plan detail](../TEST_PLAN.md#util-06-flr-keys) | A searchable list of the live bindings, including `SUPER + L` and `SUPER + ;`. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-07 | C | flr-mode | Session running. | Switch `work`, `focus`, `present`, run `next`, then `status`. [Plan detail](../TEST_PLAN.md#util-07-flr-mode) | Work restores gaps 4/6, 2 px border, Waybar visible, notifications on, hypridle running. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-08 | C | flr-onboard | A user who has never logged in interactively. | Run `flr-onboard` twice. [Plan detail](../TEST_PLAN.md#util-08-flr-onboard) | The sheet appears once, the marker is written, the second run is silent, and the toggle makes it appear again. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-09 | C | flr-osd | Session running. | Run `flr-osd volume up`, `volume down`, `mute`, `mic`, `brightness up`, `brightness down`, and `wifi`. [Plan detail](../TEST_PLAN.md#util-09-flr-osd) | Each action changes the device and shows a transient card. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-10 | C | flr-power | Power-profiles-daemon installed. | Run `flr-power status`, `cycle` three times, and `flr-power waybar` piped through `jq`. [Plan detail](../TEST_PLAN.md#util-10-flr-power) | Status reports the active profile. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-11 | C | flr-settings | Session running. | Open `flr-settings`. [Plan detail](../TEST_PLAN.md#util-11-flr-settings) | Every control delegates to the matching `flr-*` command, changes apply immediately and persist, monitor and service state are read live, and no traceback is printed. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-12 | C | flr-shader | Session running. | Run `flr-shader off`, `night`, `mono`, `cycle`, `restore`, and `status`. [Plan detail](../TEST_PLAN.md#util-12-flr-shader) | The screen shader path changes for night and mono, off clears it, cycle advances in order, restore reapplies the saved value, and the invalid name is rejected. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-13 | C | flr-shot | Session running. | Run `flr-shot --help`, `flr-shot --full`, and an interactive capture. [Plan detail](../TEST_PLAN.md#util-13-flr-shot) | Help is ASCII and exits 0. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-14 | C | flr-snapshot | Btrfs root with a Snapper root configuration. | Run `flr-snapshot create pre-update`, `list`, `rollback 0`, `rollback abc`, and `rollback <valid-id> --yes`. [Plan detail](../TEST_PLAN.md#util-14-flr-snapshot) | Creation prints an id and refreshes GRUB when a generator exists. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-15 | C | flr-store | Session running. | Open `flr-store`. [Plan detail](../TEST_PLAN.md#util-15-flr-store) | Categories and entries render with icons and installed state. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-16 | C | flr-sync | User configuration present. | Run `flr-sync backup`, `status`, `backup --push`, `restore --dry-run`, `restore`, `remote set <url>`, `remote show`, `--version`, and the GUI. [Plan detail](../TEST_PLAN.md#util-16-flr-sync) | Archives are versioned and gzip-compressed, the Git mirror commits and pushes, dry-run lists conflicts without writing, restore asks for confirmation and takes a Btrfs pre-restore snapshot, remotes ... | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-17 | C | flr-tui | Session running. | Run `flr-tui nmtui`. [Plan detail](../TEST_PLAN.md#util-17-flr-tui) | Nmtui opens in a floating sized Kitty window. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-18 | C | flr-update | Installed system on Btrfs. | Run `flr-update --check`. [Plan detail](../TEST_PLAN.md#util-18-flr-update) | `--check` refreshes metadata and lists incoming FluorineOS and security upgrades without installing. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-19 | C | flr-wall | Artwork installed. | Run `flr-wall` (picker), `set <name>`, `next`, `restore`, `status`. [Plan detail](../TEST_PLAN.md#util-19-flr-wall) | The picker lists the shipped set and `~/Pictures/Wallpapers`. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UTIL-20 | C | flr-record | Wayland session with `wf-recorder` and `slurp`. | Use `SUPER + Shift + R`, select a region, record, and press Ctrl+C in Kitty. [Plan detail](../TEST_PLAN.md#util-20-screen-recording) | A playable MP4 is saved under `~/Videos/Recordings`. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| APT-01 | C | Keyring and source definition | `fluorine-keyring` installed. | Inspect `/usr/share/keyrings/fluorineos-archive-keyring.gpg` and `/etc/apt/sources.list.d/fluorineos.sources`. [Plan detail](../TEST_PLAN.md#apt-01-keyring-and-source-definition) | Source uses `https://fluorineos.github.io/apt-repo`, suite `trixie`, component `main`, `Signed-By` pointing at the keyring, and the expected fingerprint. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| APT-02 | C | Metadata refresh over HTTPS | Network access. | Run `apt-get update` and inspect the output for the FluorineOS source. [Plan detail](../TEST_PLAN.md#apt-02-metadata-refresh-over-https) | `InRelease` fetched and verified. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| APT-03 | C | Install the desktop set from the archive | Clean trixie system. | Run `apt-get install --no-install-recommends fluorine-desktop fluorine-artwork fluorine-keyring`. [Plan detail](../TEST_PLAN.md#apt-03-install-the-desktop-set-from-the-archive) | Dependency resolution succeeds, Hyprland `0.55.x` is selected from backports, and no unmet dependency is reported. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| APT-04 | C | Repository metadata and payload integrity | Archive checked out locally. | Run `gpg --verify dists/trixie/InRelease` with the packaged key. [Plan detail](../TEST_PLAN.md#apt-04-repository-metadata-and-payload-integrity) | Both `Release.gpg` and `InRelease` verify. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UPG-01 | C | Dry-run upgrade summary | An installed system with an older `fluorine-*` package set. | Run `flr-update --check`. [Plan detail](../TEST_PLAN.md#upg-01-dry-run-upgrade-summary) | The list shows the pending FluorineOS and security upgrades. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UPG-02 | C | In-place upgrade with a pre-update snapshot | Btrfs root. | Run `flr-update`. [Plan detail](../TEST_PLAN.md#upg-02-in-place-upgrade-with-a-pre-update-snapshot) | Snapshot `pre-update` exists, packages upgrade cleanly, and the session starts with the new configuration. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| UPG-03 | C | Reboot reporting | A kernel or core package upgrade pending. | Run `flr-update`. [Plan detail](../TEST_PLAN.md#upg-03-reboot-reporting) | The pending reboot and requesting packages are reported. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-01 | B | Launch, branding, and links | Live desktop. | Launch `Install FluorineOS`. [Plan detail](../TEST_PLAN.md#cal-01-launch-branding-and-links) | Branding matches the artwork package, version strings are consistent with the build label, and the release-notes link resolves (no 404). | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-02 | B | Six-step sequence and validation | Live desktop. | Walk welcome, locale, keyboard, partition, users, and summary. [Plan detail](../TEST_PLAN.md#cal-02-six-step-sequence-and-validation) | Exactly the six documented steps. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-03 | B | Fully offline installation | Live medium booted with networking disabled. | Complete an installation with no network. [Plan detail](../TEST_PLAN.md#cal-03-fully-offline-installation) | The install completes from the medium, with no repository refresh or network error. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-04 | B | Post-install cleanup of live-only files | Completed installation. | Check `/etc/sudoers.d/99-fluorine-live-installer`, `/usr/local/share/applications/calamares.desktop`, `/etc/profile.d/zzz-flr-live-session.sh`, ... [Plan detail](../TEST_PLAN.md#cal-04-post-install-cleanup-of-live-only-files) | The sudoers rule, the launcher entry, both live session shims, any legacy shortcut, the XDG autostart entry, the Debian installer desktop entry, the Debian pixmap, the Debian branding directory, and ... | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-05 | B | Failure handling on an unsuitable disk | A target disk smaller than the documented minimum. | Attempt an automatic install on a disk below 15 GiB of available storage. [Plan detail](../TEST_PLAN.md#cal-05-failure-handling-on-an-unsuitable-disk) | The welcome page reports the storage requirement and refuses to continue (`requiredStorage: 15.0` is in the blocking `required` list, together with `ram`). | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-06 | B | Module sequence and configuration ownership | Source checkout of the build that produced the ISO. | Run `bash tests/validation/phase4-test.sh`. [Plan detail](../TEST_PLAN.md#cal-06-module-sequence-and-configuration-ownership) | The exec phase is partition, mount, unpackfs, machineid, fstab, locale, keyboard, localecfg, luksbootkeyfile, users, hwclock, packages, initramfscfg, initramfs, bootloader, shellprocess, umount. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| CAL-07 | B | Installer log preservation | Completed installation (successful, and separately a failed one). | List `/var/log/fluorineos-install/`, read `session.log`, `install-context.txt`, `snapper.log`, and `cleanup.log`. [Plan detail](../TEST_PLAN.md#cal-07-installer-log-preservation) | The directory is 0750 root:root, `session.log` is 0640 and contains the Calamares session up to the final steps, `install-context.txt` records the source path, size and timestamp, and no passphrase ... | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| PART-01 | B | Automatic layout | Blank virtual disk. | Complete the install. [Plan detail](../TEST_PLAN.md#part-01-automatic-layout) | An EFI system partition, a Btrfs root, and an active swap device. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| PART-02 | B | Manual partitioning | Blank disk. | Create a custom layout in manual mode with separate `/` and `/home`. [Plan detail](../TEST_PLAN.md#part-02-manual-partitioning) | The installer honours the layout and the system boots with both mounts. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| PART-03 | B | Installed fstab correctness | Completed installation. | Read `/etc/fstab`. [Plan detail](../TEST_PLAN.md#part-03-installed-fstab-correctness) | UUID-based entries for ESP, root (`subvol=@`), home (`subvol=@home`), snapshots (`subvol=@snapshots`), logs (`subvol=@log`), and swap. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| PART-04 | B | Swap and ZRAM on the installed system | Completed installation. | Run `swapon --show`, `zramctl`, `cat /etc/default/zramswap`, and `sysctl vm.swappiness`. [Plan detail](../TEST_PLAN.md#part-04-swap-and-zram-on-the-installed-system) | Disk swap and zram are active; zram has priority 100 and `vm.swappiness=180`. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BTRFS-01 | B | Subvolume layout | Btrfs root install. | Run `btrfs subvolume list /` and `findmnt -t btrfs`. [Plan detail](../TEST_PLAN.md#btrfs-01-subvolume-layout) | `@` mounted at `/`, `@home` at `/home`, `@snapshots` at `/.snapshots`, `@log` at `/var/log`. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BTRFS-02 | B | Snapshot isolation from home | At least one snapshot of `@`. | Create a file in `/home`, roll the root subvolume back, then inspect the file. [Plan detail](../TEST_PLAN.md#btrfs-02-snapshot-isolation-from-home) | `/home` content is untouched by a root rollback. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BTRFS-03 | B | Boot subvolume and mount options | Installed system. | Inspect `findmnt /`, the kernel command line, and the fstab `subvol=` values. [Plan detail](../TEST_PLAN.md#btrfs-03-boot-subvolume-and-mount-options) | Root mounts `subvol=@`, the ESP is vfat, and `/` is not mounted at the top-level subvolume. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LUKS-01 | B | Automated encryption creates a bootable LUKS1 container | Blank disk. | Complete the install. [Plan detail](../TEST_PLAN.md#luks-01-automated-encryption-creates-a-bootable-luks1-container) | `Version: 1` on the root container, and `PBKDF2` key derivation rather than Argon2i/Argon2id. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LUKS-02 | B | Boot unlock flow | Encrypted install. | Boot and enter the passphrase at the GRUB prompt. [Plan detail](../TEST_PLAN.md#luks-02-boot-unlock-flow) | GRUB unlocks the container and loads the kernel. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LUKS-03 | B | Wrong passphrase handling | Encrypted install. | Boot and enter a wrong passphrase three times, then the correct one. [Plan detail](../TEST_PLAN.md#luks-03-wrong-passphrase-handling) | Each failure returns to the prompt with a clear message. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| LUKS-04 | B | Initramfs and key hygiene | Encrypted install. | Inspect `lsinitramfs /boot/initrd.img-* \| grep -E 'cryptsetup\|crypto_keyfile'`, `/etc/crypttab`, the permissions on `/crypto_keyfile.bin` and the initramfs, and `grep -E ... [Plan detail](../TEST_PLAN.md#luks-04-initramfs-and-key-hygiene) | Cryptsetup and the keyfile are present in the initramfs, crypttab references the correct UUID with the `keyscript=/bin/cat` option, and the keyfile is not world-readable (initramfs 0600, keyfile 0400 ... | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BOOT-01 | B | EFI system partition and NVRAM entry | Completed installation. | Run `efibootmgr -v`, `ls -R /boot/efi/EFI`, and `findmnt /boot/efi`. [Plan detail](../TEST_PLAN.md#boot-01-efi-system-partition-and-nvram-entry) | A boot entry labelled `FluorineOS` pointing at `/boot/efi/EFI/FluorineOS/grubx64.efi`, plus the fallback copy `/boot/efi/EFI/BOOT/BOOTX64.EFI` (`installEFIFallback: true`). | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BOOT-02 | B | Menu entries on the installed system | Installed system. | Boot the primary entry and the recovery entry. [Plan detail](../TEST_PLAN.md#boot-02-menu-entries-on-the-installed-system) | Primary uses `quiet splash`. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| BOOT-03 | B | NVRAM persistence and Secure Boot state | Physical UEFI machine with Secure Boot togglable, and a second machine or OVMF configuration that will only boot signed media. | Reboot twice with Secure Boot off. [Plan detail](../TEST_PLAN.md#boot-03-nvram-persistence-and-secure-boot-state) | With Secure Boot off the NVRAM entry persists and the system boots. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-01 | C | Greeter and first login | Installation just completed. | Boot the disk. [Plan detail](../TEST_PLAN.md#first-01-greeter-and-first-login) | Tuigreet appears on vt7 and the session starts via `start-hyprland`. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-02 | C | Desktop defaults from skel | First login. | Inspect `~/.config/hypr`, `~/.config/waybar`, `~/.config/kitty`, the XDG directories, the wallpaper, the shader, and the cursor theme. [Plan detail](../TEST_PLAN.md#first-02-desktop-defaults-from-skel) | The full skel tree is copied, XDG directories exist, and wallpaper and shader are restored. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-03 | C | Onboarding appears exactly once | First login. | Observe the first login, log out, log in again. [Plan detail](../TEST_PLAN.md#first-03-onboarding-appears-exactly-once) | The cheat sheet appears only on the first login and the marker exists. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-04 | C | Live-only state is gone | Installed system. | Check the live installer sudoers file and launcher entry, the live session profile and greetd drop-in, `sudo -l`, `/etc/hostname`, and `/etc/timezone`. [Plan detail](../TEST_PLAN.md#first-04-live-only-state-is-gone) | No live installer privileges, launcher entry, or live session shims. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-05 | C | Account, groups, and sudo | Installed system. | Inspect `/etc/passwd`, run `id tester`, `ls -l /etc/sudoers.d`, `visudo -c`, and `sudo -v` as the user. [Plan detail](../TEST_PLAN.md#first-05-account-groups-and-sudo) | The user exists with `/bin/bash` and home mode 0700, is a member of `sudo` plus the documented default groups, `/etc/sudoers.d/10-installer` exists and validates, and `sudo -v` succeeds with no ... | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-06 | C | Root account remains locked | Installed system. | Run `passwd -S root` and `su -` with an empty password. [Plan detail](../TEST_PLAN.md#first-06-root-account-remains-locked) | Root is locked (`L`), consistent with `setRootPassword: false`, and `su -` cannot authenticate. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-07 | C | Installer autologin and greetd state | Installed system. | Read `/etc/greetd/config.toml`, check for any autologin file created by the users module, and boot twice. [Plan detail](../TEST_PLAN.md#first-07-installer-autologin-and-greetd-state) | `config.toml` is the shipped file (no greeter rewrite), `doAutologin: false` produced no autologin configuration, and the greeter appears on both boots. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-08 | C | Hostname resolution | Installed system. | Run `hostname`, `cat /etc/hostname`, `cat /etc/hosts`, `getent hosts "$(hostname)"`, and `sudo -v`. [Plan detail](../TEST_PLAN.md#first-08-hostname-resolution) | `/etc/hostname` and the `127.0.1.1` line in `/etc/hosts` name the same host, `getent hosts` resolves it, and `sudo -v` prints no "unable to resolve host" warning. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| FIRST-09 | C | Locale and keyboard survive the install | Installation performed with a non-default locale and layout (for example `de_DE.UTF-8` and `de`). | Run `localectl status`, `locale`, `locale -a \| grep -i de_DE`, and `cat /etc/default/keyboard`. [Plan detail](../TEST_PLAN.md#first-09-locale-and-keyboard-survive-the-install) | The chosen locale is generated and active, `/etc/default/keyboard` carries the chosen layout, and the session uses it. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SNAP-00 | C | The installer created the root configuration | A Btrfs install produced by the current configuration. | On the installed system run `test -f /etc/snapper/configs/root`, `snapper list-configs`, `snapper --no-dbus -c root list`, and read `/var/log/fluorineos-install/snapper.log`. [Plan detail](../TEST_PLAN.md#snap-00-the-installer-created-the-root-configuration) | The configuration exists, `SUBVOLUME="/"`, `TIMELINE_CREATE="no"`, and the log records that the target filesystem was detected as `btrfs` and the configuration was created or verified. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SNAP-01 | C | Root configuration | Btrfs install. | Run `snapper --no-dbus -c root list` and inspect `/etc/snapper/configs/root`. [Plan detail](../TEST_PLAN.md#snap-01-root-configuration) | A `root` configuration with `SUBVOLUME="/"` and a working list command. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SNAP-02 | C | Create and list snapshots | Configuration present. | Run `flr-snapshot create test-snap`. [Plan detail](../TEST_PLAN.md#snap-02-create-and-list-snapshots) | One read-only snapshot with the label, visible in both listings. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SNAP-03 | C | Rollback and recovery | A known-good snapshot and a deliberate change to `/`. | Run `flr-snapshot rollback <id>`, confirm. [Plan detail](../TEST_PLAN.md#snap-03-rollback-and-recovery) | Root returns to the snapshot state, home untouched, system boots. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SNAP-04 | C | GRUB refresh behaviour | `grub-btrfs` not installed (the default). | Create a snapshot and read the command output. [Plan detail](../TEST_PLAN.md#snap-04-grub-refresh-behaviour) | The tool reports that no snapshot menu generator is installed and does not fail. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-01 | C | Console fallback | Installed system with a broken graphical session. | Switch to a TTY with `Ctrl+Alt+F2`, log in, and start a shell. [Plan detail](../TEST_PLAN.md#rec-01-console-fallback) | A working text login on a spare VT while the session is broken. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-02 | C | Diagnostic report | Broken and healthy states. | Run `flr-doctor` in both states and compare with the actual service state. [Plan detail](../TEST_PLAN.md#rec-02-diagnostic-report) | The report identifies the failing subsystem with `[WARN]` and remains readable without colour. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-03 | C | Recover from a broken Hyprland configuration | A deliberately invalid `~/.config/hypr/hyprland.lua`. | Log in, observe the failure, move the file aside from a TTY, log in again. [Plan detail](../TEST_PLAN.md#rec-03-recover-from-a-broken-hyprland-configuration) | The failure is diagnosable and a clean login is possible with the defaults restored. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-04 | C | Offline root rollback from the live medium | Unbootable installed system with snapshots. | Boot the live medium, mount the Btrfs root, list subvolumes, and roll `@` back to a snapshot using the documented procedure. [Plan detail](../TEST_PLAN.md#rec-04-offline-root-rollback-from-the-live-medium) | The installed system boots again with `/home` preserved. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-05 | C | Package recovery from the archive | A removed or broken `fluorine-desktop` package, network access. | Run `apt-get install --reinstall fluorine-desktop` and `apt-get -f install`. [Plan detail](../TEST_PLAN.md#rec-05-package-recovery-from-the-archive) | The package reinstalls cleanly from the signed archive and the session starts. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-06 | C | Interrupted installation | A target disk, live media, and a way to kill the VM. | Kill QEMU during `unpackfs`, reboot the live medium, and run the installer again onto the same disk with the same automatic layout. [Plan detail](../TEST_PLAN.md#rec-06-interrupted-installation) | The second run completes. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-07 | C | Reinstall over an existing FluorineOS install | A disk already carrying FluorineOS with Btrfs subvolumes and `/etc/snapper/configs/root`. | Install again onto that disk using manual partitioning over the existing subvolumes. [Plan detail](../TEST_PLAN.md#rec-07-reinstall-over-an-existing-fluorineos-install) | Either the install completes and `snapper-init` repairs and re-validates the existing configuration, or it refuses with a clear message. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REC-08 | C | Encrypted swap does not delay boot | Encrypted install. | After login run `cat /etc/crypttab`, `swapon --show`, `systemd-analyze blame`, and `journalctl -b \| grep -iE 'timed out\|device.*not found'`. [Plan detail](../TEST_PLAN.md#rec-08-encrypted-swap-does-not-delay-boot) | The swap container is unlocked and active, no unit waits on a missing device, and no `resume=` parameter was generated. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| VER-01 | F | Version source agreement | A built ISO or an installed FluorineOS root, plus the source checkout that produced it. | Run `scripts/validation/inspect-artifact.sh --iso <iso> --json --manifest <evidence>/manifest.json` for an ISO. [Plan detail](../TEST_PLAN.md#ver-01-version-source-agreement) | Every exact source is present, parseable, and equal to the reference. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRAPH-01 | D | Intel graphics session | Physical machine with Intel integrated graphics, Gen8 or newer for the media driver. | Boot the live medium, run `lspci -nnk \| grep -A3 -i vga`, `journalctl -b -k \| grep -iE 'i915\|xe'`, and `vainfo`. [Plan detail](../TEST_PLAN.md#graph-01-intel-graphics-session) | The i915 or xe driver is bound. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRAPH-02 | D | AMD graphics session | Physical machine with an AMD GPU. | Boot the live medium, run `lspci -nnk \| grep -A3 -i vga`, `journalctl -b -k \| grep -i amdgpu`, and `vainfo`. [Plan detail](../TEST_PLAN.md#graph-02-amd-graphics-session) | `amdgpu` is bound. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRAPH-03 | D | NVIDIA graphics through nouveau | Physical machine with an NVIDIA GPU, Turing or newer to exercise the GSP path. | Boot the live medium, run `lspci -nnk \| grep -A3 -i vga`, `journalctl -b -k \| grep -i nouveau`, and `hyprctl systeminfo`. [Plan detail](../TEST_PLAN.md#graph-03-nvidia-graphics-through-nouveau) | `nouveau` is bound and the Wayland session starts at native resolution. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| GRAPH-04 | D | Hybrid graphics switching | Laptop with integrated and discrete GPUs. | Run `switcherooctl list`, `systemctl is-active switcheroo-control`, and `busctl get-property net.hadess.SwitcherooControl /net/hadess/SwitcherooControl net.hadess.SwitcherooControl GPUs`. [Plan detail](../TEST_PLAN.md#graph-04-hybrid-graphics-switching) | Both GPUs are listed with their default flag. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| INPUT-01 | D | Touchpad behaviour | Laptop with a precision touchpad. | Run `hyprctl getoption input:touchpad:natural_scroll` (and the other three keys), then use the panel: two-finger scroll, tap to click, three-finger tap for middle click, type while the palm rests on ... [Plan detail](../TEST_PLAN.md#input-01-touchpad-behaviour) | Each option reports `int: 1`. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| INPUT-02 | D | Removable media and USB hotplug | `udisks2`, `exfatprogs`, and Thunar with `gvfs` are installed. | Plug each stick in turn, open it in Thunar, write and delete a file, eject it, then hotplug a USB mouse and keyboard and check `hyprctl devices`. [Plan detail](../TEST_PLAN.md#input-02-removable-media-and-usb-hotplug) | Both sticks mount read-write under `/media/<user>/<label>` without a password prompt for removable media. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| INPUT-03 | D | Suspend and resume | Laptop on battery. | With a terminal and a browser open, run `systemctl suspend`. [Plan detail](../TEST_PLAN.md#input-03-suspend-and-resume) | The session survives with the same windows. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| INPUT-04 | D | CJK input method opt-in | CJK fonts and Fcitx5 packages installed. | Verify daemon absent by default; create the opt-in file, log in, select Chinese/Japanese/Korean engines, and type in GTK and Qt apps. [Plan detail](../TEST_PLAN.md#input-04-cjk-input-method-opt-in) | Fcitx5 remains off until opted in and input works after login. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SVC-01 | C | No failed units after boot | Booted live session or installed system, five minutes after reaching the desktop. | Run `systemctl --failed --no-pager` and `systemctl list-units --state=failed --no-pager`. [Plan detail](../TEST_PLAN.md#svc-01-no-failed-units-after-boot) | No failed units on a clean boot. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SVC-02 | C | Enabled units match the design | `config/hooks/normal/0200-services.hook.chroot` owns enablement. | Check `systemctl is-enabled` for `NetworkManager`, `greetd`, `ufw`, `power-profiles-daemon`, `avahi-daemon`, `cups.socket`, `bluetooth`, `cups.service`, and `cups.path`. [Plan detail](../TEST_PLAN.md#svc-02-enabled-units-match-the-design) | The six always-on units are enabled; Bluetooth, `cups.service`, and `cups.path` are disabled at boot. D-Bus activates BlueZ on request. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SVC-03 | C | Socket activation and daemon residency | Fresh boot, nothing printed and no GPU switch requested yet. | Run `systemctl is-active cups.service avahi-daemon.service switcheroo-control.service`, then `lpstat -s` to trigger the socket, then re-check `systemctl is-active cups.service`. [Plan detail](../TEST_PLAN.md#svc-03-socket-activation-and-daemon-residency) | Cupsd is `inactive` before the first request and `active` after it. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SEC-01 | E | Sudo policy on the installed system | Installed system, first-boot user created by Calamares. | Run `passwd -S root`, `sudo -l`, `sudo -n true`. [Plan detail](../TEST_PLAN.md#sec-01-sudo-policy-on-the-installed-system) | Root reports `L` (locked). | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SEC-02 | E | Polkit rules and authorisation prompts | Default Debian polkit plus the live Calamares rule written by `0400-live-calamares-polkit.hook.chroot`. | Run `pkaction` and `ls /etc/polkit-1/rules.d/`. [Plan detail](../TEST_PLAN.md#sec-02-polkit-rules-and-authorisation-prompts) | The installed system has no FluorineOS polkit rule, so privileged GUI actions prompt for the user password through the session agent. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SEC-03 | E | Installer privilege model | Live session, installer launched from the launcher entry. | Run `ps -o user=,cmd= -C calamares` while the installer is open. [Plan detail](../TEST_PLAN.md#sec-03-installer-privilege-model) | Calamares runs as root through the single sudoers grant. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SEC-04 | E | User separation | Installed system with one account. | As the second user, run `ls -la /home/<first>`, `sudo -l`, `id`, and try to read a file in the first home directory. [Plan detail](../TEST_PLAN.md#sec-04-user-separation) | The first home is mode `0700` and unreadable. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| SEC-05 | E | Privacy: no telemetry and no identifier reuse | `docs/SECURITY.md` states no popularity contest, crash reporter, or usage reporting is installed. | Run `dpkg-query -W popularity-contest apport whoopsie 2>/dev/null`, `systemctl list-units --all \| grep -iE 'apport\|whoopsie\|telemetry'`, `cat /etc/machine-id` on the live medium and on the target, ... [Plan detail](../TEST_PLAN.md#sec-05-privacy-no-telemetry-and-no-identifier-reuse) | None of the three packages is installed. | Medium | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| APP-01 | C | Live application inventory | Live desktop. | Run `command -v` for every `flr-*` utility, then launch kitty, thunar, fuzzel, a notification through `notify-send`, a screenshot through grim and slurp, and `playerctl status`. [Plan detail](../TEST_PLAN.md#app-01-live-application-inventory) | Every command resolves. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| APP-02 | C | Installed application inventory | Completed installation. | Repeat APP-01 on the installed system, then run `dpkg-query -W snapper btrfs-progs cryptsetup-initramfs` and `command -v flr-snapshot`. [Plan detail](../TEST_PLAN.md#app-02-installed-application-inventory) | The same application set is present. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REG-01 | F | Static suites against the release candidate | The exact commit that will be tagged, checked out on a Linux host with the validators from `tests/README.md`. | Run `bash tests/run-all.sh` and record the commit, the suite count, the check count, and every `WARN` line. [Plan detail](../TEST_PLAN.md#reg-01-static-suites-against-the-release-candidate) | Zero failures and zero skipped suites when the companion repositories are present. | Critical | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REG-02 | F | Previously fixed defects stay fixed | Each item below was a real defect that has been fixed. | Confirm each guard passes, and where the defect was behavioural, check the behaviour once by hand. [Plan detail](../TEST_PLAN.md#reg-02-previously-fixed-defects-stay-fixed) | Every guard passes and each behavioural check matches its fix. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REG-03 | F | Package dependency changes | The release candidate packages, plus the previous release installed on a second VM for the upgrade path. | On the installed system run `apt-get -s install --reinstall fluorine-desktop fluorine-artwork fluorine-keyring`, `apt-cache policy` for every new package name, and `apt-get -s full-upgrade` after ... [Plan detail](../TEST_PLAN.md#reg-03-package-dependency-changes) | The simulation proposes no removal of a base package, every new dependency resolves from trixie or the archive, and no package is held back. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |
| REG-04 | F | Installer-to-installed parity | A completed installation, with the live medium still available for comparison. | Compare the live and target copies of `/etc/default/grub`, `/etc/greetd/config.toml`, `/etc/skel/.config/hypr/hypridle.conf`, and `/etc/os-release`. [Plan detail](../TEST_PLAN.md#reg-04-installer-to-installed-parity) | Differences are exactly the documented ones: the target has no live-only autologin, its hostname is the chosen one, its machine-id is new, and its GRUB menu is regenerated by the installer. | High | NOT TESTED | Command output, journal excerpt, or screenshot in a dated evidence directory |

## Evidence recording guidelines

A result without evidence is a rumour. The rule is mechanical:

```sh
scripts/validation/record-result.sh \
  --test-id ISO-04 \
  --result pass \
  --environment "E2 qemu-live" \
  --evidence /var/tmp/fluorine-evidence/iso-04 \
  --notes "graphical.target reached; serial tail in serial.log"
```

- Evidence must exist before the result is recorded, must be outside the Git
  repository, and is rejected for `PASS` and `FAIL` when missing. A `BLOCKED` or
  `SKIP` result requires `--notes` instead, naming what was missing.
- The default ledger is
  `~/.local/share/fluorineos/validation/results.jsonl`. Keep it per release
  record; never commit it, never edit past lines.
- Name evidence directories `<test-id>-<artifact>-<yyyymmdd>`; keep the ISO's
  SHA-256 in the directory name or a `SHA256SUMS` file inside it.
- One directory per test, containing the commands run and their raw output.
  A journal excerpt is `journalctl -b ... > journal.txt`, not a pasted summary.
  A screenshot is a file path, not a description of what was on screen.
- Boot gate runs already write `gate.txt`, `serial.log`, and `<mode>.qemu.log`;
  cite the directory, do not copy the files into the repository.
- Record the artifact identity once per run in the section 37 block: ISO name,
  byte size, SHA-256, commit, and the three package versions. A result whose
  artifact cannot be identified is discarded.
- Never record `PASS` from a different environment than the test names: E4 tests
  cannot pass in E2, and E3 results are invalid for E2.
- When a test fails, record the failure and the fix commit; do not overwrite the
  failure with a later pass. The ledger is append-only by design.

## Highest-risk unverified areas

Ranked by combination of blast radius and absence of any execution evidence.

1. **The installer has never run against this tree in this review.** CAL-02,
   CAL-03, CAL-04, CAL-06, CAL-07, PART-01, BTRFS-01, LUKS-01, BOOT-01 and
   FIRST-01 form a chain where any single failure leaves an unbootable or
   unrecoverable machine. Only `phase4-test.sh` fixture checks stand behind the
   cleanup, log preservation, and Snapper initialisation logic.
2. **Encryption plus Btrfs plus snapper is the densest risk cluster.** LUKS-01,
   LUKS-02, BTRFS-02, SNAP-00, SNAP-03 and REC-04 interact: a wrong subvolume
   mount option, a swapfile inside a snapshot, or an initramfs without
   `cryptsetup-initramfs` produces a system that installs successfully and never
   boots. No test in this plan has been executed.
3. **The staged payload now matches its source.** `config/packages.chroot` carries
   `fluorine-desktop_0.18.10` and `fluorine-artwork_0.9.3`, rebuilt from the current
   source on 2026-12-04; the signed archive still serves 0.17.0/0.8.1 until the
   next package publication. The earlier
   `0.15.1`/`0.8.0` drift that made REG-02, UTIL-03, UTIL-07 and CAL-04
   unverifiable is closed. Those tests are still unexecuted, so their behaviour
   remains unproven.
4. **Version identity is inconsistent between the tree and the published
   artifact.** `VERSION`, branding, and `/etc/issue` say 0.4.0; the README and the
   newest tag say 0.2.0. VER-01 and REG-01 warn; a release would publish a
   mismatched identity, which is why that combination is still a release blocker
   in substance even though the suite reports it as a warning.
5. **Boot security is a documented refusal, not a working path.** `auto/config`
   builds unsigned and `bootloader.conf` writes an unsigned `grubx64.efi`. A
   machine with Secure Boot enabled refuses the medium at the first step. BOOT-03
   verifies that refusal; nothing verifies that a user who enables Secure Boot
   afterwards can recover without disabling it.
6. **Hardware coverage has no execution at all.** GRAPH-01 through GRAPH-04,
   INPUT-01 through INPUT-03, NET-02, BT-01 through BT-03 and IDLE-03 are
   `BLOCKED` without E4. NVIDIA's GSP path and hybrid offload are the most likely
   to fail on real hardware, because neither has a VM equivalent.
7. **Interrupted installation and recovery.** REC-06, SNAP-03, REC-04, REC-05 and
   REC-07 describe the only recovery paths a user has. They are untested, and
   they assume the snapshot configuration SNAP-00 creates.
8. **The static suite is green, but green means internally consistent.** 14
   suites and 658 checks prove syntax, manifests, links, and contracts. They prove
   nothing about a booted system, and must not be cited as release evidence for
   any runtime test.

## Execution boundaries

Every test in the matrix is manual and environment-dependent unless its procedure
names an automated command. The only automated checks are ISO-03 and ISO-04 via
`scripts/qemu-boot-gate.sh`; both still require a built ISO and a host with QEMU
and OVMF, and neither was run for this document. Nothing in this document
performs installation, partitioning, formatting, bootloader changes, disk
operations, privileged operations, ISO building, or VM boot.
