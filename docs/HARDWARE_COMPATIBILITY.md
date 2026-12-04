# Hardware compatibility

This document is the compatibility matrix for the shipped hardware stack. It is
deliberately conservative: Debian supporting a driver is not evidence that
FluorineOS works on a machine. A row is only **Verified** when an executed
FluorineOS run is recorded, and the only such runs are headless QEMU/KVM boot
and install gates from earlier images.

No ISO was built, no VM was booted, no installation ran, and no physical hardware
was available for this pass. The current tree has no executed hardware result at
all.

Related documents: `docs/HARDWARE.md` (what ships and why),
`docs/KNOWN_ISSUES.md` (limitations), `docs/INSTALLER.md` (installation
contracts), and `TEST_PLAN.md` (runtime test procedures).

## Evidence rule

| Label | Means |
| --- | --- |
| Verified | An executed FluorineOS run produced the result. The environment and image are named. |
| Expected | The driver, firmware, and integration packages are present and Debian supports the device class, but no FluorineOS run exists. |
| Partial | Some functions are known to be absent or depend on hardware, firmware, or a manual step. |
| Unsupported | The image does not contain a usable stack, or the project decision excludes it. |
| Unknown | There is not enough static or runtime evidence to classify it. |

QEMU evidence is limited to virtual devices. It does not transfer to physical
GPUs, radios, audio codecs, touchpads, or firmware loading, and it does not
describe the current unbuilt tree. The QEMU results are recorded in the local,
gitignored `SOURCE_OF_TRUTH/BUILD_STATUS.md`; no log bundle is committed, so
they are historical notes rather than an archived test ledger.

## Kernel and boot configuration

The image does not carry a kernel configuration. It installs Debian's
`linux-image-amd64` (6.12 in trixie) with Debian's config, patches, and
initramfs `MODULES=most`; there is no local `.config`, no DKMS build, and no
module blacklist. A device works only if its driver is in that Debian kernel;
the project cannot enable an extra driver at build time.

The normal live command line is `boot=live components quiet splash`
(`auto/config`); the installed GRUB default is `quiet splash` only
(`etc/default/grub`). Software rendering is enabled only by the explicit Safe
Graphics menu entry. The image does not set NVIDIA-specific parameters because
the shipped NVIDIA path is nouveau. A user who installs the proprietary
`nvidia-driver` must add `nvidia_drm.modeset=1` to the installed command line
as documented in `docs/HARDWARE.md`.

## Compatibility matrix

