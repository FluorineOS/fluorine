#!/usr/bin/env bash
set -euo pipefail

# Release artifact verification.
#
# A release is an ISO, its checksum sidecar, and a provenance file. This script
# generates the sidecar or verifies a directory against it. It is read-only in
# verify mode: no file is created, modified, moved, or deleted there.
#
# What a checksum proves: that the bytes match the checksum file that was
# distributed with them. It does not prove who published them. A checksum
# sidecar sitting beside its artifact on the same server is a consistency check,
# not a signature, and this script says so in its report.
#
# Run: bash scripts/release-verify.sh verify --dir <dir> [options]
#      bash scripts/release-verify.sh generate --dir <dir> [options]

PROGRAM=${0##*/}

PASS=0
FAIL=0
WARN=0
ARCH=amd64
DIR="."
VERSION_EXPECTED=""
MANIFEST=""
ALLOW_EXTRA=0
MODE=""

ok() {
    PASS=$((PASS + 1))
    printf 'PASS  %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL  %s\n' "$1"
}

warn() {
    WARN=$((WARN + 1))
    printf 'WARN  %s\n' "$1"
}

usage() {
    printf 'Usage: %s <verify|generate> --dir DIR [options]\n\n' "${PROGRAM}"
    printf 'Generate or verify FluorineOS release artifacts.\n\n'
    printf 'Options:\n'
    printf '  --dir DIR         Directory holding the release artifacts (default: .)\n'
    printf '  --version X.Y.Z   Expected version (default: the repository VERSION file)\n'
    printf '  --arch ARCH       Expected architecture (default: amd64)\n'
    printf '  --manifest FILE   Checksum manifest to verify (default: <iso>.sha256)\n'
    printf '  --allow-extra     Report unlisted FluorineOS artifacts as warnings\n'
    printf '  -h, --help        Show this help\n\n'
    printf 'verify never modifies the directory. generate writes one new sidecar and\n'
    printf 'refuses to overwrite an existing one. Neither contacts the network.\n'
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 2
}

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

case "${1:-}" in
    verify | generate)
        MODE=$1
        shift
        ;;
    -h | --help)
        usage
        exit 0
        ;;
    "")
        usage >&2
        exit 2
        ;;
    *)
        printf 'error: unknown mode: %s\n' "$1" >&2
        usage >&2
        exit 2
        ;;
esac

while (($# > 0)); do
    case "$1" in
        --dir)
            [ "$#" -ge 2 ] || die "--dir needs a value"
            DIR=$2
            shift 2
            ;;
        --version)
            [ "$#" -ge 2 ] || die "--version needs a value"
            VERSION_EXPECTED=$2
            shift 2
            ;;
        --arch)
            [ "$#" -ge 2 ] || die "--arch needs a value"
            ARCH=$2
            shift 2
            ;;
        --manifest)
            [ "$#" -ge 2 ] || die "--manifest needs a value"
            MANIFEST=$2
            shift 2
            ;;
        --allow-extra)
            ALLOW_EXTRA=1
            shift
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            die "unknown option: $1"
            ;;
    esac
done

if [ ! -d "${DIR}" ]; then
    die "not a directory: ${DIR}"
fi

if [ -z "${VERSION_EXPECTED}" ]; then
    VERSION_EXPECTED=$(cat "${REPO}/VERSION" 2>/dev/null || true)
fi

