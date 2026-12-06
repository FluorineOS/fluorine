#!/usr/bin/env bash
set -euo pipefail

# Build-input checks.
#
# Everything a live-build run consumes is validated here: the version, the
# live-build invocation, the hooks, the package manifests, the staged local
# packages, and the paths the installer and image reference. Nothing is built,
# nothing is fetched, and no package is installed: the checks read the tree and
# the git index.
#
# A staged package that lags its source is a WARNING, not a failure. It is a
# release step that has not been run yet, and failing every pull request after a
# version bump would train people to ignore the suite.
#
# Run: bash tests/validation/build-config-test.sh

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

# The executable bit is a fact about the git index in a checkout and about the
# filesystem in an exported tree. Both are read the way a build would see them,
# so a source tarball does not produce false failures.
in_git=0
if git -C "${REPO}" rev-parse --git-dir >/dev/null 2>&1; then
    in_git=1
fi

is_executable() {
    local path=$1

    if [ "${in_git}" -eq 1 ]; then
        git -C "${REPO}" ls-files -s -- "${path}" 2>/dev/null | grep -q '^100755'
    else
        [ -x "${REPO}/${path}" ]
    fi
}

CONFIG="${REPO}/auto/config"
HOOKS="${REPO}/config/hooks/normal"
LISTS="${REPO}/config/package-lists"
MODULES="${REPO}/config/includes.chroot/etc/calamares/modules"
SETTINGS="${REPO}/config/includes.chroot/etc/calamares/settings.conf"
INCLUDES="${REPO}/config/includes.chroot"
ARCHIVES="${REPO}/config/archives"
STAGED="${REPO}/config/packages.chroot"
VERSION_FILE="${REPO}/VERSION"
PUBLISH_DEB="${REPO}/scripts/publish-deb.sh"

DESKTOP=""
ARTWORK=""
for candidate in "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -d "${candidate}/bin" ]; then
        DESKTOP="${candidate}"
        break
    fi
done
for candidate in "${REPO}/../fluorine-artwork" \
    "${REPO}/../../../fluorine-workspace/fluorine-artwork"; do
    if [ -d "${candidate}/calamares" ]; then
        ARTWORK="${candidate}"
        break
    fi
done

# --- Version and identity -------------------------------------------------

version=$(cat "${VERSION_FILE}" 2>/dev/null || true)