| Hardware category | Expected support | Required drivers/firmware | Known limitations | Current evidence | Test status | Recommended test hardware |
| --- | --- | --- | --- | --- | --- | --- |
| Kernel and module autoload | Expected | Debian `linux-image-amd64` 6.12; in-kernel drivers; no custom config | No FluorineOS-specific kernel config; a device whose driver is not in the Debian kernel cannot work | Package list and `auto/config` only | Untested | Any x86-64 machine; one Intel and one AMD |
| CPU microcode | Expected | `intel-microcode`, `amd64-microcode` | Applied from the initramfs; not visible as a userspace service | Package list only | Untested | Intel 12th-14th gen and AMD Zen 3/4 |
| Intel graphics | Expected | `i915`/`xe`; `firmware-intel-graphics`; Mesa; `mesa-vulkan-drivers` | Very new GPUs may need firmware newer than the trixie package | Static package coverage; no run | Untested | ThinkPad X1 Carbon Gen 11/12, Intel Iris Xe |
| AMD graphics | Expected | `amdgpu`/`radeon`; `firmware-amd-graphics`; Mesa; `mesa-vulkan-drivers` | Very new GPUs may need firmware newer than trixie; no ROCm | Static package coverage; no run | Untested | ThinkPad T14 Gen 4 AMD (Radeon 780M), RX 7600 desktop |
| NVIDIA graphics (nouveau) | Partial | `nouveau`; `firmware-nvidia-graphics` (GSP) | Display and 2D only; no vendor power management, CUDA, or reliable reclocking; suspend can fail on some cards | Static package coverage; no run | Untested | RTX 3060 or RTX 4060 desktop; hybrid laptop with RTX 3050 |
| NVIDIA graphics (proprietary) | Unsupported out of the box | `nvidia-driver` from Debian `non-free`, DKMS, `linux-headers-amd64` | Requires enabling `non-free`, an out-of-tree module, a manual GRUB parameter, and Secure Boot disabled or an enrolled MOK | Static documentation only | Untested; manual install required | Same NVIDIA cards as above |
| Hybrid graphics | Partial | Both GPU drivers; `switcheroo-control`; `DRI_PRIME=1` | Offload selection is application-driven; nouveau offload performance is limited; no automatic per-application policy | Static package coverage; no run | Untested | Laptop with Intel or AMD iGPU plus NVIDIA dGPU |
| Mesa and OpenGL | Expected | Mesa userspace from the desktop dependencies; `mesa-utils` | Software rendering is restricted to the explicit Safe Graphics boot entry | QEMU live session reached graphical.target with software rendering (0.2.0 image, historical) | Verified only under QEMU software rendering | Intel, AMD, and NVIDIA nouveau machines |
| VA-API video decode | Expected | `mesa-va-drivers`, `intel-media-va-driver`, `vainfo` | Intel Gen8+ and AMD only; older Intel needs `i965-va-driver` by hand; no decode on nouveau | Static package coverage; no run | Untested | Intel Ice Lake or newer; AMD Renoir or newer |
| Vulkan | Expected | `mesa-vulkan-drivers` | Driver support and device generation determine the available API; no proprietary NVIDIA or compute stack is included | Package lists only | Untested | Any GPU with a Mesa Vulkan driver |
| Wi-Fi | Expected | `iwlwifi`, `ath10k`/`ath11k`, `rtw88`/`rtw89`, `brcmfmac`, `mt76`; matching firmware packages; `wpasupplicant`, `wireless-regdb`, NetworkManager | Wi-Fi 7 and very new chips may need firmware newer than trixie; Broadcom and some MediaTek parts are firmware-sensitive; no out-of-tree drivers | Static package coverage; no run | Untested | Intel AX210/BE200, MediaTek MT7922, Realtek RTL8852BE, Broadcom BCM4360 |
| Ethernet | Expected | In-kernel `e1000e`, `igc`, `r8169`, `tg3`, `atlantic`; firmware where the driver needs it | Common consumer NICs are covered; server NICs needing `firmware-bnx2`, `firmware-bnx2x`, or `firmware-qlogic` are not installed | Static kernel/package reasoning; no run | Untested | Intel I219/I225, Realtek RTL8125, USB-C Ethernet dock |
| Bluetooth | Partial | `bluez`, `blueman`; `btusb`; combo-card firmware; PipeWire Bluetooth modules | Depends on the Wi-Fi combo firmware; some Broadcom and MediaTek parts need a newer blob; no firmware update path | Static package coverage; no run | Untested | Intel AX210/BE200, AMD laptop with MediaTek MT7922 |
| Audio | Expected | `snd_hda_intel`, `snd_usb_audio`, Sound Open Firmware; `pipewire-audio`, `pipewire-alsa`, WirePlumber | IPU6/DSP laptops need `firmware-sof-signed`; some codecs need a newer SOF blob; no professional-audio configuration | Static package coverage; no run | Untested | Intel Ice Lake or newer laptop, AMD laptop, USB audio interface |
| CJK text and input | Expected | `fonts-noto-cjk`; Fcitx5 with Chinese, Japanese, and Korean engines | Input-method daemon is opt-in; language engine behavior has not been run | Static package/config coverage; no run | Untested | GTK and Qt applications with each engine |
| USB and removable storage | Expected | `xhci_hcd`, `usb-storage`, `uas`; `udisks2`, `exfatprogs`, Thunar/gvfs | USB4/Thunderbolt authorization needs `bolt`, which is not installed; some docks expose only their USB 2 fallback | QEMU virtio disk install, not USB; no physical run | Untested | USB-A and USB-C sticks, exFAT and NTFS, powered hub |
| Laptop power and thermal | Partial | `power-profiles-daemon`, `upower`, `brightness-udev`, ACPI thermal; zram | No `thermald`, no `tlp`; platform profiles depend on firmware; battery UI selects a discovered battery and is blank when none exists; fan curves are firmware-controlled | Static package coverage; no run | Untested | ThinkPad T14 AMD and X1 Carbon Intel |
| Suspend, resume, and lid | Partial | `systemd-logind`, kernel sleep states, GPU and Wi-Fi resume paths | No hibernation; S0ix support is platform-specific; resume failures are common on nouveau and some Wi-Fi chipsets | No run; TEST_PLAN power tests NOT TESTED | Untested | Two laptops, Intel and AMD, one docked |
| Touchpad, touchscreen, keyboard | Expected | `hid_multitouch`, `i2c_hid_acpi`, `libinput` through Hyprland; `brightness-udev`; Noto CJK and Fcitx5 engines | I2C touchpads depend on ACPI and firmware; touchscreen has no gesture mapping; Fcitx5 is opt-in | Static package/config coverage; no run | Untested | ThinkPad and Framework laptops, one Precision touchpad |
| External displays | Expected | GPU DP/HDMI outputs; `kanshi`, `wdisplays`, `hyprctl` | Hotplug resets manual layouts to the shipped wildcard profile; adapters and MST hubs vary; no guarantee above the GPU's link limits | Static documentation and package coverage; no run | Untested | 4K 60 Hz monitor over USB-C DP alt mode and HDMI |
| HiDPI and fractional scaling | Partial | Hyprland per-output scale; XWayland 1:1 scaling; `wdisplays` | Default scale is 1; fractional scale is a per-output manual setting; mixed-DPI XWayland clients can be blurry or too small | Static configuration only; no run | Untested | 2880x1800 or 2560x1600 laptop plus a 1x external monitor |
| Multi-monitor | Partial | `kanshi`, `wdisplays`, Hyprland monitor rules | The shipped kanshi wildcard applies preferred mode, auto position, scale 1; persisted custom layouts require a user profile | Static configuration only; no run | Untested | Two external monitors, one vertical, one docked laptop |
| UEFI | Verified in QEMU; expected on hardware | `grub-efi-amd64`, `efibootmgr`; OVMF for the gate | Unsigned boot chain; firmware must allow it | OVMF firmware gate passed and an installed EFI disk booted (0.0.1/0.2.0 images, historical BUILD_STATUS) | Verified under OVMF only | One Intel and one AMD UEFI board, one laptop |
| Secure Boot | Unsupported | None; no shim or signed GRUB | Firmware with Secure Boot enabled refuses both the medium and the installed disk | Documented design limit; no hardware run | Unsupported | Any Secure Boot machine, to confirm the refusal is clean |
| Webcams | Partial | `uvcvideo`, `v4l-utils`; IPU6 stack absent | UVC webcams are expected to work; Intel IPU6 laptops have no camera support | Static package coverage; no run | Untested | UVC webcam and an IPU6 laptop |
| Fingerprint and WWAN | Unsupported | No `fprintd`/`libfprint`, no `ModemManager` | Fingerprint login and mobile broadband have no stack in the image | Package lists only | Unsupported | Not applicable |
| Thunderbolt and USB4 docks | Unknown | Kernel `thunderbolt`; `bolt` not installed | Devices may require manual authorization; dock Ethernet, audio, and display paths are untested | No evidence | Unknown | Thunderbolt 4 dock with Ethernet, audio, and display |

