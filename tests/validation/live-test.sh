#!/usr/bin/env bash
set -euo pipefail

# Live-environment product checks.
#
# The live medium has its own boot menu, autologin path, installer entry, and
# cleanup rules. These checks read the shipped configuration and assert the
# invariants that keep it distinct from the installed system: branded boot
# assets, one working installer entry, live shims removed from the target, and
# no dead desktop shortcut.
#
# Nothing here needs root, a network connection, or a booted system.
#
# Run: bash tests/validation/live-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
INCLUDES="${REPO}/config/includes.chroot"
THEME="${REPO}/config/bootloaders/grub-pc/live-theme/theme.txt"
BANNER="${REPO}/config/bootloaders/grub-pc/live-theme/fluorine-banner.png"
CLEANUP="${INCLUDES}/usr/lib/fluorineos/installer-cleanup"
CAL="${INCLUDES}/etc/calamares"
PASS=0
FAIL=0

DESKTOP=""
for candidate in "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -d "${candidate}/skel" ]; then
        DESKTOP=${candidate}
        break
    fi
done

ok() {
    PASS=$((PASS + 1))
    printf 'PASS  %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL  %s\n' "$1"
}

skip() {
    printf 'SKIP  %s\n' "$1"
}

# --- Boot menu ------------------------------------------------------------

if grep -qx 'title-text: ""' "${THEME}" 2>/dev/null; then
    ok "the boot menu leaves the supplied FluorineOS banner unobscured"
else
    bad "the boot menu title will overlay the FluorineOS banner"
fi

if [ -s "${BANNER}" ] &&
    grep -qx 'desktop-color: "#000000"' "${THEME}" &&
    grep -q 'file = "fluorine-banner.png"' "${THEME}" &&
    ! grep -q 'desktop-image: "../splash.png"' "${THEME}"; then
    ok "the live GRUB theme uses the FluorineOS banner on a black canvas"
else
    bad "the live GRUB theme is missing its banner or still uses Debian splash artwork"
fi

if grep -q 'Live Boot Menu with GRUB' "${THEME}" 2>/dev/null; then
    bad "the generic GRUB menu title is still present"
else
    ok "the generic GRUB menu title is removed"
fi

if grep -q 'selected_item_color= "#b4f03a"' "${THEME}" 2>/dev/null &&
    grep -q 'item_color = "#6e7681"' "${THEME}" 2>/dev/null; then
    ok "the boot menu uses the design tokens"
else
    bad "the boot menu does not use the AMOLED design tokens"
fi

# --- Installer entry ------------------------------------------------------

ENTRY="${INCLUDES}/usr/local/share/applications/calamares.desktop"

if grep -qx 'Exec=sudo /usr/bin/calamares' "${ENTRY}" 2>/dev/null &&
    grep -qx 'Name=Install FluorineOS' "${ENTRY}" 2>/dev/null; then
    ok "the live launcher entry runs the sanctioned installer path"
else
    bad "the live launcher entry is missing or has the wrong command"
fi

if [ -e "${INCLUDES}/etc/skel/Desktop/install-fluorineos.desktop" ]; then
    bad "a desktop shortcut is still shipped; Hyprland draws no desktop icons"
else
    ok "no unreachable desktop shortcut is shipped"
fi

if grep -q '/usr/local/share/applications/calamares.desktop' "${CLEANUP}" 2>/dev/null &&
    grep -q '/etc/profile.d/zzz-flr-live-session.sh' "${CLEANUP}" 2>/dev/null &&
    grep -q '/etc/systemd/system/greetd.service.d/live-session.conf' "${CLEANUP}" 2>/dev/null; then
    ok "installer-cleanup removes the launcher entry and live shims"
else
    bad "installer-cleanup leaves live installer material on the target"
fi

# --- Live session ---------------------------------------------------------

PROFILE="${INCLUDES}/etc/profile.d/zzz-flr-live-session.sh"
DROPIN="${INCLUDES}/etc/systemd/system/greetd.service.d/live-session.conf"

if grep -q '/run/live' "${PROFILE}" 2>/dev/null &&
    grep -q 'start-hyprland' "${PROFILE}" 2>/dev/null &&
    grep -q 'ConditionPathExists=!/run/live' "${DROPIN}" 2>/dev/null; then
    ok "live autologin starts the desktop while greetd stays inactive"
else
    bad "the live autologin path and the greetd condition disagree"
fi

if grep -q 'live-config' "${REPO}/config/package-lists/installer.list.chroot" 2>/dev/null &&
    grep -q 'live-config' "${CAL}/modules/packages.conf" 2>/dev/null &&
    grep -q 'live-boot' "${CAL}/modules/packages.conf" 2>/dev/null; then
    ok "live packages are installed for the medium and removed from the target"
else
    bad "the live package set or its removal is incomplete"
fi

if [ -n "${DESKTOP}" ]; then
    if grep -q '/run/live' "${DESKTOP}/bin/flr-ctl" 2>/dev/null &&
        grep -q 'exec sudo /usr/bin/calamares' "${DESKTOP}/bin/flr-ctl" 2>/dev/null; then
        ok "the system menu gates the installer on the live medium"
    else
        bad "the system menu installer entry is not live-gated"
    fi

    if grep -q '"SUPER", "ESCAPE"' "${DESKTOP}/bin/flr-welcome" 2>/dev/null &&
        grep -q 'Install FluorineOS' "${DESKTOP}/bin/flr-welcome" 2>/dev/null &&
        grep -q 'LIVE_MARKER' "${DESKTOP}/bin/flr-welcome" 2>/dev/null; then
        ok "the first-login window names the system menu and the installer"
    else
        bad "the first-login window does not mention the launcher"
    fi
else
    skip "desktop repository not found; menu and hint checks not run"
fi

# --- Documentation --------------------------------------------------------

if [ -f "${REPO}/docs/LIVE.md" ]; then
    ok "live behaviour is documented in docs/LIVE.md"
else
    bad "docs/LIVE.md is missing"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
