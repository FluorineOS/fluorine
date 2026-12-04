#!/usr/bin/env bash
set -euo pipefail

# Live ISO boot configuration checks.
#
# docs/LIVE_BOOT_VALIDATION.md is the execution sheet for one live boot pass.
# This suite proves the shipped boot chain still matches the expectations in
# that sheet, and that the sheet itself is complete and recordable. Nothing
# here boots a medium, needs root, or touches the network.
#
# Run: bash tests/validation/live-boot-config-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
GRUB="${REPO}/config/bootloaders/grub-pc/grub.cfg"
GRUB_CONFIG="${REPO}/config/bootloaders/grub-pc/config.cfg"
AUTO_CONFIG="${REPO}/auto/config"
INCLUDES="${REPO}/config/includes.chroot"
LISTS="${REPO}/config/package-lists"
HOOKS="${REPO}/config/hooks/normal"
MATRIX="${REPO}/docs/LIVE_BOOT_VALIDATION.md"
EVIDENCE="${REPO}/scripts/validation/live-boot-evidence.sh"

PASS=0
FAIL=0

ok() {
    PASS=$((PASS + 1))
    printf 'PASS  %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL  %s\n' "$1"
}

uncommented() {
    local file=$1
    local pattern=$2

    grep -vE '^[[:space:]]*#' "${file}" 2>/dev/null | grep -qF -- "${pattern}"
}

# --- A. Bootloader --------------------------------------------------------

if grep -q '^source /boot/grub/config.cfg' "${GRUB}"; then
    ok "the GRUB menu loads the shared config.cfg"
else
    bad "grub.cfg no longer sources /boot/grub/config.cfg"
fi

if grep -qx 'set default=0' "${GRUB_CONFIG}"; then
    ok "the first menu entry is the default"
else
    bad "config.cfg does not set default=0; the default boot entry is undefined"
fi

if grep -q 'set gfxmode=800x600' "${GRUB_CONFIG}" &&
    grep -q 'terminal_output gfxterm' "${GRUB_CONFIG}"; then
    ok "the menu uses the documented 800x600 graphical terminal"
else
    bad "config.cfg no longer uses the 800x600 graphical terminal"
fi

if grep -q '@LINUX_LIVE@' "${GRUB}" && grep -q '@INITRD_LIVE@' "${GRUB}"; then
    ok "the live entry uses the live-build kernel and initrd placeholders"
else
    bad "the live menu entry no longer uses the live-build placeholders"
fi

if uncommented "${GRUB}" 'menuentry "FluorineOS (Safe Graphics / VM Software Render)"' &&
    uncommented "${GRUB}" 'systemd.setenv=WLR_RENDERER_ALLOW_SOFTWARE=1'; then
    ok "the Safe Graphics entry exists and forces software rendering"
else
    bad "the Safe Graphics entry is missing or no longer sets the software renderer"
fi

if grep -q 'if @ENABLE_INSTALL_MENU@; then' "${GRUB}" &&
    grep -q -- '--debian-installer none' "${AUTO_CONFIG}"; then
    ok "the installer menu is disabled on this live medium"
else
    bad "an installer boot entry is enabled or the debian-installer flag changed"
fi

if grep -q 'fwsetup' "${GRUB}" && grep -q 'grub_platform.*efi' "${GRUB}"; then
    ok "the UEFI firmware settings entry is present and EFI-gated"
else
    bad "the Utilities submenu no longer offers EFI firmware settings"
fi

if grep -q 'if @ENABLE_MEMTEST@; then' "${GRUB}"; then
    ok "the memory diagnostic entry is build-flag gated"
else
    bad "the memory diagnostic entry is no longer gated by its build flag"
fi

if ! grep -qE '^[[:space:]]*set timeout=0' "${GRUB}" &&
    ! grep -qE '^[[:space:]]*set timeout=0' "${GRUB_CONFIG}"; then
    ok "the menu does not force an unbounded or zero-second timeout"
else
    bad "the GRUB timeout is forced to 0, which changes the documented default behaviour"
fi

# --- B. Kernel and initialization ----------------------------------------

bootappend=$(sed -n 's/.*--bootappend-live "\(.*\)".*/\1/p' "${AUTO_CONFIG}" | head -n 1)
missing_params=""
for param in \
    'boot=live' \
    'components' \
    'quiet' \
    'splash'; do
    case " ${bootappend} " in
        *" ${param} "*) ;;
        *) missing_params="${missing_params} ${param}" ;;
    esac
done