## 1. Verified working

Only virtualized results exist, and they belong to earlier images. They are
recorded here so the label is not overclaimed.

| Result | Environment | Evidence | Scope |
| --- | --- | --- | --- |
| Live desktop reached `graphical.target` | QEMU/KVM, q35, virtio-vga, 0.2.0 image | `BUILD_STATUS.md` live gate and workflow boot gate | Virtual graphics and session only |
| UEFI firmware handoff | QEMU/OVMF, 0.2.0 image | `BUILD_STATUS.md` firmware gate | Virtual UEFI only |
| Installed EFI system booted | QEMU/KVM virtio disk, 0.0.1 image, ext4 and swap | `BUILD_STATUS.md` full-disk install gate | Virtual storage and UEFI only |

No physical device, no current-tree build, and no encrypted or Btrfs install is
in this class.

## 2. Expected to work but untested

- Intel and AMD graphics with Mesa, including VA-API on supported generations.
- Mesa Vulkan on devices supported by the installed Mesa ICD.
- CJK text rendering; Fcitx5 input engines are installed but require opt-in.
- Common Intel, MediaTek, Realtek, and Atheros Wi-Fi with the shipped firmware.
- Consumer Intel and Realtek Ethernet.
- HDA and Sound Open Firmware audio on current Intel and AMD laptops.
- USB keyboards, mice, storage, and UVC webcams.
- Touchpads and touchscreens through libinput.
- External displays at preferred mode with `kanshi`.
- Physical UEFI boot on boards that allow an unsigned bootloader.
- CPU microcode loading on both vendors.

## 3. Partially supported

- NVIDIA on nouveau: display and 2D only; suspend, power management, and 3D
  performance are limited.
- Hybrid graphics: offload is manual and nouveau-dependent.
- Bluetooth: firmware and combo-card dependent; no firmware update path.
- Laptop power and thermal: no `thermald` or `tlp`; platform profiles are
  firmware-dependent.
- Suspend and resume: implemented through systemd, but untested and
  chipset-sensitive; hibernation is not supported.
- HiDPI and multi-monitor: configuration exists, but scaling and layout
  persistence are manual and unverified.
