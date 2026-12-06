#!/usr/bin/env bash
set -euo pipefail

# Print "package version" for every staged delivery package.
#
# The image is built from config/packages.chroot, not from the companion source
# trees, so these files are the build's real input. Emitting them in the format
# `inspect-artifact.sh --expected-packages` reads lets a build refuse to publish
# an image whose components are older than the packages it was told to ship.
#
# Usage:
#   bash scripts/validation/staged-packages.sh [--staged-dir DIR]

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "${SCRIPT_DIR}/../.." && pwd)
STAGED_DIR="${REPO_ROOT}/config/packages.chroot"

usage() {
    cat <<'EOF'
Usage: staged-packages.sh [--staged-dir DIR]

Print one "package version" line per staged .deb, sorted by package name.

Options:
  --staged-dir DIR   Directory holding the staged .deb files.
                     Default: <repository>/config/packages.chroot
  -h, --help         Show this help.

Exit status: 0 when at least one package was read, 2 on a usage error or when
the directory holds no package.
EOF
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 2
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --staged-dir)
            [ "$#" -ge 2 ] || die "option --staged-dir requires an argument"
            STAGED_DIR=$2
            shift 2
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            usage >&2
            die "unknown option: $1"
            ;;
    esac
done

[ -d "${STAGED_DIR}" ] || die "staged package directory not found: ${STAGED_DIR}"
command -v dpkg-deb >/dev/null 2>&1 || die "dpkg-deb is required to read the staged packages"

rows=""
count=0
shopt -s nullglob
for deb in "${STAGED_DIR}"/*.deb; do
    name=$(dpkg-deb -f "${deb}" Package 2>/dev/null || true)
    version=$(dpkg-deb -f "${deb}" Version 2>/dev/null || true)
    if [ -z "${name}" ] || [ -z "${version}" ]; then
        die "cannot read Package and Version from ${deb}"
    fi
    rows+="${name} ${version}"$'\n'
    count=$((count + 1))
done

[ "${count}" -gt 0 ] || die "no staged packages in ${STAGED_DIR}"

printf '%s' "${rows}" | sort