if [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    ok "VERSION is a semantic version (${version})"
else
    bad "VERSION is not a semantic version: '${version}'"
fi

# auto/config has to reject a bad version itself, because the ISO name, the
# volume label, and the application id are all derived from it.
if grep -q 'Invalid FluorineOS version' "${CONFIG}" &&
    grep -qE 'if \[\[ ! "\$\{version\}" =~ \^\[0-9\]\+' "${CONFIG}"; then
    ok "auto/config validates the version before building"
else
    bad "auto/config does not validate the version format"
fi

lb_flags=""
check_flag() {
    local flag=$1
    local label=$2

    if grep -qF -- "${flag}" "${CONFIG}"; then
        lb_flags="${lb_flags} ${label}"
    else
        bad "auto/config is missing ${flag}"
    fi
}

check_flag "--distribution trixie" "distribution"
check_flag "--parent-distribution trixie" "parent"
check_flag "--architectures amd64" "arch"
check_flag '--archive-areas "main contrib non-free-firmware"' "areas"
check_flag '--bootloaders "grub-efi"' "bootloader"

if [ -n "${lb_flags}" ]; then
    ok "auto/config pins the live-build identity:${lb_flags}"
fi

if grep -qF "WORKSPACE_DIR=\${WORKSPACE_DIR:-\${HOME}/fluorine-workspace}" "${PUBLISH_DEB}" &&
    grep -qF "BUILD_ROOT=\${BUILD_ROOT:-\${HOME}/build-tmp}" "${PUBLISH_DEB}" &&
    ! grep -qE '/mnt/c/Users/|/home/gowth/' "${PUBLISH_DEB}"; then
    ok "package publishing defaults are user-independent native Linux paths"
else
    bad "publish-deb.sh contains a machine-specific workspace or build path"
fi

# The Secure Boot contract is a decision, not an accident: the medium and the
# installed system must make the same claim.
# The flag is discussed in a comment, so only an uncommented occurrence counts.
if grep -vE '^[[:space:]]*#' "${CONFIG}" | grep -q -- '--uefi-secure-boot'; then
    bad "auto/config enables Secure Boot while bootloader.conf installs an unsigned GRUB"
else
    ok "auto/config and bootloader.conf agree that the boot chain is unsigned"
fi

if grep -qF -- "--image-name \"FluorineOS-\${version}\"" "${CONFIG}" &&
    grep -qF -- "--iso-volume \"\${volume}\"" "${CONFIG}"; then
    ok "ISO name, volume label, and application id derive from the version"
else
    bad "auto/config hardcodes an image identity instead of deriving it"
fi

# --- Hooks ----------------------------------------------------------------

hook_names=""
hook_prefixes=""
for hook in "${HOOKS}"/*.hook.chroot; do
    [ -r "${hook}" ] || continue
    name=$(basename -- "${hook}")
    hook_names="${hook_names} ${name}"

    if [[ "${name}" =~ ^[0-9]{4}-[a-z0-9-]+\.hook\.chroot$ ]]; then
        :
    else
        bad "hook name does not follow NNNN-kebab-case.hook.chroot: ${name}"
    fi

    hook_prefixes="${hook_prefixes} $(printf '%s' "${name}" | cut -d- -f1)"
done

# shellcheck disable=SC2086
duplicate_prefixes=$(printf '%s\n' ${hook_prefixes} | sort | uniq -d || true)
if [ -z "${duplicate_prefixes}" ]; then
    ok "hook ordering prefixes are unique${hook_names}"
else
    bad "hooks share an ordering prefix: ${duplicate_prefixes}"
fi

for hook in "${HOOKS}"/*.hook.chroot; do
    [ -r "${hook}" ] || continue
    name=$(basename -- "${hook}")

    if head -n 1 "${hook}" | grep -qE '^#!/usr/bin/env (bash|sh)$'; then
        :
    else
        bad "${name} does not start with a bash or sh shebang"
    fi

    if grep -q 'set -euo pipefail' "${hook}"; then
        :
    else
        bad "${name} does not enable strict mode"
    fi

    if grep -q '^main "\$@"' "${hook}"; then
        :
    else
        bad "${name} does not call main at the end"
    fi

    if is_executable "config/hooks/normal/${name}"; then
        :
    else
        bad "${name} is not executable, so the build cannot run it"
    fi
done

# Hooks run as root inside the build chroot, where a disk command reaches the
# build host through the bind mounts. Removing a theme directory the hook itself
# installed is fine; formatting, partitioning, or wiping a whole tree is not.
disk_cmd=$(grep -nE '(^|[^[:alnum:]_])(mkfs(\.|[[:space:]])|dd if=|parted|wipefs|mkswap|sgdisk)' \
    "${HOOKS}"/*.hook.chroot 2>/dev/null | head -n 3 || true)
# shellcheck disable=SC2016
broad_rm=$(grep -nE 'rm -rf[[:space:]]+(/|/\*|/boot|/etc|/usr|/var|~|\$HOME)([[:space:]]|$)' \
    "${HOOKS}"/*.hook.chroot 2>/dev/null | head -n 3 || true)

if [ -z "${disk_cmd}" ] && [ -z "${broad_rm}" ]; then
    ok "no hook formats, partitions, or clears a broad path"
else
    bad "a hook contains a destructive command: ${disk_cmd}${broad_rm}"
fi

# --- Package manifests ----------------------------------------------------

invalid=""
for list in "${LISTS}"/*.list.chroot*; do
    [ -r "${list}" ] || continue
    list_name=$(basename -- "${list}")
    while IFS= read -r line; do
        case "${line}" in
            '' | '#'*) continue ;;
        esac

        if [[ ! "${line}" =~ ^[a-z0-9][a-z0-9+.-]+$ ]]; then
            invalid="${invalid} ${list_name}:${line}"
        fi
    done <"${list}"
done

if [ -z "${invalid}" ]; then
    ok "every package line is a bare Debian package name"
else
    bad "package lines that are not plain names:${invalid}"
fi

duplicates=$(cat "${LISTS}"/*.list.chroot* |
    grep -vE '^[[:space:]]*(#|$)' | tr -d '[:space:]' | sort | uniq -d)

if [ -z "${duplicates}" ]; then
    ok "no package is listed twice across the manifests"
else
    bad "packages listed more than once: $(printf '%s' "${duplicates}" | tr '\n' ' ')"
fi

if [ -n "${DESKTOP}" ] &&
    grep -qF 'mesa-utils' "${DESKTOP}/debian/control" &&
    ! grep -rqxF 'mesa-utils' "${LISTS}"/*.list.chroot*; then
    ok "mesa-utils is owned by fluorine-desktop, not duplicated in the image manifest"
else
    bad "mesa-utils is missing from fluorine-desktop or duplicated in an image manifest"
fi

# The image cannot boot a desktop without these. Each one is named because a
# removal here is a release defect, not a size optimisation.
required="hyprland hypridle hyprlock waybar kitty fuzzel greetd tuigreet
calamares snapper btrfs-progs cryptsetup-initramfs network-manager bluez
pipewire-audio ufw zram-tools xdg-desktop-portal-hyprland"
missing_required=""
for package in ${required}; do
    if ! grep -rqxF -- "${package}" "${LISTS}"/*.list.chroot*; then
        missing_required="${missing_required} ${package}"
    fi
done

if [ -z "${missing_required}" ]; then
    ok "every architecture-critical package is in a manifest"
else
    bad "architecture-critical packages missing:${missing_required}"
fi

# The backports pin has to name the packages the image actually pulls from
# there, or an unrelated package silently upgrades out of trixie.
pin="${ARCHIVES}/backports.pref.chroot"
pin_missing=""
for pattern in 'hyprland' 'hypridle' 'hyprlock' 'xdg-desktop-portal-hyprland'; do
    if ! grep -q -- "${pattern}" "${pin}" 2>/dev/null; then
        pin_missing="${pin_missing} ${pattern}"
    fi
done

if [ -z "${pin_missing}" ]; then
    ok "the backports pin names every backports package the image uses"
else
    bad "the backports pin does not cover:${pin_missing}"
fi

for pair in "${ARCHIVES}"/*.list.chroot; do
    [ -r "${pair}" ] || continue
    base=${pair%.list.chroot}
    if [ ! -s "${base}.list.binary" ]; then
        bad "archive $(basename -- "${base}") has no binary list"
    fi
done
ok "every archive list has a binary counterpart"

# --- Staged local packages ------------------------------------------------

if command -v dpkg-deb >/dev/null 2>&1; then
    for deb in "${STAGED}"/*.deb; do
        [ -r "${deb}" ] || continue
        name=$(basename -- "${deb}")

        if ! dpkg-deb --info "${deb}" >/dev/null 2>&1; then
            bad "${name} is not a readable Debian package"
            continue
        fi

        architecture=$(dpkg-deb -f "${deb}" Architecture)
        if [ "${architecture}" = "all" ]; then
            ok "${name} is a valid architecture-all package"
        else
            bad "${name} declares Architecture: ${architecture}"
        fi
    done
else
    printf 'SKIP  dpkg-deb is not installed; staged packages not inspected\n'
fi

if grep -qF -- "--exclude='__pycache__/'" "${PUBLISH_DEB}" &&
    grep -qF -- "--exclude='*.pyc'" "${PUBLISH_DEB}"; then
    ok "package publishing excludes Python bytecode and cache directories"
else
    bad "publish-deb.sh does not exclude Python bytecode and cache directories"
fi

if command -v dpkg-deb >/dev/null 2>&1; then
    staged_desktop=$(find "${STAGED}" -maxdepth 1 -name 'fluorine-desktop_*.deb' -print -quit)
    if [ -n "${staged_desktop}" ]; then
        package_contents=$(dpkg-deb --contents "${staged_desktop}") || {
            bad "could not inspect staged fluorine-desktop package contents"
            package_contents=""
        }
        if [ -n "${package_contents}" ] &&
            printf '%s\n' "${package_contents}" | grep -Eq '/__pycache__/|\.pyc$'; then
            bad "staged fluorine-desktop package contains Python bytecode"
        elif [ -n "${package_contents}" ]; then
            ok "staged fluorine-desktop package contains no Python bytecode"
        fi
    fi
fi

if [ -n "${DESKTOP}" ] && command -v dpkg-parsechangelog >/dev/null 2>&1; then
    for pair in "fluorine-desktop:${DESKTOP}" "fluorine-artwork:${ARTWORK}"; do
        name=${pair%%:*}
        source_dir=${pair#*:}
        [ -n "${source_dir}" ] || continue

        staged=$(find "${STAGED}" -maxdepth 1 -name "${name}_*.deb" -print | head -n 1 || true)
        [ -n "${staged}" ] || continue

        source_version=$(cd "${source_dir}" && dpkg-parsechangelog -S Version 2>/dev/null)
        staged_version=$(basename -- "${staged}" .deb)
        staged_version=${staged_version#"${name}"_}
        staged_version=${staged_version%_all}
        staged_version=${staged_version%_amd64}

        if [ "${staged_version}" = "${source_version}" ]; then
            ok "staged ${name} matches its source (${source_version})"
        else
            warn "staged ${name} is ${staged_version} while the source is ${source_version}: rebuild before release"
        fi
    done
fi

# --- Referenced paths -----------------------------------------------------

# Calamares runs these through `bash <path>`; a rename on either side breaks the
# last step of an installation after the disk has been written.
shellprocess="${MODULES}/shellprocess.conf"
unresolved=""
while IFS= read -r path; do
    if [ ! -f "${INCLUDES}${path}" ]; then
        unresolved="${unresolved} ${path}"
    fi
done < <(grep -oE '/usr/lib/fluorineos/[a-z-]+' "${shellprocess}" 2>/dev/null | sort -u || true)

if [ -z "${unresolved}" ]; then
    ok "every script the installer runs exists in the image"
else
    bad "installer references scripts that do not exist:${unresolved}"
fi

empty_files=$(find "${INCLUDES}" -type f -size 0 2>/dev/null | head -n 5 || true)
if [ -z "${empty_files}" ]; then
    ok "no empty file is shipped from includes.chroot"
else
    bad "empty files in includes.chroot: $(printf '%s' "${empty_files}" | tr '\n' ' ')"
fi

# greetd execs this directly, so it must carry the executable bit in the index.
if is_executable 'config/includes.chroot/usr/local/bin/fluorineos-greeter'; then
    ok "the greeter is executable where the build reads it"
else
    bad "the greeter is not executable, so greetd cannot start it"
fi

# --- Calamares structure --------------------------------------------------

# Calamares ships view modules and logic-only modules that need no file of
# their own, so the check names the modules this repository must configure: the
# ones whose defaults would otherwise decide the installation.
required_configs="welcome locale keyboard partition users unpackfs fstab
machineid packages bootloader shellprocess finished"
missing_config=""
for module in ${required_configs}; do
    if [ ! -f "${MODULES}/${module}.conf" ]; then
        missing_config="${missing_config} ${module}"
    fi
done

if [ -z "${missing_config}" ]; then
    ok "every installer module the repository must own has its configuration"
else
    bad "modules the repository must configure but does not:${missing_config}"
fi

# Same module twice in one phase means Calamares runs it twice; the second run
# sees an already-configured target.
duplicate_modules=$(awk '
    /^  - show:/ { phase = "show"; next }
    /^  - exec:/ { phase = "exec"; next }
    /^  - finished:/ { phase = "finished"; next }
    /^[[:space:]]+- / { print phase ":" $2 }
' "${SETTINGS}" | sort | uniq -d | cut -d: -f2 | sort -u || true)

if [ -z "${duplicate_modules}" ]; then
    ok "no module runs twice inside one installer phase"
else
    bad "modules repeated within a phase: $(printf '%s' "${duplicate_modules}" | tr '\n' ' ')"
fi

branding=$(sed -n 's/^branding:[[:space:]]*//p' "${SETTINGS}" | head -n 1 || true)
if [ -n "${ARTWORK}" ] && [ -n "${branding}" ]; then
    if [ -d "${ARTWORK}/calamares/branding/${branding}" ]; then
        ok "the installer branding directory exists (${branding})"
    else
        bad "settings.conf names branding '${branding}' that fluorine-artwork does not ship"
    fi
fi

# The installer deletes what only the live medium needs.
if grep -q 'calamares' "${MODULES}/packages.conf" &&
    grep -q 'live-config' "${MODULES}/packages.conf"; then
    ok "the packages step removes the installer and the live-system packages"
else
    bad "the installed system would keep calamares or the live packages"
fi

# --- Documentation set ----------------------------------------------------

missing_docs=""
for doc in INSTALLER INSTALL KNOWN_ISSUES SECURITY PRIVACY MAINTENANCE PERFORMANCE HARDWARE DESKTOP VERSIONING TROUBLESHOOTING BUILD RELEASE_ARTIFACTS CONTRIBUTING INDEX; do
    file="${REPO}/docs/${doc}.md"
    if [ ! -s "${file}" ]; then
        missing_docs="${missing_docs} docs/${doc}.md"
    fi
done

if [ -z "${missing_docs}" ]; then
    ok "every subsystem document is present and non-empty"
else
    bad "missing documentation:${missing_docs}"
fi

# --- Build integrity -------------------------------------------------------

# SOURCE_DATE_EPOCH is what stops two builds of one commit from differing only by
# their timestamps. It must default to the commit time, not the clock, and an
# explicit value must remain possible.
if grep -q 'SOURCE_DATE_EPOCH' "${REPO}/auto/build" &&
    grep -q -- 'log -1 --format=%ct' "${REPO}/auto/build" &&
    grep -q 'safe.directory' "${REPO}/auto/build"; then
    ok "auto/build derives SOURCE_DATE_EPOCH from the commit"
else
    bad "auto/build does not derive SOURCE_DATE_EPOCH from the commit"
fi

# Provenance is only useful if it names the packages and tools that shaped the
# image, not just the version.
if [ -x "${REPO}/scripts/build-info.sh" ] &&
    grep -q 'staged_packages' "${REPO}/scripts/build-info.sh" &&
    grep -q 'live_build' "${REPO}/scripts/build-info.sh"; then
    ok "the provenance script records versions, tools, and staged packages"
else
    bad "the provenance script is missing or incomplete"
fi

# A tag build passes the tag version in FLUORINE_VERSION. Provenance must record
# that value, or the release notes name a version the image was not built from.
if grep -q 'FLUORINE_VERSION' "${REPO}/scripts/build-info.sh"; then
    ok "the provenance script prefers FLUORINE_VERSION over VERSION"
else
    bad "the provenance script ignores FLUORINE_VERSION, so tag builds record the wrong version"
fi

# live-build state and every path in these scripts are relative to the repo
# root, so each entry point must move there before doing anything.
cwd_missing=""
for entry in auto/config auto/build auto/clean; do
    if ! grep -q 'REPO_ROOT' "${REPO}/${entry}" || ! grep -q 'cd --' "${REPO}/${entry}"; then
        cwd_missing="${cwd_missing} ${entry}"
    fi
done
if [ -z "${cwd_missing}" ]; then
    ok "the live-build entry points work from any working directory"
else
    bad "entry points depend on the caller's working directory:${cwd_missing}"
fi

if [ -x "${REPO}/scripts/build-preflight.sh" ] &&
    grep -q 'missing build tools' "${REPO}/scripts/build-preflight.sh"; then
    ok "the build preflight checks host dependencies"
else
    bad "the build preflight is missing or does not check tools"
fi

# Preflight must reject MSYS-style Windows paths, enforce the documented space
# floor, and validate staged packages rather than only counting them.
preflight_gaps=""
grep -q '/\[A-Za-z\]/\*' "${REPO}/scripts/build-preflight.sh" ||
    preflight_gaps="${preflight_gaps} windows-path"
grep -q '8388608' "${REPO}/scripts/build-preflight.sh" ||
    preflight_gaps="${preflight_gaps} disk-floor"
grep -q 'dpkg-deb -f' "${REPO}/scripts/build-preflight.sh" ||
    preflight_gaps="${preflight_gaps} staged-validation"
grep -q 'df -PT' "${REPO}/scripts/build-preflight.sh" ||
    preflight_gaps="${preflight_gaps} filesystem-type"
if [ -z "${preflight_gaps}" ]; then
    ok "the build preflight rejects Windows paths and invalid staged packages"
else
    bad "the build preflight does not check:${preflight_gaps}"
fi

# An ambiguous ISO glob could publish a stale artifact from an earlier run.
if grep -q 'Expected exactly one built ISO' "${REPO}/.github/workflows/build-iso.yml"; then
    ok "the release workflow requires exactly one built ISO"
else
    bad "the release workflow picks the first matching ISO instead of requiring one"
fi

if grep -q 'scripts/build-preflight.sh' "${REPO}/.github/workflows/build-iso.yml" &&
    grep -q 'build-info.txt' "${REPO}/.github/workflows/build-iso.yml"; then
    ok "the release workflow runs the preflight and attaches provenance"
else
    bad "the release workflow does not run the preflight or attach provenance"
fi

if grep -q 'files:' "${REPO}/.github/workflows/build-iso.yml" &&
    sed -n '/files:/,$p' "${REPO}/.github/workflows/build-iso.yml" | grep -q 'build-info.txt'; then
    ok "provenance is attached to the published release"
else
    bad "provenance is not attached to the release"
fi

# Reproducibility: a Windows checkout must not turn a config into CRLF, because
# the shebang stops resolving and the service fails at boot.
# Check one file at a time. Recursive grep on this MSYS build of grep
# reports LF-only files as matches, so the recursive form produced a false
# failure on the Windows checkout while a per-file check is accurate.
crlf=""
while IFS= read -r file; do
    if LC_ALL=C grep -qUI $'\r' "${file}" 2>/dev/null; then
        crlf="${crlf} ${file}"
    fi
done < <(find "${REPO}/config" "${REPO}/auto" -type f 2>/dev/null | LC_ALL=C sort)
if [ -z "${crlf}" ]; then
    ok "no CRLF line endings in the build inputs"
else
    bad "CRLF line endings:${crlf}"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
