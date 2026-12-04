#!/usr/bin/env bash
set -euo pipefail

# Build preflight.
#
# Answers one question before anyone waits an hour for live-build: is this host
# and this tree able to build at all? It reads only. It installs nothing, runs
# no live-build command, and changes no file.
#
# Static repository checks live in tests/validation/ and run in CI on every
# commit. This script exists for the host-specific part: tools, filesystem,
# free space, root availability, and a clean tree for provenance.
#
# Run: bash scripts/build-preflight.sh
# Exit: 0 when nothing failed, 1 when any check failed.

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

PASS=0
FAIL=0
WARN=0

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

info() {
    printf 'INFO  %s\n' "$1"
}

usage() {
    printf 'Usage: %s\n\n' "${BASH_SOURCE[0]##*/}"
    printf 'Check that this host and checkout can run a live-build. Read-only.\n'
}

case "${1:-}" in
    -h | --help)
        usage
        exit 0
        ;;
    "")
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac

printf 'FluorineOS build preflight\n\n'

# A build under a Windows mount loses permission bits and hard links, and
# mksquashfs metadata depends on them. The repository may be *edited* there;
# it must not be built there. WSL uses /mnt/c; an MSYS/Git Bash tree reports
# paths like /c/Users/..., which is the same problem and must be rejected too.
case "${REPO}" in
    /mnt/* | /[A-Za-z]/*)
        bad "build tree is on a Windows mount (${REPO}); copy it to a native Linux filesystem first"
        ;;
    *)
        ok "build tree is on a native filesystem"
        ;;
esac

# The path check cannot see a network or removable mount. Those filesystems
# cannot represent the ownership, modes, and device numbers mksquashfs records,
# so a build there produces an image with wrong metadata even on a Linux path.
fs_type=$(df -PT "${REPO}" 2>/dev/null | awk 'NR == 2 { print $2 }' || true)
if [ -n "${fs_type}" ]; then
    case "${fs_type}" in
        ntfs | ntfs3 | vfat | msdos | exfat | fuseblk | cifs | smbfs | 9p | drvfs)
            bad "build filesystem type ${fs_type} cannot carry Linux metadata; copy the tree to a native filesystem first"
            ;;
        *)
            ok "build filesystem type is ${fs_type}"
            ;;
    esac
fi

# The tools lb itself invokes, named with the Debian package that provides them
# so a failure is actionable. debootstrap is a hard dependency of live-build but
# is named separately because a missing one is a partial install, not a version
# problem.
missing_tools=""
for entry in \
    "lb:live-build" \
    "xorriso:xorriso" \
    "mksquashfs:squashfs-tools" \
    "debootstrap:debootstrap" \
    "mcopy:mtools" \
    "mkfs.vfat:dosfstools" \
    "grub-mkstandalone:grub-efi-amd64-bin" \
    "git:git" \
    "dpkg-query:dpkg" \
    "dpkg-deb:dpkg"; do
    tool=${entry%%:*}
    package=${entry##*:}
    if ! command -v "${tool}" >/dev/null 2>&1; then
        missing_tools="${missing_tools} ${tool}(${package})"
    fi
done

if [ -z "${missing_tools}" ]; then
    ok "every build tool is installed"
else
    bad "missing build tools:${missing_tools}"
fi

# qemu is only needed for the boot gates, which run after a successful build.
if command -v qemu-system-x86_64 >/dev/null 2>&1; then
    ok "qemu-system-x86_64 is installed (boot gate available)"
else
    warn "qemu-system-x86_64 is missing (qemu-system-x86); boot gates cannot run"
fi

version=$(cat "${REPO}/VERSION" 2>/dev/null || true)
if [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    ok "VERSION is a semantic version (${version})"
else
    bad "VERSION is not a semantic version: '${version}'"
fi

missing_inputs=""
for path in \
    auto/config \
    auto/build \
    config/archives/backports.list.binary \
    config/archives/backports.list.chroot \
    config/archives/backports.pref.binary \
    config/archives/backports.pref.chroot \
    config/bootloaders/grub-pc/grub.cfg; do
    [ -f "${REPO}/${path}" ] || missing_inputs="${missing_inputs} ${path}"
done
if [ -z "${missing_inputs}" ]; then
    ok "the live-build inputs are present"
else
    bad "missing live-build inputs:${missing_inputs}"
fi

# The staged debs are the only way the three FluorineOS packages reach the
# image. A missing one builds an image with no desktop and no error.
missing_staged=""
for package in fluorine-desktop fluorine-artwork fluorine-keyring; do
    found=0
    for deb in "${REPO}/config/packages.chroot/${package}"_*.deb; do
        if [ -f "${deb}" ]; then
            found=1
        fi
    done
    [ "${found}" -eq 1 ] || missing_staged="${missing_staged} ${package}"
done
if [ -z "${missing_staged}" ]; then
    ok "the three staged packages are present"
else
    bad "staged packages missing:${missing_staged}"
fi

# Presence is not validity. A truncated or wrong-architecture .deb, or two
# builds of one package, is invisible until dpkg fails deep inside the chroot.
# Read the control fields of every staged package instead.
if command -v dpkg-deb >/dev/null 2>&1; then
    invalid_debs=""
    seen_packages=""
    conflicting_debs=""
    for deb in "${REPO}/config/packages.chroot"/*.deb; do
        [ -f "${deb}" ] || continue
        name=$(basename -- "${deb}")
        package=$(dpkg-deb -f "${deb}" Package 2>/dev/null || true)
        package_version=$(dpkg-deb -f "${deb}" Version 2>/dev/null || true)
        architecture=$(dpkg-deb -f "${deb}" Architecture 2>/dev/null || true)

        if [ -z "${package}" ] || [ -z "${package_version}" ]; then
            invalid_debs="${invalid_debs} ${name}(unreadable control fields)"
            continue
        fi
        case "${architecture}" in
            all | amd64) ;;
            *)
                invalid_debs="${invalid_debs} ${name}(Architecture: ${architecture:-none})"
                continue
                ;;
        esac

        # One package name must resolve to exactly one version. A stale second
        # .deb makes the pool ambiguous and the installed version a matter of
        # file order.
        previous=$(printf '%s\n' "${seen_packages}" | awk -F'=' -v p="${package}" '$1 == p { print $2; exit }')
        if [ -n "${previous}" ] && [ "${previous}" != "${package_version}" ]; then
            conflicting_debs="${conflicting_debs} ${package}(${previous}, ${package_version})"
        fi
        seen_packages="${seen_packages}${package}=${package_version}"$'\n'
    done

    problems="${invalid_debs}${conflicting_debs}"
    if [ -z "${problems}" ]; then
        ok "every staged package has readable control fields and one version"
    else
        bad "invalid or conflicting staged packages:${problems}"
    fi
fi

# A missing pin means Hyprland resolves from trixie and the build fails late,
# after the bootstrap.
if [ -f "${REPO}/config/archives/backports.pref.chroot" ] &&
    grep -q 'Pin: release o=Debian Backports,n=trixie-backports' \
        "${REPO}/config/archives/backports.pref.chroot" &&
    grep -q '^Pin-Priority: 100$' "${REPO}/config/archives/backports.pref.chroot"; then
    ok "the backports pin verifies the Debian origin and keeps default priority"
else
    bad "config/archives/backports.pref.chroot does not safely pin Debian trixie-backports"
fi

# CRLF in a hook or an archive list breaks the build in a way that reads like a
# repository problem. The static suite checks this too; repeating it here means a
# preflight run on a copied tree catches it without running the suite first.
if command -v grep >/dev/null 2>&1; then
    # Check one file at a time. Recursive grep on the MSYS build of grep
    # reports LF-only files as matches, which would fail preflight on the
    # Windows checkout for files that are actually LF.
    crlf=""
    while IFS= read -r file; do
        if LC_ALL=C grep -qUI $'\r' "${file}" 2>/dev/null; then
            crlf="${crlf} ${file}"
        fi
    done < <(find "${REPO}/auto" "${REPO}/config" -type f 2>/dev/null | LC_ALL=C sort)
    if [ -z "${crlf}" ]; then
        ok "no CRLF line endings in the build inputs"
    else
        bad "CRLF line endings in:${crlf}"
    fi
fi

# Anything secret or local must never be copied into the image.
leaks=""
for pattern in 'local-*' '*-local' 'id_rsa' '*.pem' '*.key.password'; do
    while IFS= read -r found; do
        [ -n "${found}" ] || continue
        leaks="${leaks} ${found#"${REPO}/"}"
    done < <(find "${REPO}/config/includes.chroot" -name "${pattern}" 2>/dev/null)
done
if [ -z "${leaks}" ]; then
    ok "no local-only or secret file under config/includes.chroot"
else
    bad "files that must not enter the image:${leaks}"
fi

# Space: an unpacked trixie root plus chroot plus ISO needs roughly 8 GiB. The
# thresholds are deliberately conservative; live-build fails late and unclearly
# when it runs out.
avail_kib=$(df -Pk "${REPO}" 2>/dev/null | awk 'NR == 2 { print $4 }' || true)
if [ -n "${avail_kib}" ]; then
    avail_gib=$((avail_kib / 1024 / 1024))
    if [ "${avail_kib}" -lt 8388608 ]; then
        bad "only ${avail_gib} GiB free on the build filesystem; a build needs about 8 GiB"
    elif [ "${avail_kib}" -lt 12582912 ]; then
        warn "${avail_gib} GiB free; a build needs about 8 GiB and leaves little room"
    else
        ok "${avail_gib} GiB free on the build filesystem"
    fi
fi

if command -v sudo >/dev/null 2>&1; then
    ok "sudo is available (auto/config and auto/build run live-build as root)"
else
    warn "sudo is missing; run auto/config and auto/build as root by other means"
fi

# Provenance is only honest when the tree is the commit it claims. This is a
# warning, not a failure: a developer building a dirty tree on purpose is normal.
if git -C "${REPO}" rev-parse --git-dir >/dev/null 2>&1; then
    if [ -z "$(git -C "${REPO}" status --porcelain 2>/dev/null)" ]; then
        ok "working tree is clean at $(git -C "${REPO}" rev-parse --short HEAD 2>/dev/null)"
    else
        dirty_count=$(git -C "${REPO}" status --porcelain 2>/dev/null | wc -l)
        warn "working tree has ${dirty_count} uncommitted change(s); build provenance will say so"
    fi
else
    info "not a git checkout; provenance will have no commit"
fi

printf '\nSummary: %d passed, %d warnings, %d failed\n' "${PASS}" "${WARN}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