if [ -n "${bootappend}" ] && [ -z "${missing_params}" ]; then
    ok "the live command line carries every documented boot parameter"
else
    bad "live boot parameters missing or unreadable:${missing_params:- (none parsed)}"
fi

case " ${bootappend} " in
    *" nvidia_drm."*|*" systemd.setenv=WLR_RENDERER_ALLOW_SOFTWARE=1 "*)
        bad "normal boot enables a hardware-specific parameter or software rendering"
        ;;
    *)
        ok "normal boot does not force NVIDIA parameters or software rendering"
        ;;
esac

if [ -n "${bootappend}" ] && [[ " ${bootappend} " != *" persistence "* ]]; then
    ok "the live command line asks for no persistence"
else
    bad "the live command line enables persistence, which docs/LIVE.md says is unsupported"
fi

if grep -qx 'linux-image-amd64' "${LISTS}/base.list.chroot"; then
    ok "the image ships the Debian amd64 kernel"
else
    bad "the amd64 kernel package is missing from base.list.chroot"
fi

live_packages=""
for package in live-boot live-config live-config-systemd; do
    grep -qx "${package}" "${LISTS}/installer.list.chroot" ||
        live_packages="${live_packages} ${package}"
done
if [ -z "${live_packages}" ]; then
    ok "the live boot packages are installed on the medium"
else
    bad "live boot packages missing:${live_packages}"
fi

if grep -q 'live-boot' "${INCLUDES}/etc/calamares/modules/packages.conf" &&
    grep -q 'live-config' "${INCLUDES}/etc/calamares/modules/packages.conf" &&
    grep -q 'calamares' "${INCLUDES}/etc/calamares/modules/packages.conf"; then
    ok "the installer removes the live and installer packages from the target"
else
    bad "packages.conf no longer removes the live and installer packages"
fi

if grep -q 'ALGO=zstd' "${HOOKS}/0300-zram.hook.chroot" &&
    grep -q 'PERCENT=50' "${HOOKS}/0300-zram.hook.chroot" &&
    grep -q 'PRIORITY=100' "${HOOKS}/0300-zram.hook.chroot" &&
    grep -q '^vm.swappiness=180$' "${INCLUDES}/etc/sysctl.d/90-fluorine-zram.conf"; then
    ok "zram is configured for zstd, half of RAM, priority 100, and swappiness 180"
else
    bad "the zram policy no longer sets the documented algorithm, size, priority, and swappiness"
fi

# --- C. Desktop and session ----------------------------------------------

PROFILE="${INCLUDES}/etc/profile.d/zzz-flr-live-session.sh"
DROPIN="${INCLUDES}/etc/systemd/system/greetd.service.d/live-session.conf"

if grep -q '/run/live' "${PROFILE}" &&
    grep -q '/dev/tty1' "${PROFILE}" &&
    grep -q 'exec start-hyprland' "${PROFILE}" &&
    grep -q 'WAYLAND_DISPLAY' "${PROFILE}"; then
    ok "the live login shell starts the session on tty1 only"
else
    bad "the live session launcher no longer gates on /run/live, tty1, and a fresh Wayland display"
fi

if grep -qx 'ConditionPathExists=!/run/live' "${DROPIN}"; then
    ok "greetd stays out of the live session"
else
    bad "the greetd drop-in no longer skips the greeter on the live medium"
fi

if grep -qx 'vt = 7' "${INCLUDES}/etc/greetd/config.toml" &&
    grep -qx 'user = "_greetd"' "${INCLUDES}/etc/greetd/config.toml"; then
    ok "the installed-system greeter uses vt 7 and Debian's _greetd account"
else
    bad "greetd config.toml no longer uses vt 7 and _greetd"
fi

if grep -q -- '--cmd start-hyprland' "${INCLUDES}/usr/local/bin/fluorineos-greeter"; then
    ok "the greeter launches the session wrapper, not Hyprland directly"
else
    bad "the greeter no longer launches start-hyprland"
fi

# --- D. Hardware coverage -------------------------------------------------

missing_hardware=""
for package in \
    firmware-linux \
    firmware-intel-graphics \
    firmware-nvidia-graphics \
    firmware-iwlwifi \
    firmware-realtek \
    intel-microcode \
    amd64-microcode \
    wireless-regdb \
    wpasupplicant \
    pipewire-alsa \
    mesa-va-drivers \
    udisks2 \
    power-profiles-daemon \
    brightness-udev \
    orca; do
    grep -qx "${package}" "${LISTS}/hardware.list.chroot" ||
        missing_hardware="${missing_hardware} ${package}"
