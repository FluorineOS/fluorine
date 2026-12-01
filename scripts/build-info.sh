#!/usr/bin/env bash
set -euo pipefail

# Build provenance.
#
# Prints the inputs that decide what a build produces: the tree it came from,
# the version, the staged package versions, and the tool versions that shaped the
# image. Nothing here is uploaded by this script; the release workflow writes the
# output beside the ISO and attaches it.
#
# Key=value lines, stable order, ASCII only. Read-only: no file is created unless
# --write names one.
#
# Run: bash scripts/build-info.sh [--write PATH]

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

target=""

case "${1:-}" in
    "")
        ;;
    --write)
        if [ "$#" -lt 2 ] || [ -z "$2" ]; then
            printf 'error: --write needs a path\n' >&2
            exit 2
        fi
        target=$2
        ;;
    -h | --help)
        printf 'Usage: bash scripts/build-info.sh [--write PATH]\n\n'
        printf 'Print build provenance as key=value lines, or write them to PATH.\n'
        exit 0
        ;;
    *)
        printf 'error: unknown argument: %s\n' "$1" >&2
        exit 2
        ;;
esac

field() {
    local key=$1
    local value=$2
    printf '%s=%s\n' "${key}" "${value//$'\n'/ }"
}

# A release build passes the tag version in FLUORINE_VERSION; auto/config uses
# that same value for the image name. Prefer it, so provenance describes the ISO
# that was actually built rather than whatever VERSION currently says.
version=${FLUORINE_VERSION:-$(cat "${REPO}/VERSION" 2>/dev/null || true)}
commit="unknown"
describe="unknown"
dirty="unknown"

# The release workflow runs inside a container as a different UID than the
# checkout owner, so git refuses the tree as dubiously owned and every field
# below falls back to "unknown". Trust this one path explicitly instead.
git config --global --add safe.directory "${REPO}" 2>/dev/null || true

if git -C "${REPO}" rev-parse --git-dir >/dev/null 2>&1; then
    commit=$(git -C "${REPO}" rev-parse HEAD 2>/dev/null || printf 'unknown')
    describe=$(git -C "${REPO}" describe --tags --always --dirty 2>/dev/null || printf 'unknown')
    if [ -z "$(git -C "${REPO}" status --porcelain 2>/dev/null)" ]; then
        dirty="no"
    else
        dirty="yes"
    fi
fi

# SOURCE_DATE_EPOCH makes tools that honour it (xorriso, mksquashfs, dpkg-deb)
# emit stable timestamps. The commit time is the only defensible default: it is
# a property of the source, not of the machine that happened to build it.
if [ -n "${SOURCE_DATE_EPOCH:-}" ]; then
    epoch="${SOURCE_DATE_EPOCH}"
elif git -C "${REPO}" log -1 --format=%ct >/dev/null 2>&1; then
    epoch=$(git -C "${REPO}" log -1 --format=%ct 2>/dev/null || true)
else
    epoch=""
fi

tool_version() {
    local command_name=$1
    shift

    if ! command -v "${command_name}" >/dev/null 2>&1; then
        printf 'absent'
        return
    fi

    "${command_name}" "$@" 2>&1 | awk 'NR == 1 { print; exit }' | tr -d '\r'
}

host_os="unknown"
if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    host_os=$(. /etc/os-release && printf '%s' "${PRETTY_NAME:-unknown}")
fi

staged=""
for deb in "${REPO}/config/packages.chroot"/*.deb; do
    [ -f "${deb}" ] || continue
    # fluorine-artwork_0.8.0_all -> fluorine-artwork=0.8.0
    base=$(basename -- "${deb}" .deb)
    base=${base%_*}
    package=${base%_*}
    package_version=${base##*_}
    staged="${staged:+${staged} }${package}=${package_version}"
done

{
    field fluorine_version "${version}"
    field git_commit "${commit}"
    field git_describe "${describe}"
    field git_dirty "${dirty}"
    field source_date_epoch "${epoch}"
    field build_time_utc "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    field host_os "${host_os}"
    field host_kernel "$(uname -r 2>/dev/null || printf 'unknown')"
    field live_build "$(tool_version lb --version)"
    field xorriso "$(tool_version xorriso -version)"
    field mksquashfs "$(tool_version mksquashfs -version)"
    field debootstrap "$(tool_version debootstrap --version)"
    field qemu "$(tool_version qemu-system-x86_64 --version)"
    field staged_packages "${staged:-none}"
} >"${target:-/dev/stdout}"
