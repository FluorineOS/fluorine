#!/usr/bin/env bash
set -euo pipefail

# Release verifier tests.
#
# Every case runs the real script against small synthetic files in a temporary
# directory. No ISO is built, inspected, or booted, and nothing outside the
# temporary directory is touched.
#
# Run: bash tests/validation/release-verify-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
VERIFY="${REPO}/scripts/release-verify.sh"
VERSION=0.4.0
ARCH=amd64
ISO="FluorineOS-${VERSION}-${ARCH}.iso"

PASS=0
FAIL=0

ok() {
    PASS=$((PASS + 1))
    printf 'PASS  %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL  %s: %s\n' "$1" "$2"
}

WORK=$(mktemp -d)
trap 'rm -rf -- "${WORK}"' EXIT

# make_release DIR [CONTENT]
# A synthetic artifact that stands in for an ISO: the checksum logic does not
# care what the bytes are, and the test must not need a real image.
make_release() {
    local dir=$1
    local content=${2:-"synthetic image payload"}
    mkdir -p "${dir}"
    printf '%s\n' "${content}" >"${dir}/${ISO}"
    printf 'fluorine_version=%s\ngit_commit=0123456789abcdef0123456789abcdef01234567\ngit_dirty=no\nstaged_packages=fluorine-desktop=0.17.3 fluorine-artwork=0.8.4 fluorine-keyring=0.0.2\n' \
        "${VERSION}" >"${dir}/build-info.txt"
    bash "${VERIFY}" generate --dir "${dir}" --version "${VERSION}" >/dev/null 2>&1 || true
}

# expect NAME EXPECTED_RC NEEDLE COMMAND...
# NEEDLE may be empty when only the exit status matters.
expect() {
    local name=$1
    local expected_rc=$2
    local needle=$3
    shift 3

    local output rc=0
    output=$("$@" 2>&1) || rc=$?

    if [ "${rc}" -ne "${expected_rc}" ]; then
        tail_text=$(printf '%s' "${output}" | tail -n 2 | tr '\n' ' ')
        bad "${name}" "exit ${rc}, expected ${expected_rc}: ${tail_text}"
        return
    fi

    if [ -n "${needle}" ] && ! printf '%s' "${output}" | grep -qF -- "${needle}"; then
        bad "${name}" "output does not contain '${needle}'"
        return
    fi

    ok "${name}"
}

# --- valid ------------------------------------------------------------------

case_valid="${WORK}/valid"
make_release "${case_valid}"
expect "a valid release passes" 0 "checksum matches" \
    bash "${VERIFY}" verify --dir "${case_valid}" --version "${VERSION}"
expect "a valid release reports its provenance" 0 "provenance records the expected version" \
    bash "${VERIFY}" verify --dir "${case_valid}" --version "${VERSION}"

# --- checksum mismatch ------------------------------------------------------

case_tamper="${WORK}/tamper"
make_release "${case_tamper}"
printf 'tampered payload\n' >"${case_tamper}/${ISO}"
expect "a modified artifact fails verification" 1 "checksum mismatch" \
    bash "${VERIFY}" verify --dir "${case_tamper}" --version "${VERSION}"

# --- missing artifact -------------------------------------------------------

case_missing="${WORK}/missing"
make_release "${case_missing}"
rm -f -- "${case_missing}/${ISO}"
expect "a missing artifact is reported" 1 "the expected artifact is missing" \
    bash "${VERIFY}" verify --dir "${case_missing}" --version "${VERSION}"

case_manifest_missing="${WORK}/no-manifest"
mkdir -p "${case_manifest_missing}"
printf 'payload\n' >"${case_manifest_missing}/${ISO}"
expect "a missing manifest is reported" 1 "the checksum manifest is missing" \
    bash "${VERIFY}" verify --dir "${case_manifest_missing}" --version "${VERSION}"

# --- malformed manifest -----------------------------------------------------

case_malformed="${WORK}/malformed"
mkdir -p "${case_malformed}"
printf 'payload\n' >"${case_malformed}/${ISO}"
{
    printf '0000  %s\n' "${ISO}"
    printf '%s\n' "$(printf '%064d' 0)"
    printf '%s  /etc/passwd\n' "$(printf '%064d' 0)"
    printf '%s  ../escape.iso\n' "$(printf '%064d' 0)"
} >"${case_malformed}/${ISO}.sha256"
expect "malformed manifest lines are rejected" 1 "malformed manifest line" \
    bash "${VERIFY}" verify --dir "${case_malformed}" --version "${VERSION}"