done
if [ -z "${missing_hardware}" ]; then
    ok "the hardware manifest covers firmware, microcode, audio, storage, power, and accessibility"
else
    bad "hardware packages missing:${missing_hardware}"
fi

missing_desktop=""
for package in \
    hyprland \
    hypridle \
    hyprlock \
    waybar \
    fuzzel \
    sway-notification-center \
    swaybg \
    grim \
    slurp \
    wl-clipboard \
    kitty \
    thunar \
    live-config-systemd; do
    if [ "${package}" = "live-config-systemd" ]; then
        grep -qx "${package}" "${LISTS}/installer.list.chroot" ||
            missing_desktop="${missing_desktop} ${package}"
        continue
    fi
    grep -qx "${package}" "${LISTS}/hyprland.list.chroot" ||
        missing_desktop="${missing_desktop} ${package}"
done
if [ -z "${missing_desktop}" ]; then
    ok "the desktop manifest covers the session, bar, notifications, wallpaper, launcher, terminal, and capture tools"
else
    bad "desktop packages missing:${missing_desktop}"
fi

if grep -qx 'network-manager' "${LISTS}/base.list.chroot" &&
    grep -qx 'pipewire-audio' "${LISTS}/base.list.chroot" &&
    grep -qx 'bluez' "${LISTS}/base.list.chroot"; then
    ok "networking, audio, and Bluetooth stacks are installed"
else
    bad "network-manager, pipewire-audio, or bluez is missing from base.list.chroot"
fi

# --- E. Live environment and permissions ---------------------------------

SUDOERS_HOOK="${HOOKS}/0400-live-calamares-polkit.hook.chroot"

if grep -q 'NOPASSWD: /usr/bin/calamares' "${SUDOERS_HOOK}" &&
    ! grep -q 'NOPASSWD: /usr/bin/env' "${SUDOERS_HOOK}" &&
    ! grep -q 'ALL=(ALL) NOPASSWD: ALL' "${SUDOERS_HOOK}"; then
    ok "passwordless sudo is scoped to the installer executable"
else
    bad "the live sudo rule grants more than /usr/bin/calamares"
fi

if grep -q 'chmod 0440' "${SUDOERS_HOOK}" &&
    grep -q 'visudo -cf' "${SUDOERS_HOOK}" &&
    grep -q 'WAYLAND_DISPLAY XDG_RUNTIME_DIR XDG_SESSION_TYPE' "${SUDOERS_HOOK}"; then
    ok "the live sudo rule is mode 0440, syntax-checked, and keeps only the Wayland variables"
else
    bad "the live sudo rule lost its mode, syntax check, or env_keep scope"
fi

ENTRY="${INCLUDES}/usr/local/share/applications/calamares.desktop"
if grep -qx 'Exec=sudo /usr/bin/calamares' "${ENTRY}" &&
    grep -qx 'Name=Install FluorineOS' "${ENTRY}"; then
    ok "the launcher entry runs the sanctioned installer path"
else
    bad "the installer launcher entry is missing or has the wrong command"
fi

CLEANUP="${INCLUDES}/usr/lib/fluorineos/installer-cleanup"
missing_cleanup=""
for path in \
    /etc/sudoers.d/99-fluorine-live-installer \
    /usr/local/share/applications/calamares.desktop \
    /etc/profile.d/zzz-flr-live-session.sh \
    /etc/systemd/system/greetd.service.d/live-session.conf \
    /etc/calamares; do
    grep -qF -- "${path}" "${CLEANUP}" ||
        missing_cleanup="${missing_cleanup} ${path}"
done
if [ -z "${missing_cleanup}" ]; then
    ok "installer-cleanup removes every live-only path"
else
    bad "installer-cleanup leaves live-only paths on the target:${missing_cleanup}"
fi

if grep -q 'refusing to run without --installed-target' "${CLEANUP}"; then
    ok "the cleanup refuses to run against a live session"
else
    bad "installer-cleanup no longer requires the installed-target confirmation"
fi

# --- F. Failure readiness and tooling ------------------------------------

if grep -q '@ENABLE_VERIFY_CHECKSUMS@' "${GRUB}" &&
    grep -q 'Verify integrity of the boot medium' "${GRUB}"; then
    ok "a checksum-verification entry exists behind the live-build flag"
else
    bad "the boot medium integrity entry is missing"
fi

if [ -f "${EVIDENCE}" ] && [ -x "${EVIDENCE}" ]; then
    ok "the live-boot evidence collector is present and executable"
else
    bad "scripts/validation/live-boot-evidence.sh is missing or not executable"
