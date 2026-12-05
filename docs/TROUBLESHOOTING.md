# Troubleshooting

This document tells you how to find out what broke, and what the system
actually offers as a fix. It is written against the source tree, not against a
machine someone has already repaired: where a step has not been verified on real
hardware, it says so. Nothing here is a guarantee.

Read `docs/INSTALLER.md` for installation behaviour, `docs/INSTALL.md` for the
installation walkthrough, `docs/HARDWARE.md` for device support, and
`docs/MAINTENANCE.md` for updates and rollback. `docs/KNOWN_ISSUES.md` lists
every limitation with its consequence; a behaviour listed there is a decision,
not a fault.

## Start with a report

`flr-doctor` prints a tagged report and needs no privileges:

```sh
flr-doctor
```

Each line is `[OK]`, `[WARN]`, or `[INFO]` with a subject and a value. `[WARN]`
means the check found a state that contradicts the shipped design; `[INFO]` is
context, not a problem. The summary counts all three.

Sections, and what a warning in each one usually means:

| Section | A warning means |
| --- | --- |
| OS and boot | The firmware is legacy BIOS, or the identity files are unreadable |
| Desktop components | Hyprland, waybar, hypridle, or swaync is not running, or `hyprctl configerrors` reports something |
| Configuration files | A shipped file under `~/.config` is missing or unreadable |
| Graphics and session | No DRM device, software rendering, no firmware blob, or no VA-API decode |
| Audio and connectivity | PipeWire, WirePlumber, NetworkManager, Bluetooth, backlight, or rfkill is in a bad state |
| System services | zram is not swap, ufw is inactive, a portal is down, or a unit failed |
| Packages and commands | A FluorineOS package is missing or a command the desktop calls is absent |
| Recent errors | The last few warnings or errors from this boot, at most three lines each |
| Packages, disk, and recovery | `dpkg --audit` reports unfinished packages, free space is below 1 GiB, or Btrfs has no Snapper configuration |

The report never dumps a full journal and never prints the environment.

## Exporting a report to share

```sh
flr-doctor --offline --export
```

`--offline` skips the only outbound request the program makes, the APT
repository reachability probe. `--export` writes a copy to
`$XDG_STATE_HOME/fluorineos/diagnostics/flr-doctor-<UTC>.txt`, mode 0600, and
refuses to overwrite an existing file. Pass a path to choose another location:

```sh
flr-doctor --offline --export ~/fluorineos-report.txt
```

The exported copy is redacted. The terminal report is exact, so read it before
pasting it anywhere. Redaction replaces:

- your home directory path with `<home>`, and any `/home/<name>` with `/home/<user>`
- your account name with `<user>`, unless it is a generic name such as `root`, `user`, or `live`
- the hostname with `<host>`
- anything that looks like `name@host` with `<user>@<host>`
- IPv4 addresses with `<ip>`, MAC addresses with `<mac>`, UUIDs with `<uuid>`
- the Hyprland instance signature with `<session>`

What the report never contains, by construction: environment variables, shell
history, file contents, credentials, tokens, keyring data, serial numbers read
from firmware, or the SSIDs of networks you have joined. The program never uploads anything; sending the file is your decision.

Redaction is a scrubbing pass, not a guarantee. Read the file before sharing it.
If something identifying survived, say so in the issue rather than posting the
file.

## The machine does not start the live medium

Symptom: the firmware lists the USB device but refuses to boot it, or the screen
stays black immediately after the firmware screen.

- FluorineOS does not ship a signed boot chain. `auto/config` builds the medium
  without shim, and the installer writes an unsigned `grubx64.efi`. A machine
  with Secure Boot enabled refuses both. Disable Secure Boot in firmware, or
  enrol the bootloader yourself; the project does not document enrolment because
  it does not test it. See `docs/INSTALLER.md`.
- If the menu appears but the desktop does not, choose the Safe Graphics entry.
  It passes `WLR_RENDERER_ALLOW_SOFTWARE=1` so Hyprland renders on llvmpipe,
  which is slow but proves the rest of the session is intact.
- On NVIDIA Turing and newer, nouveau needs the GSP firmware in
  `firmware-nvidia-graphics`. A black screen with a live system underneath is the
  documented shape of that failure; `docs/HARDWARE.md` describes the proprietary
  driver as a user action, not a shipped feature.

## The desktop does not appear after login

Symptom: the greeter accepts the password and returns to the greeter, or the
screen stays black with a cursor.

