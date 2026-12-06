#!/usr/bin/env bash
set -euo pipefail

# Release artifact parity checks.
#
# The image is assembled from config/packages.chroot, so the staged packages are
# the build's real input. Nothing in the repository compared those files with
# the image they produced, which is how v0.3.0 could ship fluorine-desktop
# 0.17.0 while the tree carried 0.18.13: a feature documented in this repository
# (theme switching) was absent from the published ISO with no failing check.
#
# This suite proves the guard that closes that gap: the staged-package manifest
# is read from the real .deb files, and inspect-artifact.sh refuses versions that
# do not match it. It also asserts the release workflow runs both steps after the
# image exists.
#
# Nothing here boots an image, needs root, or touches the network.
#
# Run: bash tests/validation/artifact-parity-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
MANIFEST="${REPO}/scripts/validation/staged-packages.sh"
INSPECT="${REPO}/scripts/validation/inspect-artifact.sh"
WORKFLOW="${REPO}/.github/workflows/build-iso.yml"
STAGED="${REPO}/config/packages.chroot"

TMP=$(mktemp -d /tmp/flr-artifact-parity.XXXXXX)
trap 'rm -rf "${TMP}"' EXIT

PASS=0
FAIL=0

# The executable bit is a fact about the commit, not about the checkout. A
# Windows or drvfs working tree reports every file as executable, so a
# filesystem test passed locally while CI refused the same commit. Ask the
# index first and fall back to the filesystem only outside a checkout.
index_mode() {
    local path=$1
    local relative=${path#"${REPO}/"}
    git -C "${REPO}" ls-files -s -- "${relative}" 2>/dev/null | awk 'NR == 1 {print $1}'
}

committed_executable() {
    local path=$1
    local mode
    mode=$(index_mode "${path}")
    if [ -n "${mode}" ]; then
        [ "${mode}" = "100755" ]
    else
        [ -x "${path}" ]
    fi
}

ok() {
    PASS=$((PASS + 1))
    printf 'PASS  %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL  %s\n' "$1"
}

# --- A. The manifest reads the staged packages -----------------------------

if committed_executable "${MANIFEST}"; then
    ok "the staged-package manifest is executable in the commit"
else
    bad "scripts/validation/staged-packages.sh is missing or not executable"
fi

mkdir -p "${TMP}/staged/debroot/DEBIAN" "${TMP}/staged/debroot/usr/share/doc/fixture"
cat >"${TMP}/staged/debroot/DEBIAN/control" <<'CONTROL'
Package: fluorine-fixture
Version: 1.2.3
Architecture: all
Maintainer: FluorineOS test <test@example.invalid>
Description: fixture component for the artifact parity suite
CONTROL
if dpkg-deb --build --root-owner-group "${TMP}/staged/debroot" \
    "${TMP}/staged/fluorine-fixture_1.2.3_all.deb" >"${TMP}/build.log" 2>&1; then
    ok "a fixture package was built for the manifest check"
else
    bad "dpkg-deb could not build the fixture package: $(tail -n 3 "${TMP}/build.log")"
fi

manifest_out=$(bash "${MANIFEST}" --staged-dir "${TMP}/staged" 2>&1) && manifest_rc=0 || manifest_rc=$?
if [ "${manifest_rc}" -eq 0 ] && [ "${manifest_out}" = "fluorine-fixture 1.2.3" ]; then
    ok "the manifest prints one \"package version\" line per staged package"
else
    bad "the manifest did not print the staged package (exit ${manifest_rc}): ${manifest_out}"
fi

mkdir -p "${TMP}/empty"
bash "${MANIFEST}" --staged-dir "${TMP}/empty" >"${TMP}/empty.out" 2>&1 && empty_rc=0 || empty_rc=$?
if [ "${empty_rc}" -ne 0 ] && grep -q 'no staged packages' "${TMP}/empty.out"; then
    ok "an empty staging directory is refused instead of printing nothing"
else
    bad "an empty staging directory was not refused (exit ${empty_rc})"
fi

if [ -d "${STAGED}" ] && bash "${MANIFEST}" 2>/dev/null |
    grep -q '^fluorine-desktop '; then
    ok "the repository's staged packages include the desktop component"
else
    bad "the repository's staged packages do not include fluorine-desktop"
fi

# --- B. The inspector refuses a mismatched component -----------------------

mkdir -p "${TMP}/root/etc" "${TMP}/root/var/lib/dpkg" "${TMP}/root/usr/share/calamares/branding"
printf 'NAME="FluorineOS"\nVERSION="0.3.0"\nVERSION_ID="0.3.0"\nPRETTY_NAME="FluorineOS 0.3.0"\n' \
    >"${TMP}/root/etc/os-release"
printf 'FluorineOS \\n \\l\n\n' >"${TMP}/root/etc/issue"
cat >"${TMP}/root/var/lib/dpkg/status" <<'STATUS'
Package: fluorine-desktop
Status: install ok installed
Priority: optional
Section: x11
Installed-Size: 1
Maintainer: FluorineOS <test@example.invalid>
Architecture: all
Version: 0.17.0
Description: fixture desktop component

Package: fluorine-artwork
Status: install ok installed
Priority: optional
Section: x11
Installed-Size: 1
Maintainer: FluorineOS <test@example.invalid>
Architecture: all
Version: 0.8.2
Description: fixture artwork component

Package: fluorine-keyring
Status: install ok installed
Priority: optional
Section: x11
Installed-Size: 1
Maintainer: FluorineOS <test@example.invalid>
Architecture: all
Version: 0.0.2
Description: fixture keyring component
STATUS
printf 'version: "0.3.0"\n' >"${TMP}/root/usr/share/calamares/branding/version.conf"

printf 'fluorine-desktop 0.18.13\nfluorine-artwork 0.9.3\nfluorine-keyring 0.0.4\n' \
    >"${TMP}/expected-newer.txt"

bash "${INSPECT}" --root "${TMP}/root" --expected-version 0.3.0 \
    --expected-packages "${TMP}/expected-newer.txt" >"${TMP}/mismatch.out" 2>&1 &&
    mismatch_rc=0 || mismatch_rc=$?
if [ "${mismatch_rc}" -ne 0 ] &&
    grep -q 'MISMATCH' "${TMP}/mismatch.out" &&
    grep -q 'fluorine-desktop' "${TMP}/mismatch.out"; then
    ok "an image older than the staged packages is refused"
else
    bad "a stale component was accepted (exit ${mismatch_rc}): $(tail -n 4 "${TMP}/mismatch.out")"
fi

printf 'fluorine-desktop 0.17.0\nfluorine-artwork 0.8.2\nfluorine-keyring 0.0.2\n' \
    >"${TMP}/expected-matching.txt"

bash "${INSPECT}" --root "${TMP}/root" --expected-version 0.3.0 \
    --expected-packages "${TMP}/expected-matching.txt" >"${TMP}/match.out" 2>&1 || true
if grep -q 'MATCH.* fluorine-desktop ' "${TMP}/match.out"; then
    ok "a component that matches the staged package is recorded as a match"
else
    bad "a matching component was not recorded as a match: $(tail -n 4 "${TMP}/match.out")"
fi

# --- C. The release workflow runs the guard after the image exists --------

live_gate_line=$(grep -n 'Verify the live system boots headless' "${WORKFLOW}" | head -n 1 | cut -d: -f1)
parity_line=$(grep -n 'Verify the image components match the staged packages' "${WORKFLOW}" | head -n 1 | cut -d: -f1)
upload_line=$(grep -n 'Upload the ISO as a workflow artifact' "${WORKFLOW}" | head -n 1 | cut -d: -f1)

if [ -n "${live_gate_line}" ] && [ -n "${parity_line}" ] && [ -n "${upload_line}" ] &&
    [ "${parity_line}" -gt "${live_gate_line}" ] && [ "${parity_line}" -lt "${upload_line}" ]; then
    ok "the release workflow checks parity after booting and before uploading"
else
    bad "the release workflow does not check package parity before upload"
fi

if grep -q 'staged-packages.sh' "${WORKFLOW}" &&
    grep -q -- '--expected-packages' "${WORKFLOW}" &&
    grep -q 'inspect-artifact.sh' "${WORKFLOW}"; then
    ok "the workflow feeds the staged manifest into the artifact inspector"
else
    bad "the workflow does not feed the staged manifest into the artifact inspector"
fi

# --- D. The documented release state matches the guard --------------------

if grep -q '0.17.0' "${REPO}/docs/KNOWN_ISSUES.md" &&
    grep -q 'staged' "${REPO}/docs/KNOWN_ISSUES.md"; then
    ok "known issues record the published image's older components"
else
    bad "docs/KNOWN_ISSUES.md does not record the published image's stale components"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