if [[ ! "${VERSION_EXPECTED}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    die "version is not MAJOR.MINOR.PATCH: '${VERSION_EXPECTED}'"
fi

if [[ ! "${ARCH}" =~ ^[a-z0-9]+$ ]]; then
    die "architecture looks wrong: '${ARCH}'"
fi

ISO_NAME="FluorineOS-${VERSION_EXPECTED}-${ARCH}.iso"
if [ -z "${MANIFEST}" ]; then
    MANIFEST="${DIR}/${ISO_NAME}.sha256"
fi

# Returns an empty string when the file cannot be read, so the caller reports it
# instead of the script dying under errexit with no summary.
digest_of() {
    sha256sum -- "$1" 2>/dev/null | awk '{ print tolower($1) }' || true
}

# --- generate ---------------------------------------------------------------

if [ "${MODE}" = "generate" ]; then
    iso="${DIR}/${ISO_NAME}"

    if [ ! -f "${iso}" ]; then
        printf 'FAIL  the artifact is missing: %s\n' "${ISO_NAME}"
        printf '\nSummary: 0 passed, 0 warnings, 1 failed\n'
        exit 1
    fi

    if [ -e "${MANIFEST}" ]; then
        printf 'error: refusing to overwrite existing manifest: %s\n' "${MANIFEST}" >&2
        exit 3
    fi

    # Write the canonical two-space form explicitly. sha256sum's own output is
    # "digest  name" on Linux but "digest *name" in binary mode, and consumers
    # that only accept the first form would reject the sidecar. Write to a
    # partial file first so an interrupted run leaves no half-written manifest.
    partial="${MANIFEST}.partial"
    digest=$(digest_of "${iso}")
    if [ -z "${digest}" ] ||
        ! printf '%s  %s\n' "${digest}" "${ISO_NAME}" >"${partial}"; then
        rm -f -- "${partial}"
        printf 'error: cannot write %s\n' "${MANIFEST}" >&2
        exit 3
    fi
    mv -- "${partial}" "${MANIFEST}"

    printf 'Wrote %s\n' "${MANIFEST}"
    printf 'This is a checksum, not a signature: it proves the file matches this\n'
    printf 'sidecar, not who produced either of them.\n'

    # Re-read what was written; a sidecar that does not verify is worse than none.
    # Compare the parsed fields rather than the byte-for-byte line: sha256sum
    # writes "digest  name" but a binary-mode build (MSYS) writes "digest *name",
    # and both are valid input for `sha256sum -c`.
    recorded_digest=$(awk 'NR == 1 { print tolower($1) }' "${MANIFEST}")
    recorded_name=$(awk 'NR == 1 { sub(/^[^[:space:]]+[[:space:]]+\*?/, ""); print }' "${MANIFEST}")
    if [ "${recorded_digest}" = "$(digest_of "${iso}")" ] &&
        [ "${recorded_name}" = "${ISO_NAME}" ]; then
        printf 'PASS  the new sidecar matches the artifact\n'
        exit 0
    fi

    printf 'FAIL  the new sidecar does not match the artifact\n'
    exit 1
fi

# --- verify -----------------------------------------------------------------

printf 'Release verification for %s (%s)\n' "${VERSION_EXPECTED}" "${ARCH}"
printf 'Directory: %s\n\n' "${DIR}"

iso="${DIR}/${ISO_NAME}"

if [ -f "${iso}" ]; then
    ok "the expected artifact is present (${ISO_NAME})"
else
    bad "the expected artifact is missing (${ISO_NAME})"
fi

if [ ! -f "${MANIFEST}" ]; then
    bad "the checksum manifest is missing ($(basename -- "${MANIFEST}"))"
    printf '\nSummary: %d passed, %d warnings, %d failed\n' "${PASS}" "${WARN}" "${FAIL}"
    exit 1
fi

case "$(basename -- "${MANIFEST}")" in
    "${ISO_NAME}.sha256")
        ok "the manifest name matches the artifact"
        ;;
    *)
        warn "the manifest is named $(basename -- "${MANIFEST}"), not ${ISO_NAME}.sha256"
        ;;
esac

parsed=$(mktemp)
trap 'rm -f -- "${parsed}"' EXIT

