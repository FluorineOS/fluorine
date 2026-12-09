#!/usr/bin/env bash
set -euo pipefail

# Offline-safety validation.
#
# FluorineOS must boot, log in, and run its local desktop without a network.
# These checks read the shipped configuration and assert the invariants that
# keep it that way: no connectivity waits in startup, no runtime download of
# appearance assets, an installer that never refreshes a remote package index,
# and package tools that stop with a clear message instead of failing halfway.
#
# Nothing here needs root, a network connection, or a running system.
#
# Run: bash tests/validation/offline-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
CAL="${REPO}/config/includes.chroot/etc/calamares"
HOOKS="${REPO}/config/hooks/normal"
DOC="${REPO}/docs/OFFLINE.md"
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

# --- Installer ------------------------------------------------------------

if grep -qx 'update_db: false' "${CAL}/modules/packages.conf" 2>/dev/null; then
    ok "the installer never refreshes a remote package index"
else
    bad "packages.conf must keep update_db: false"
fi

if grep -Eq '^[[:space:]]*-[[:space:]]*networkcfg[[:space:]]*$' \
    "${CAL}/settings.conf" 2>/dev/null; then
    bad "networkcfg is in the installer sequence; it copies live Wi-Fi keys"
else
    ok "the installer sequence has no networkcfg step"
fi

if grep -Eq 'https?://' "${CAL}/modules/packages.conf" 2>/dev/null; then
    bad "packages.conf references a remote repository or mirror"
else
    ok "the installer package step names no remote source"
fi

# --- Startup --------------------------------------------------------------

if grep -rInE 'NetworkManager-wait-online|nm-online|systemd-networkd-wait-online' \
    "${HOOKS}" "${REPO}/config/includes.chroot/usr/local/bin" 2>/dev/null |
    grep -q .; then
    bad "startup enables a wait-online unit"
else
    ok "no startup script waits for connectivity"
fi

if [ -z "${DESKTOP}" ]; then
    skip "desktop repository not found; session checks not run"
else
    if grep -rInE 'NetworkManager-wait-online|nm-online|wait-online' \
        "${DESKTOP}/skel" "${DESKTOP}/bin" 2>/dev/null | grep -q .; then
        bad "the desktop waits for connectivity"
    else
        ok "the desktop session starts without waiting for the network"
    fi

    if grep -rIn 'http' "${DESKTOP}/skel" 2>/dev/null | grep -q .; then
        bad "a shipped desktop configuration fetches a remote URL"
    else
        ok "no shipped desktop configuration references a remote URL"
    fi

    if grep -Eq '"format-disconnected": "(OFF|OFFLINE)"' \
        "${DESKTOP}/skel/.config/waybar/config.jsonc" 2>/dev/null; then
        ok "the bar labels a disconnected session explicitly"
    else
        bad "the bar has no explicit disconnected label"
    fi

    if grep -q 'no default network route' "${DESKTOP}/bin/flr-update" 2>/dev/null &&
        grep -q 'network_route' "${DESKTOP}/bin/flr-update" 2>/dev/null; then
        ok "flr-update refuses to start apt without a default route"
    else
        bad "flr-update has no offline preflight"
    fi

    if grep -q 'def network_route' "${DESKTOP}/bin/flr-store" 2>/dev/null &&
        grep -q 'needs connectivity to download' "${DESKTOP}/bin/flr-store" 2>/dev/null; then
        ok "flr-store reports a missing route before installing"
    else
        bad "flr-store has no offline install guard"
    fi
fi

# --- Documentation --------------------------------------------------------

if [ -f "${DOC}" ]; then
    ok "offline behaviour is documented in docs/OFFLINE.md"
else
    bad "docs/OFFLINE.md is missing"
fi

if grep -q 'Performs no network access' "${REPO}/docs/INSTALL.md" 2>/dev/null; then
    ok "INSTALL.md states that the installer performs no network access"
else
    bad "INSTALL.md no longer states the installer is offline"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
