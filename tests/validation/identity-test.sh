#!/usr/bin/env bash
set -euo pipefail

# System identity validation.
#
# Version, base, desktop, architecture, support links, and login identity must
# come from the generated version and from standard system interfaces. These
# checks read the shipped configuration and assert that every surface agrees
# with os-release instead of carrying a second copy of the values.
#
# Nothing here needs root, a network connection, or a running system.
#
# Run: bash tests/validation/identity-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
HOOK="${REPO}/config/hooks/normal/0100-branding.hook.chroot"
GREETER="${REPO}/config/includes.chroot/usr/local/bin/fluorineos-greeter"
VERSIONING="${REPO}/docs/VERSIONING.md"
PASS=0
FAIL=0

DESKTOP=""
ARTWORK=""
for candidate in "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -d "${candidate}/bin" ]; then
        DESKTOP=${candidate}
        break
    fi
done
for candidate in "${REPO}/../fluorine-artwork" \
    "${REPO}/../../../fluorine-workspace/fluorine-artwork"; do
    if [ -d "${candidate}/skel" ]; then
        ARTWORK=${candidate}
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

# --- Generated identity ---------------------------------------------------

if grep -qx 'VERSION_CODENAME=trixie' "${HOOK}" 2>/dev/null &&
    grep -qx "VERSION_ID=\"\${version}\"" "${HOOK}" 2>/dev/null; then
    ok "os-release reports the version and the trixie base"
else
    bad "os-release does not expose VERSION_ID and VERSION_CODENAME"
fi

if grep -q 'DOCUMENTATION_URL="https://github.com/FluorineOS/fluorine/tree/main/docs"' \
    "${HOOK}" 2>/dev/null; then
    ok "os-release carries a documentation URL"
else
    bad "os-release has no documentation URL"
fi

if grep -q '/usr/share/fluorineos/version' "${HOOK}" 2>/dev/null &&
    grep -q 'read_version' "${HOOK}" 2>/dev/null; then
    ok "identity values are read from the generated version file"
else
    bad "the branding hook does not read the generated version"
fi

if grep -q 'FluorineOS %s' "${HOOK}" 2>/dev/null; then
    ok "/etc/issue includes the release version"
else
    bad "/etc/issue does not include the release version"
fi

# --- Login screen ---------------------------------------------------------

if grep -q '/usr/share/fluorineos/version' "${GREETER}" 2>/dev/null &&
    grep -q "FluorineOS \${version}" "${GREETER}" 2>/dev/null; then
    ok "the login screen names the installed version"
else
    bad "the login screen does not read the release version"
fi

# --- Settings and diagnostics ---------------------------------------------

if [ -n "${DESKTOP}" ]; then
    SETTINGS="${DESKTOP}/bin/flr-settings"
    DOCTOR="${DESKTOP}/bin/flr-doctor"

    for field in Version 'Debian base' Desktop Architecture Hostname; do
        if grep -q "\"${field}\"" "${SETTINGS}" 2>/dev/null; then
            ok "the settings summary reports ${field}"
        else
            bad "the settings summary does not report ${field}"
        fi
    done

    if grep -q 'DOCUMENTATION_URL' "${SETTINGS}" 2>/dev/null &&
        grep -q 'ISSUES_URL' "${SETTINGS}" 2>/dev/null; then
        ok "the settings summary lists documentation and issue links"
    else
        bad "the settings summary has no documentation or issue links"
    fi

    if grep -q 'Update status is not cached' "${SETTINGS}" 2>/dev/null; then
        ok "the settings panel does not claim an unverified update status"
    else
        bad "the settings panel presents update status without a check"
    fi

    if grep -q 'Debian base' "${DOCTOR}" 2>/dev/null &&
        grep -q 'Architecture' "${DOCTOR}" 2>/dev/null; then
        ok "diagnostics report the Debian base and architecture"
    else
        bad "diagnostics omit the Debian base or architecture"
    fi
else
    skip "desktop repository not found; settings and diagnostics not checked"
fi

if [ -n "${ARTWORK}" ]; then
    if grep -q '"type": "os"' "${ARTWORK}/skel/.config/fastfetch/config.jsonc" 2>/dev/null &&
        ! grep -q '"format": "FluorineOS"' "${ARTWORK}/skel/.config/fastfetch/config.jsonc" 2>/dev/null; then
        ok "fastfetch reads the OS name and version from os-release"
    else
        bad "fastfetch suppresses the OS version"
    fi

    if grep -q 'supportUrl:.*/tree/main/docs' \
        "${ARTWORK}/calamares/branding/fluorineos/branding.desc" 2>/dev/null; then
        ok "Calamares support links to the documentation"
    else
        bad "Calamares support link does not point at the documentation"
    fi
else
    skip "artwork repository not found; fastfetch and installer branding not checked"
fi

# --- Documentation --------------------------------------------------------

if grep -q 'VERSION_CODENAME' "${VERSIONING}" 2>/dev/null &&
    grep -q 'DOCUMENTATION_URL' "${VERSIONING}" 2>/dev/null; then
    ok "docs/VERSIONING.md documents the new identity fields"
else
    bad "docs/VERSIONING.md does not list the new identity fields"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