case_empty_manifest="${WORK}/empty-manifest"
mkdir -p "${case_empty_manifest}"
printf 'payload\n' >"${case_empty_manifest}/${ISO}"
printf '# only a comment\n\n' >"${case_empty_manifest}/${ISO}.sha256"
expect "a manifest with no entries is rejected" 1 "lists no entries" \
    bash "${VERIFY}" verify --dir "${case_empty_manifest}" --version "${VERSION}"

# --- duplicate entries ------------------------------------------------------

case_duplicate="${WORK}/duplicate"
make_release "${case_duplicate}"
# Copy through a second file: `cat f >> f` is refused by coreutils, and the
# duplicate has to be a real second line, not a redirection artifact.
cp -- "${case_duplicate}/${ISO}.sha256" "${WORK}/duplicate-line.tmp"
cat -- "${WORK}/duplicate-line.tmp" >>"${case_duplicate}/${ISO}.sha256"
expect "duplicate manifest entries are rejected" 1 "duplicate manifest entry" \
    bash "${VERIFY}" verify --dir "${case_duplicate}" --version "${VERSION}"

# --- empty artifact ---------------------------------------------------------

case_empty="${WORK}/empty"
mkdir -p "${case_empty}"
: >"${case_empty}/${ISO}"
bash "${VERIFY}" generate --dir "${case_empty}" --version "${VERSION}" >/dev/null 2>&1 || true
expect "an empty artifact is rejected" 1 "listed artifact is empty" \
    bash "${VERIFY}" verify --dir "${case_empty}" --version "${VERSION}"

# --- unlisted artifacts -----------------------------------------------------

case_extra="${WORK}/extra"
make_release "${case_extra}"
printf 'stray\n' >"${case_extra}/FluorineOS-9.9.9-${ARCH}.iso"
expect "an unlisted release artifact fails" 1 "unlisted artifacts present" \
    bash "${VERIFY}" verify --dir "${case_extra}" --version "${VERSION}"
expect "an unlisted artifact can be accepted" 0 "unlisted artifacts present" \
    bash "${VERIFY}" verify --dir "${case_extra}" --version "${VERSION}" --allow-extra

# --- naming and version consistency ----------------------------------------

case_version="${WORK}/version"
make_release "${case_version}"
expect "the wrong expected version fails" 1 "the expected artifact is missing" \
    bash "${VERIFY}" verify --dir "${case_version}" --version 0.5.0

expect "a bad version is a usage error" 2 "version is not" \
    bash "${VERIFY}" verify --dir "${case_version}" --version 0.4

# --- provenance -------------------------------------------------------------

case_dirty="${WORK}/dirty"
make_release "${case_dirty}"
sed -i 's/^git_dirty=no$/git_dirty=yes/' "${case_dirty}/build-info.txt"
expect "a dirty provenance tree warns but verifies" 0 "uncommitted changes" \
    bash "${VERIFY}" verify --dir "${case_dirty}" --version "${VERSION}"

case_prov_version="${WORK}/prov-version"
make_release "${case_prov_version}"
sed -i "s/^fluorine_version=.*$/fluorine_version=0.3.0/" "${case_prov_version}/build-info.txt"
expect "provenance for another version fails" 1 "provenance records 0.3.0" \
    bash "${VERIFY}" verify --dir "${case_prov_version}" --version "${VERSION}"

# --- generation -------------------------------------------------------------

case_generate="${WORK}/generate"
make_release "${case_generate}"
if [ -s "${case_generate}/${ISO}.sha256" ]; then
    ok "generate writes a sidecar"
else
    bad "generate writes a sidecar" "the sidecar is missing or empty"
fi

if grep -qE "^[0-9a-f]{64}  ${ISO}$" "${case_generate}/${ISO}.sha256"; then
    ok "the sidecar uses sha256sum format with a bare filename"
else
    bad "the sidecar uses sha256sum format with a bare filename" "unexpected content"
fi

expect "generate refuses to overwrite a sidecar" 3 "refusing to overwrite" \
    bash "${VERIFY}" generate --dir "${case_generate}" --version "${VERSION}"

case_generate_missing="${WORK}/generate-missing"
mkdir -p "${case_generate_missing}"
expect "generate refuses a missing artifact" 1 "the artifact is missing" \
    bash "${VERIFY}" generate --dir "${case_generate_missing}" --version "${VERSION}"

# --- usage errors -----------------------------------------------------------

expect "a missing directory is a usage error" 2 "not a directory" \
    bash "${VERIFY}" verify --dir "${WORK}/does-not-exist"
expect "an unknown mode is a usage error" 2 "unknown mode" \
    bash "${VERIFY}" inspect --dir "${WORK}"
expect "no mode is a usage error" 2 "Usage:" \
    bash "${VERIFY}"

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