# One accepted line shape: 64 hex digits, one or two spaces, an optional binary
# marker, then a bare filename. Everything else is reported with its line number
# instead of being skipped: a silently ignored line is a silently unverified file.
awk '
function fail_line(number, text) {
    printf "malformed:%d:%s\n", number, text
}
BEGIN { count = 0 }
{
    raw = $0
    sub(/\r$/, "", raw)
    if (raw ~ /^[[:space:]]*$/) next
    if (raw ~ /^[[:space:]]*#/) next

    line = raw
    sub(/^[[:space:]]+/, "", line)
    sub(/[[:space:]]+$/, "", line)

    if (line !~ /^[0-9a-fA-F]+[[:space:]]+\*?[^\/[:space:]]+$/) {
        fail_line(NR, raw)
        next
    }

    digest = line
    sub(/[[:space:]].*$/, "", digest)
    name = line
    sub(/^[0-9a-fA-F]+[[:space:]]+\*?/, "", name)

    if (length(digest) != 64) {
        fail_line(NR, raw)
        next
    }
    if (name ~ /\.\./ || name ~ /^\//) {
        fail_line(NR, raw)
        next
    }

    count++
    printf "entry:%s:%s\n", tolower(digest), name
}
END { printf "count:%d\n", count }
' "${MANIFEST}" >"${parsed}"

malformed=$(sed -n 's/^malformed://p' "${parsed}")
entries=$(sed -n 's/^entry://p' "${parsed}")
entry_count=$(sed -n 's/^count://p' "${parsed}")

if [ -z "${malformed}" ]; then
    ok "every manifest line is well formed"
else
    while IFS= read -r line; do
        bad "malformed manifest line ${line%%:*}: $(printf '%s' "${line#*:}" | cut -c1-80)"
    done <<<"${malformed}"
fi

if [ "${entry_count:-0}" -eq 0 ]; then
    bad "the manifest lists no entries"
else
    ok "the manifest lists ${entry_count} entry(ies)"
fi

# Duplicates are rejected even when the digests agree: two lines for one file
# mean the manifest says two different things about it, or says it twice.
duplicates=$(printf '%s\n' "${entries}" | cut -d: -f2 | sort | uniq -d)
if [ -z "${duplicates}" ]; then
    ok "the manifest has no duplicate entries"
else
    while IFS= read -r name; do
        bad "duplicate manifest entry: ${name}"
    done <<<"${duplicates}"
fi

listed_names=""
while IFS= read -r entry; do
    [ -n "${entry}" ] || continue
    expected_digest=${entry%%:*}
    name=${entry#*:}
    listed_names="${listed_names} ${name}"
    file="${DIR}/${name}"

    if [ ! -f "${file}" ]; then
        bad "listed artifact is missing: ${name}"
        continue
    fi

    if [ ! -s "${file}" ]; then
        bad "listed artifact is empty: ${name}"
        continue
    fi

    actual=$(digest_of "${file}")
    if [ -z "${actual}" ]; then
        bad "cannot read listed artifact: ${name}"
        continue
    fi

    if [ "${actual}" = "${expected_digest}" ]; then
        ok "checksum matches: ${name}"
    else
        bad "checksum mismatch: ${name} (expected ${expected_digest:0:16}..., computed ${actual:0:16}...)"
    fi
done <<<"${entries}"

if [ -f "${iso}" ] && [[ " ${listed_names} " != *" ${ISO_NAME} "* ]]; then
    bad "the manifest does not list the artifact ${ISO_NAME}"
fi

# Artifacts that look like releases but are not in the manifest are the exact
# confusion this check exists to prevent, so they fail unless asked otherwise.
extras=""
for candidate in "${DIR}"/FluorineOS-*; do
    [ -f "${candidate}" ] || continue
    name=$(basename -- "${candidate}")
    case "${name}" in
        "${ISO_NAME}" | "${ISO_NAME}.sha256") continue ;;
    esac
    if [[ " ${listed_names} " == *" ${name} "* ]]; then
        continue
    fi
    extras="${extras} ${name}"
done

if [ -z "${extras}" ]; then
    ok "no unlisted FluorineOS artifact is present"
elif ((ALLOW_EXTRA == 1)); then
    warn "unlisted artifacts present:${extras}"
else
    bad "unlisted artifacts present:${extras} (use --allow-extra to accept)"
fi

# Provenance is optional, but when it is present it must describe this version.
if [ -f "${DIR}/build-info.txt" ]; then
    # First occurrence wins; the fields are one per line and tiny.
    recorded=$(awk -F= '$1 == "fluorine_version" { sub(/^[^=]*=/, ""); print; exit }' "${DIR}/build-info.txt")
    dirty=$(awk -F= '$1 == "git_dirty" { sub(/^[^=]*=/, ""); print; exit }' "${DIR}/build-info.txt")
    commit=$(awk -F= '$1 == "git_commit" { sub(/^[^=]*=/, ""); print; exit }' "${DIR}/build-info.txt")

    if [ "${recorded}" = "${VERSION_EXPECTED}" ]; then
        ok "provenance records the expected version"
    else
        bad "provenance records ${recorded:-nothing} while verifying ${VERSION_EXPECTED}"
    fi

    if [ -n "${commit}" ] && [ "${commit}" != "unknown" ]; then
        ok "provenance records a commit (${commit:0:12})"
    else
        bad "provenance has no commit"
    fi

    if [ "${dirty}" = "yes" ]; then
        warn "provenance says the tree had uncommitted changes"
    fi
else
    warn "no build-info.txt; provenance is not being checked"
fi

printf '\nChecksums verify file integrity against this manifest. They do not prove\n'
printf 'who published it: treat the checksum source as trusted only if you obtained\n'
printf 'it independently of the artifact.\n'

printf '\nSummary: %d passed, %d warnings, %d failed\n' "${PASS}" "${WARN}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