- Webcams: UVC expected, IPU6 unsupported.
- Wi-Fi 6E/7 and Broadcom parts: firmware-version sensitive.

## 4. Unsupported

- Secure Boot on the medium and the installed system.
- Hibernation (suspend-to-disk).
- Legacy BIOS/CSM boot; the image is UEFI only.
- The proprietary NVIDIA driver out of the box; it requires `non-free`,
  DKMS, a GRUB change, and Secure Boot disabled.
- CUDA, ROCm, and other vendor compute stacks.
- Intel IPU6 webcams.
- Fingerprint readers and WWAN modems.
- Any non-amd64 hardware.
- Devices whose driver or firmware is not in Debian trixie.

## 5. Unknown

- GPUs and radios newer than the trixie firmware packages.
- Thunderbolt/USB4 docks and their authorization behaviour.
- Server Ethernet adapters needing firmware packages that are not installed.
- Laptop-specific embedded controllers, fan control, and tablet sensors.
- High-refresh and variable-refresh displays.
- Docking-station audio and Ethernet paths.

## Recommended test hardware

A minimum credible matrix needs one machine from each group:

| Group | Machine | Exercises |
| --- | --- | --- |
| Intel laptop | ThinkPad X1 Carbon Gen 11 or 12 | Intel Xe, iwlwifi, SOF audio, touchpad, backlight, suspend |
| AMD laptop | ThinkPad T14 Gen 4 AMD or Framework 13 AMD | amdgpu, MediaTek or Realtek Wi-Fi, audio, suspend, USB-C display |
| AMD desktop | Ryzen 5/7 with RX 7600 | amdgpu, DisplayPort and HDMI audio, multi-monitor |
| Intel desktop | 12th-14th gen with UHD graphics | i915/xe, VA-API, Ethernet |
| NVIDIA desktop | RTX 3060 or 4060 | nouveau, GSP firmware, suspend, hybrid/offload if paired |
| Hybrid laptop | Intel or AMD iGPU plus RTX 3050 | switcheroo, DRI_PRIME, dual-GPU power |
| Displays | 4K 60 Hz monitor, 1440p HiDPI laptop, USB-C dock | kanshi, fractional scaling, hotplug, dock audio/Ethernet |
| Radios | Intel AX210/BE200, MediaTek MT7922, Realtek RTL8852BE, Broadcom BCM4360 | firmware coverage, 2.4/5/6 GHz, Bluetooth, hotspot |
| Peripherals | exFAT and NTFS sticks, UVC webcam, USB audio, Bluetooth headset, printer | udisks2, UVC, PipeWire, BlueZ, driverless IPP |
| Firmware | One Secure Boot machine and one legacy-only machine | Refusal behaviour and UEFI-only limitation |

Record results in `TEST_PLAN.md`; a machine only enters class 1 when its test
rows carry evidence and a recorded environment.

## Evidence commands

These read-only commands produce the evidence a row needs. Only
`systemctl suspend` changes state, and it is an interactive test, not part of
this static pass.

| Area | Command | What it shows |
| --- | --- | --- |
| Summary | `flr-doctor` | Tagged OS, graphics, audio, connectivity, and service report |
| Enumeration | `lspci -nnk`, `lsusb -t` | Device IDs and the kernel driver bound to each |
| Firmware loading | `sudo dmesg \| grep -i firmware` | Missing or failed firmware requests |
| Graphics | `glxinfo -B`, `vainfo` | Renderer, Mesa version, and VA-API profiles |
| Audio | `wpctl status`, `pactl list short sinks` | PipeWire nodes and the selected output |
| Wi-Fi | `nmcli device status`, `iw dev`, `rfkill list` | Interface state, bands, and radio blocks |
| Bluetooth | `bluetoothctl show` | Controller address, power, and firmware version |
| Displays | `hyprctl monitors` | Mode, scale, position, and refresh per output |
| Power | `powerprofilesctl get`, `upower -d` | Active platform profile and battery data |
| Boot | `cat /proc/cmdline`, `systemd-analyze` | Parameters actually applied and boot timing |

Record the machine model, firmware version, kernel (`uname -r`), and the
command output with the test ID.

## Gaps found in this pass

The manual NVIDIA instructions in `docs/HARDWARE.md` told the user to install
`nvidia-driver` with one `apt install`, but that package is in Debian's
`non-free` area, which `auto/config` deliberately does not enable. The
document now states that the `non-free` component must be added first, and the
hardware suite asserts that caveat is present.

No other static mismatch was found between the package lists, the Calamares
groups, and the hardware documentation. The remaining rows are unverified
because no physical or current-image run exists, not because a required package
is missing.