fi

if grep -q 'set -euo pipefail' "${EVIDENCE}" &&
    grep -q 'outside the source repository' "${EVIDENCE}"; then
    ok "the evidence collector uses strict mode and refuses to write into the repository"
else
    bad "the evidence collector lost strict mode or its outside-repository guard"
fi

if ! { grep -vE '^[[:space:]]*#' "${EVIDENCE}" |
    grep -qE '(^|[(|;&])[[:space:]]*sudo([[:space:]]|$)'; }; then
    ok "the evidence collector never invokes sudo"
else
    bad "the evidence collector invokes sudo; it must stay read-only and unprivileged"
fi

if [ -f "${MATRIX}" ]; then
    ok "the live boot validation matrix is present"
else
    bad "docs/LIVE_BOOT_VALIDATION.md is missing"
fi

if grep -q 'LIVE_BOOT_VALIDATION.md' "${REPO}/docs/INDEX.md" &&
    grep -q 'LIVE_BOOT_VALIDATION.md' "${REPO}/docs/LIVE.md"; then
    ok "the matrix is linked from the documentation index and the live guide"
else
    bad "docs/LIVE_BOOT_VALIDATION.md is not linked from INDEX.md and LIVE.md"
fi

if command -v python3 >/dev/null 2>&1; then
    matrix_report=$(python3 - "${MATRIX}" <<'PY'
import re
import sys

path = sys.argv[1]
try:
    text = open(path, encoding="utf-8").read()
except OSError as error:
    print(f"unreadable:{error}")
    raise SystemExit(0)

required_headers = [
    "Test ID", "Test name", "Preconditions", "Procedure",
    "Expected result", "Actual result", "Pass/Fail",
    "Severity if failed", "Evidence",
]
allowed_severity = {"Critical", "High", "Medium", "Low"}

headers = [line for line in text.splitlines() if line.startswith("| Test ID |")]
if not headers:
    print("no_header")
else:
    cells = [cell.strip() for cell in headers[0].strip().strip("|").split("|")]
    missing = [name for name in required_headers if name not in cells]
    if missing:
        print("missing_columns:" + ",".join(missing))
    if len(cells) != 9:
        print(f"bad_header_columns:{len(cells)}")

rows = []
for line in text.splitlines():
    if not line.startswith("| LB"):
        continue
    cells = [cell.strip() for cell in re.split(r"(?<!\\)\|", line.strip())[1:-1]]
    rows.append(cells)

if not rows:
    print("no_rows")

seen = set()
for cells in rows:
    if len(cells) != 9:
        print(f"bad_columns:{cells[0] if cells else '?'}:{len(cells)}")
        continue
    test_id = cells[0]
    if not re.match(r"^LB[A-F]-[0-9]{2}$", test_id):
        print(f"bad_id:{test_id}")
    if test_id in seen:
        print(f"duplicate:{test_id}")
    seen.add(test_id)
    if cells[7] not in allowed_severity:
        print(f"bad_severity:{test_id}:{cells[7]}")

for letter in "ABCDEF":
    count = sum(1 for test_id in seen if test_id.startswith(f"LB{letter}-"))
    if count < 8:
        print(f"thin_category:{letter}:{count}")

for letter in "ABCDEF":
    pattern = rf"^## {letter}\. "
    if not re.search(pattern, text, re.M):
        print(f"missing_section:{letter}")

print(f"rows:{len(rows)}")
print(f"unique:{len(seen)}")
PY
)

    matrix_problems=$(printf '%s\n' "${matrix_report}" |
        grep -E '^(unreadable|no_header|missing_columns|bad_header_columns|no_rows|bad_columns|bad_id|duplicate|bad_severity|thin_category|missing_section):' || true)
    if [ -z "${matrix_problems}" ]; then
        ok "the matrix has all six categories, nine columns, unique IDs, and valid severities ($(printf '%s\n' "${matrix_report}" | sed -n 's/^rows://p' | head -1) tests)"
    else
        while IFS= read -r problem; do
            bad "matrix problem: ${problem}"
        done <<<"${matrix_problems}"
    fi
else
    printf 'SKIP  python3 is not installed; matrix structure not checked\n'
fi

# --- Documentation claims -------------------------------------------------

if grep -q 'No password is requested' "${REPO}/docs/LIVE.md" &&
    grep -q 'There is no persistence option' "${REPO}/docs/LIVE.md"; then
    ok "the live guide states the login and persistence limits the matrix tests"
else
    bad "docs/LIVE.md no longer states the login or persistence limitation"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
