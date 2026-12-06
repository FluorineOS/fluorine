#!/usr/bin/env bash
set -euo pipefail

# Release consistency checks.
#
# A release is one version number that has to appear identically in the image
# metadata, the installer branding, the console banner, the tag, and the public
# README. This suite compares them against VERSION, which is the single source
# of truth, and checks that the release workflow describes the boot chain the
# build actually produces.
#
# Internal contradictions FAIL. Public drift, such as a README that still
# advertises the previous release or tags that have not caught up with a VERSION
# bump in progress, is a WARNING: it must be resolved before publishing, but it
# is the expected state between a code change and a release.
#
# Run: bash tests/validation/release-consistency-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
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

warn() {
    printf 'WARN  %s\n' "$1"
}

version=$(cat "${REPO}/VERSION" 2>/dev/null || true)

if [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    ok "VERSION is a semantic version (${version})"
else
    bad "VERSION is not a semantic version: '${version}'"
fi

# The image identity is generated, not written twice. auto/config publishes
# VERSION into the chroot and the branding hook reads it, so /etc/os-release and
# /etc/issue cannot lag a bump. A semver literal in the hook is the exact defect
# this arrangement removes, so its return is a failure.
hook="${REPO}/config/hooks/normal/0100-branding.hook.chroot"
generated=/usr/share/fluorineos/version

if grep -qF "${generated}" "${hook}"; then
    ok "the branding hook reads the generated version file"
else
    bad "the branding hook does not read ${generated}"
fi

if grep -qF "version_file=${generated}" "${hook}"; then
    ok "the generated path matches the one auto/config writes"
else
    bad "the hook reads a different path than auto/config writes"
fi

# A bare MAJOR.MINOR.PATCH token only: the loopback addresses in the hosts
# block would otherwise read as versions.
hardcoded=$(grep -oE '(^|[^0-9.])[0-9]+\.[0-9]+\.[0-9]+([^0-9.]|$)' "${hook}" | head -n 1 || true)
if [ -z "${hardcoded}" ]; then
    ok "the branding hook carries no hardcoded version"
else
    bad "the branding hook still hardcodes ${hardcoded}"
fi

if grep -qF 'config/includes.chroot/usr/share/fluorineos/version' "${REPO}/auto/config"; then
    ok "auto/config publishes VERSION into the build chroot"
else
    bad "auto/config does not write the generated version file"
fi

if grep -qF '/config/includes.chroot/usr/share/fluorineos/version' "${REPO}/.gitignore"; then
    ok "the generated version file is gitignored"
else
    bad "the generated version file could be committed"
fi

if grep -qF '=~ ^[0-9]+\.[0-9]+\.[0-9]+$' "${hook}"; then
    ok "the hook validates the version it reads"
else
    bad "the hook does not validate the generated version"
fi

ARTWORK=""
for candidate in "${REPO}/.audit/repos/fluorine-artwork" \
    "${REPO}/../fluorine-artwork" \
    "${REPO}/../../../fluorine-workspace/fluorine-artwork"; do
    if [ -d "${candidate}/calamares" ]; then
        ARTWORK="${candidate}"
        break
    fi
done

if [ -n "${ARTWORK}" ]; then
    branding="${ARTWORK}/calamares/branding/fluorineos/branding.desc"
    branding_version=$(sed -n 's/^[[:space:]]*version:[[:space:]]*//p' "${branding}" | head -n 1 || true)
    branding_short=$(sed -n 's/^[[:space:]]*shortVersion:[[:space:]]*//p' "${branding}" | head -n 1 || true)
    branding_name=$(sed -n 's/^[[:space:]]*versionedName:[[:space:]]*//p' "${branding}" | head -n 1 || true)

    if [ "${branding_version}" = "${version}" ]; then
        ok "installer branding matches VERSION (${version})"
    else
        bad "branding.desc version is ${branding_version:-nothing} while VERSION is ${version}"
    fi

    if [ "${branding_short}" = "${version}" ]; then
        ok "installer shortVersion matches VERSION"
    else
        bad "branding.desc shortVersion is ${branding_short:-nothing}"
    fi

    if [ "${branding_name}" = "FluorineOS ${version}" ]; then
        ok "installer versionedName is consistent"
    else
        bad "branding.desc versionedName is '${branding_name:-nothing}'"
    fi
else
    printf 'SKIP  artwork checkout not present; branding not compared\n'
fi

# Tags are the release identity. A malformed tag cannot be built by the workflow,
# which resolves the version from it.
if git -C "${REPO}" rev-parse --git-dir >/dev/null 2>&1; then
    malformed=""
    for tag in $(git -C "${REPO}" tag); do
        [[ "${tag}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || malformed="${malformed} ${tag}"
    done

    if [ -z "${malformed}" ]; then
        ok "every tag follows vMAJOR.MINOR.PATCH"
    else
        bad "tags that the build cannot resolve a version from:${malformed}"
    fi

    latest=$(git -C "${REPO}" tag --list 'v*' --sort=-v:refname | head -n 1)
    if [ "${latest}" = "v${version}" ]; then
        ok "the newest tag matches VERSION (${latest})"
    else
        warn "newest tag is ${latest:-none} while VERSION is ${version}: tag before publishing"
    fi
else
    printf 'SKIP  not a git checkout; tags not inspected\n'
fi

# The README is the public download contract, and it points at the newest
# published release rather than at the next VERSION. Its rule is therefore
# README == newest tag; a README behind the tag sends users to a missing file.
# shellcheck disable=SC2016
readme_version=$(sed -n 's/^| Release version | `\([0-9][0-9.]*\)` |$/\1/p' "${REPO}/README.md" | head -n 1 || true)
if [ -z "${latest:-}" ]; then
    warn "no release tag exists yet; README cannot be compared with one"
elif [ "${readme_version}" = "${latest#v}" ]; then
    ok "README download table matches the newest release (${latest})"
else
    warn "README advertises ${readme_version:-nothing} while the newest tag is ${latest}"
fi

# The published SHA-256 must be a full 64-character lowercase hexadecimal
# digest, and it must equal the canonical digest of the release it describes.
# A truncated or corrupted digest fails both checks; it can never pass while
# the surrounding prose looks consistent.
release_sha256_expected="f6668c7f866b2cafa14e86114dc0ef1c8e6b405fd63fd65460fde2ea8997ba7c"
release_sha256_published=$(sed -n 's/^| SHA-256 | `\([^`]*\)` |$/\1/p' "${REPO}/README.md" | head -n 1 || true)

if [[ "${release_sha256_published}" =~ ^[a-f0-9]{64}$ ]]; then
    ok "the published SHA-256 is a full 64-character hexadecimal digest"
else
    bad "the published SHA-256 '${release_sha256_published:-nothing}' is not a 64-character hexadecimal digest"
fi

if [ "${release_sha256_published}" = "${release_sha256_expected}" ]; then
    ok "the published SHA-256 matches the canonical release digest"
else
    bad "the published SHA-256 '${release_sha256_published:-nothing}' does not match the canonical release digest ${release_sha256_expected}"
fi

# The release workflow derives the image version from the tag and verifies the
# checksum it publishes; without both, an artifact can reach a release page
# without the identity the rest of the project assumes.
workflow="${REPO}/.github/workflows/build-iso.yml"
if grep -q 'GITHUB_REF_TYPE' "${workflow}" && grep -q 'sha256sum -c' "${workflow}"; then
    ok "the release workflow derives the version from the tag and verifies the checksum"
else
    bad "the release workflow does not tie the image version to the tag and checksum"
fi

# The published notes must describe the boot chain the build produces. The image
# is deliberately unsigned, so a release body that promises a shim contradicts
# auto/config and bootloader.conf. The phrase is matched exactly: the corrected
# notes mention that there is no shim, and a looser pattern would flag them.
#
# The workflow now takes the body from docs/RELEASE_NOTES_<version>.md, so the
# text to check is the file the tag would publish, not the workflow that
# assembles it.
notes_source="${REPO}/docs/RELEASE_NOTES_${version}.md"
[ -f "${notes_source}" ] || notes_source="${REPO}/docs/RELEASE_NOTES_GENERIC.md"
[ -f "${notes_source}" ] || notes_source="${workflow}"

if grep -q 'shim-based' "${notes_source}"; then
    bad "release notes claim a shim-based boot path that the image does not build"
else
    ok "release notes do not promise a shim-based boot path"
fi

if grep -qF 'Secure Boot must be' "${notes_source}"; then
    ok "release notes state the Secure Boot requirement"
else
    bad "release notes do not tell the user Secure Boot has to be disabled"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