1. Switch to a TTY: `Ctrl+Alt+F2`. Log in. This is the console fallback
   [REC-01](../TEST_PLAN.md#rec-01-console-fallback) describes.
2. Run `flr-doctor` and read the Desktop components section.
3. Run `hyprctl configerrors`. Any line here means Hyprland rejected the
   configuration; the file is `~/.config/hypr/hyprland.lua`.
4. Restore the shipped defaults: move `~/.config/hypr` aside and copy
   `/etc/skel/.config/hypr` back, then log in again. This loses local edits; it
   is the recovery
   [REC-03](../TEST_PLAN.md#rec-03-recover-from-a-broken-hyprland-configuration)
   describes.

The greeter must launch `start-hyprland`, not `Hyprland` directly. A session that
starts from a hand-written desktop entry using `Hyprland` will miss the
environment the wrapper sets.

## The bar, notifications, or the launcher is missing

- `flr-doctor` reports each of waybar, hypridle, and swaync as missing,
  installed-but-not-running, or running.
- `pgrep -x waybar` confirms the process; if it exits immediately, run it in a
  terminal (`waybar`) and read the error. A JSONC syntax error stops it before
  any window appears.
- Compare `~/.config/waybar` with `/etc/skel/.config/waybar`. The shipped files
  are the reference; a local edit that removed a module the layout names is a
  common cause of an empty bar.

## No sound

```sh
wpctl status
systemctl --user status pipewire wireplumber
```

- No sink, or `wpctl status` printing nothing, means PipeWire or WirePlumber is
  not running. `flr-doctor` reports both.
- A sink with no sound at the speakers is a routing or profile problem, not a
  service problem: check the default sink with `wpctl status` and the profile
  with `pavucontrol` if it is installed.
- Internal speakers and the microphone on Ice Lake and newer Intel laptops
depend on `firmware-sof-signed`. A missing blob appears as a `sof` firmware
  error in `dmesg`; `docs/HARDWARE.md` lists the package for that path.

## Wi-Fi does not appear

```sh
rfkill list
nmcli device status
iw reg get
```

- A soft or hard block in `rfkill` disables the radio; `flr-doctor` counts
  blocked radios.
- No wireless interface at all usually means missing firmware:
  `firmware-iwlwifi`, `firmware-atheros`, `firmware-realtek`,
  `firmware-brcm80211`, and `firmware-mediatek` are all shipped, so check
  `journalctl -b -k | grep -i firmware`.
- `iw reg get` reporting the world domain means `wireless-regdb` is missing,
  which also limits transmit power and channels.

## Bluetooth

```sh
systemctl status bluetooth
bluetoothctl show
```

`flr-doctor` reports a controller that exists but is not powered, and
`flr-bt` opens the interactive manager. A controller that does not appear at all
is a firmware or hardware problem, not a service problem.

If opening the manager reports `Failed to activate service 'org.bluez'`, the
activation alias is missing. Debian's `org.bluez` D-Bus service starts
`dbus-org.bluez.service`, which only resolves through a symlink:

```sh
ls -l /etc/systemd/system/dbus-org.bluez.service
```

When the link is absent, recreate it (this does not enable the stack at boot):

```sh
sudo ln -sfn /usr/lib/systemd/system/bluetooth.service \
  /etc/systemd/system/dbus-org.bluez.service
systemctl start bluetooth
```

## An update fails or stops half way

```sh
flr-doctor
```

- The Packages, disk, and recovery section runs `dpkg --audit` and reports
  unfinished packages. `docs/MAINTENANCE.md` gives the repair sequence; the
  short form is `sudo dpkg --configure -a` followed by `sudo apt-get -f install`.
- Free space below 1 GiB is the other common stop. The same section reports it
  per mount point.
- `flr-update` refuses to start when the pre-update snapshot fails. That refusal
  is the design, not a bug: the rollback path is the point.
- An unreachable APT repository appears as a warning when `flr-doctor` is run
  without `--offline`.

## Roll back a bad change

Snapshots exist only on a Btrfs root with a Snapper configuration, which the
installer creates. `flr-doctor` says which of the two you have.

```sh
flr-snapshot list
```

Rolling back to a snapshot from the running system reverts `/` and keeps
`/home`. If the system does not boot, the supported path is the live medium:
[REC-04](../TEST_PLAN.md#rec-04-offline-root-rollback-from-the-live-medium). Snapshots are not bootable from the GRUB menu, because
`grub-btrfs` is not packaged for trixie.

## The installer fails or the installed system is wrong

- The installation log is preserved at `/var/log/fluorineos-install` on the
  installed system. It is copied before cleanup so it survives a root rollback;
  it is the first thing to read when the installer reported success but the
  result is wrong.
- Installation is offline by design. An installer that tries to reach a network
  contradicts `packages.conf`, which runs no install operation and sets
  `update_db: false`.
- A refusal on an unsuitable disk is expected behaviour, not a crash; the
  installer checks the target before writing.
- An interrupted installation is not resumable. Start again from the live
  medium; [REC-06](../TEST_PLAN.md#rec-06-interrupted-installation) describes
  what to look for.

## Collecting evidence for a bug report

Use [the bug report template](../.github/ISSUE_TEMPLATE/bug_report.md) and
attach:

1. the redacted `flr-doctor --export` file
2. the commands you ran and their output for the failing subsystem
3. `journalctl --user -b` lines around the failure, or `journalctl -b` if you
   can read it
4. whether the system is live or installed, and the hardware from
   `docs/HARDWARE.md` if the bug is device-specific

Do not paste a whole journal, a keyring dump, or a file that contains a token.
Redact by hand anything the export could not know about.

## Limits of this document

- Every procedure here is written from the configuration in this repository and
  the tests in [the test plan](../TEST_PLAN.md). None of it has been run on physical hardware for
  this document, and no fix is claimed to be verified.
- Hardware-specific sections (NVIDIA, Wi-Fi firmware, backlight, suspend) depend
  on the machine; `docs/HARDWARE.md` records what is supported and what is not.
- Secure Boot, hibernation, and a bootable snapshot menu are unsupported by
  design. A workaround that appears to work on one machine is not a supported
  path, and the plan's [known limitations](../TEST_PLAN.md#36-known-limitations-of-this-plan)
  list the same limits.
