#!/usr/bin/env bash
set -euo pipefail

# Validate the release boundary shared by the OS, package sources, APT archive,
# and website. This intentionally uses checked-out public repositories rather
# than live network responses so one run has a reproducible input set.
#
# Run: bash tests/validation/cross-repository-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
PASS=0
FAIL=0
shopt -s nullglob
EXPECTED_RELEASE_SHA256=bce11aaaa52c8da7b63501b743b28687ed9bd04c856ea9ad615cd20dc1d6682a
EXPECTED_ARCHIVE_FINGERPRINT=DCF8D117141143E65F930B55206E495540B36253

ok() {
    PASS=$((PASS + 1))
    printf 'PASS  %s\n' "$1"
}

bad() {
    FAIL=$((FAIL + 1))
    printf 'FAIL  %s\n' "$1"
}

find_repo() {
    local name=$1
    local candidate

    # This workspace's own checkouts come first: an older clone kept in the
    # sibling or workspace layout would otherwise validate source that is not
    # under review and report a pass for it.
    for candidate in "${REPO}/.audit/repos/${name}" \
        "${REPO}/../${name}" \
        "${REPO}/../../../fluorine-workspace/${name}"; do
        if [ -d "${candidate}/.git" ]; then
            printf '%s\n' "${candidate}"
            return 0
        fi
    done
    return 1
}

source_version() {
    local package_repo=$1
    local version=""

    if git -C "${package_repo}" cat-file -e origin/main:debian/changelog 2>/dev/null; then
        version=$(git -C "${package_repo}" show origin/main:debian/changelog |
            sed -n '1s/^[^(]*(\([^)]*\)).*/\1/p')
    else
        version=$(sed -n '1s/^[^(]*(\([^)]*\)).*/\1/p' \
            "${package_repo}/debian/changelog")
    fi
    printf '%s\n' "${version}"
}

apt_record() {
    local wanted=$1

    awk -v wanted="${wanted}" '
        BEGIN { RS = ""; FS = "\n" }
        {
            package = version = filename = size = sha256 = ""
            depends = "__NONE__"
            in_depends = 0
            for (i = 1; i <= NF; i++) {
                line = $i
                if (line ~ /^Package: /) {
                    package = substr(line, 10)
                } else if (line ~ /^Version: /) {
                    version = substr(line, 10)
                } else if (line ~ /^Filename: /) {
                    filename = substr(line, 11)
                } else if (line ~ /^Size: /) {
                    size = substr(line, 7)
                } else if (line ~ /^SHA256: /) {
                    sha256 = tolower(substr(line, 9))
                } else if (line ~ /^Depends: /) {
                    depends = substr(line, 10)
                    in_depends = 1
                } else if (in_depends && line ~ /^[[:space:]]/) {
                    depends = depends " " line
                } else if (in_depends) {
                    in_depends = 0
                }
            }
            if (package == wanted) {
                count++
                printf "%s\t%s\t%s\t%s\t%s\n", \
                    version, filename, size, sha256, depends
            }
        }
        END { if (count != 1) exit 1 }
    ' "${INDEX}"
}

normalize_field() {
    printf '%s\n' "${1:-}" |
        tr '\n' ' ' |
        sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//'
}

required_repos=(fluorine-desktop fluorine-artwork fluorine-keyring apt-repo fluorine-website)
declare -A CHECKOUTS=()
missing_repo=0
for name in "${required_repos[@]}"; do
    if path=$(find_repo "${name}"); then
        CHECKOUTS["${name}"]=${path}
    else
        bad "required companion checkout is missing: ${name}"
        missing_repo=1
    fi
done

if [ "${missing_repo}" -ne 0 ]; then
    printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
    exit 1
fi

APT_REPO=${CHECKOUTS[apt-repo]}
WEBSITE=${CHECKOUTS[fluorine-website]}
INDEX="${APT_REPO}/dists/trixie/main/binary-amd64/Packages"
RELEASE="${APT_REPO}/dists/trixie/Release"
KEY="${APT_REPO}/fluorineos-archive-keyring.asc"

# The website is one source of public release instructions, not a second
# authority for the historical release digest or package versions.
version=$(tr -d '[:space:]' <"${REPO}/VERSION")
website_version=$(sed -n 's/^[[:space:]]*"version":[[:space:]]*"\([^"]*\)".*/\1/p' \
    "${WEBSITE}/package.json" | head -n 1)
if [ "${website_version}" = "${version}" ]; then
    ok "website package version matches FluorineOS VERSION (${version})"
else
    bad "website package version is ${website_version:-missing}, expected ${version}"
fi

readme_digest=$(sed -n 's/^| SHA-256 | `\([^`]*\)` |$/\1/p' \
    "${REPO}/README.md" | head -n 1)
website_digest=$(sed -n 's/^[[:space:]]*digest:[[:space:]]*"\([0-9a-f]*\)",/\1/p' \
    "${WEBSITE}/src/components/ArchitectureInstall.tsx" | head -n 1)
if [[ "${readme_digest}" =~ ^[a-f0-9]{64}$ ]] &&
    [ "${readme_digest}" = "${EXPECTED_RELEASE_SHA256}" ]; then
    ok "README release digest is canonical and exactly 64 hexadecimal characters"
else
    bad "README release digest is malformed or differs from the canonical release digest"
fi
if [ "${website_digest}" = "${readme_digest}" ]; then
    ok "website and README use the same release digest"
else
    bad "website digest ${website_digest:-missing} differs from README ${readme_digest:-missing}"
fi

changelog="${WEBSITE}/src/app/changelog/page.tsx"
for release_package in \
    "fluorine-desktop 0.17.3" \
    "fluorine-artwork 0.8.4" \
    "fluorine-keyring 0.0.2"; do
    if grep -Fq "${release_package}" "${changelog}"; then
        ok "website v0.3.0 changelog records ${release_package}"
    else
        bad "website v0.3.0 changelog does not record ${release_package}"
    fi
done

install_page="${WEBSITE}/src/components/ArchitectureInstall.tsx"
install_matches=(
    "https://fluorineos.github.io/apt-repo/fluorineos-archive-keyring.asc"
    "URIs: https://fluorineos.github.io/apt-repo"
    "Suites: trixie"
    "Components: main"
    "Architectures: amd64"
    "Signed-By: /usr/share/keyrings/fluorineos-archive-keyring.asc"
    "sudo apt-get install -y fluorine-keyring"
    "sudo apt-get install -y fluorine-desktop"
)
website_install_valid=1
for text in "${install_matches[@]}"; do
    if ! grep -Fq "${text}" "${install_page}"; then
        website_install_valid=0
        bad "website APT instructions omit: ${text}"
    fi
done
if [ "${website_install_valid}" -eq 1 ]; then
    ok "website APT instructions use the official signed trixie source"
fi

keyring_source="${CHECKOUTS[fluorine-keyring]}/fluorineos.sources"
for text in \
    "URIs: https://fluorineos.github.io/apt-repo" \
    "Suites: trixie" \
    "Components: main" \
    "Architectures: amd64" \
    "Signed-By: /usr/share/keyrings/fluorineos-archive-keyring.gpg"; do
    if grep -qxF "${text}" "${keyring_source}"; then
        ok "keyring source definition contains ${text}"
    else
        bad "keyring source definition differs: ${text}"
    fi
done

first_update=$(grep -nF 'sudo apt-get update' "${install_page}" | sed -n '1s/:.*//p')
second_update=$(grep -nF 'sudo apt-get update' "${install_page}" | sed -n '2s/:.*//p')
install_keyring=$(grep -nF 'sudo apt-get install -y fluorine-keyring' \
    "${install_page}" | head -n 1 | cut -d: -f1)
install_desktop=$(grep -nF 'sudo apt-get install -y fluorine-desktop' \
    "${install_page}" | head -n 1 | cut -d: -f1)
if [[ "${first_update}" =~ ^[0-9]+$ && "${second_update}" =~ ^[0-9]+$ &&
    "${install_keyring}" =~ ^[0-9]+$ && "${install_desktop}" =~ ^[0-9]+$ ]] &&
    ((first_update < install_keyring && install_keyring < second_update &&
        second_update < install_desktop)); then
    ok "website verifies the archive before keyring install and refreshes before desktop install"
else
    bad "website APT steps are not ordered update, keyring, update, desktop"
fi

if [ -s "${INDEX}" ] && [ -s "${RELEASE}" ] && [ -s "${KEY}" ]; then
    ok "signed APT release, package index, and public key are present"
else
    bad "APT release metadata, package index, or public key is missing"
fi

if [ -s "${INDEX}" ] && [ -s "${RELEASE}" ]; then
    read -r expected_index_sha expected_index_size < <(
        awk '
            /^SHA256:/ { in_sha = 1; next }
            in_sha && /^[^[:space:]]/ { exit }
            in_sha && $3 == "main/binary-amd64/Packages" {
                print tolower($1), $2
                exit
            }
        ' "${RELEASE}"
    )
    actual_index_sha=$(sha256sum "${INDEX}" | awk '{ print tolower($1) }')
    actual_index_size=$(stat -c '%s' "${INDEX}")
    if [ "${expected_index_sha:-}" = "${actual_index_sha}" ] &&
        [ "${expected_index_size:-}" = "${actual_index_size}" ]; then
        ok "Release metadata authenticates the exact package index digest and size"
    else
        bad "Release metadata does not match the package index digest or size"
    fi

    if grep -qx 'Origin: FluorineOS' "${RELEASE}" &&
        grep -qx 'Codename: trixie' "${RELEASE}" &&
        grep -qx 'Architectures: amd64' "${RELEASE}" &&
        grep -qx 'Components: main' "${RELEASE}"; then
        ok "APT release identity is FluorineOS trixie amd64/main"
    else
        bad "APT release identity or suite differs from the documented archive"
    fi
fi

if command -v gpg >/dev/null 2>&1 && [ -s "${KEY}" ]; then
    gnupg_home=$(mktemp -d)
    chmod 0700 "${gnupg_home}"
    export GNUPGHOME=${gnupg_home}
    fingerprint=$(gpg --batch --with-colons --show-keys "${KEY}" 2>/dev/null |
        awk -F: '$1 == "fpr" { print $10; exit }')
    if [ "${fingerprint}" = "${EXPECTED_ARCHIVE_FINGERPRINT}" ]; then
        ok "archive public key matches the documented signing fingerprint"
    else
        bad "archive key fingerprint is ${fingerprint:-missing}, expected ${EXPECTED_ARCHIVE_FINGERPRINT}"
    fi

    if gpg --batch --quiet --import "${KEY}" >/dev/null 2>&1 &&
        gpg --batch --verify "${APT_REPO}/dists/trixie/Release.gpg" "${RELEASE}" >/dev/null 2>&1 &&
        gpg --batch --verify "${APT_REPO}/dists/trixie/InRelease" >/dev/null 2>&1; then
        ok "Release.gpg and InRelease signatures verify against the archive key"
    else
        bad "APT Release signatures do not verify against the archive key"
    fi
    rm -rf -- "${gnupg_home}"
else
    bad "gpg or the archive public key is unavailable for signature verification"
fi

for package in fluorine-desktop fluorine-artwork fluorine-keyring; do
    package_repo=${CHECKOUTS[${package}]}
    version=$(source_version "${package_repo}")
    if [[ ! "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        bad "${package} source version is invalid: ${version:-missing}"
        continue
    fi

    staged_debs=("${REPO}/config/packages.chroot/${package}_"*.deb)
    if [ "${#staged_debs[@]}" -ne 1 ]; then
        bad "${package} has ${#staged_debs[@]} staged package files; expected one"
    else
        staged_version=$(dpkg-deb -f "${staged_debs[0]}" Version)
        if [ "${staged_version}" = "${version}" ]; then
            ok "${package} staged package matches source version ${version}"
        else
            bad "${package} staged version ${staged_version} differs from source ${version}"
        fi
    fi

    if [ ! -s "${INDEX}" ]; then
        bad "${package} cannot be checked because the APT package index is unavailable"
        continue
    fi

    if record=$(apt_record "${package}"); then
        IFS=$'\t' read -r indexed_version filename indexed_size indexed_sha indexed_depends \
            <<<"${record}"
        if [ "${indexed_depends}" = "__NONE__" ]; then
            indexed_depends=""
        fi
    else
        bad "${package} must have exactly one stanza in the APT package index"
        continue
    fi

    if [ "${indexed_version}" = "${version}" ]; then
        ok "${package} APT version matches source main (${version})"
    else
        bad "${package} APT version ${indexed_version} is stale against source ${version}"
    fi

    archive_deb="${APT_REPO}/${filename}"
    if [ -z "${filename}" ] || [ ! -s "${archive_deb}" ]; then
        bad "${package} indexed package payload is missing: ${filename:-no filename}"
        continue
    fi

    actual_sha=$(sha256sum "${archive_deb}" | awk '{ print tolower($1) }')
    actual_size=$(stat -c '%s' "${archive_deb}")
    if [ "${actual_sha}" = "${indexed_sha}" ] && [ "${actual_size}" = "${indexed_size}" ]; then
        ok "${package} APT payload matches its indexed SHA-256 and size"
    else
        bad "${package} APT payload differs from its indexed SHA-256 or size"
    fi

    deb_package=$(dpkg-deb -f "${archive_deb}" Package)
    deb_version=$(dpkg-deb -f "${archive_deb}" Version)
    deb_architecture=$(dpkg-deb -f "${archive_deb}" Architecture)
    deb_depends=$(dpkg-deb -f "${archive_deb}" Depends 2>/dev/null || true)
    if [ "${deb_package}" = "${package}" ] &&
        [ "${deb_version}" = "${indexed_version}" ] &&
        [ "${deb_architecture}" = "all" ]; then
        ok "${package} payload control metadata matches the index"
    else
        bad "${package} payload control metadata does not match the index"
    fi

    if [ "$(normalize_field "${deb_depends}")" = "$(normalize_field "${indexed_depends}")" ]; then
        ok "${package} dependency metadata matches between .deb and APT index"
    else
        bad "${package} dependency metadata differs between .deb and APT index"
    fi

    if [ "${#staged_debs[@]}" -eq 1 ]; then
        staged_sha=$(sha256sum "${staged_debs[0]}" | awk '{ print tolower($1) }')
        if [ "${staged_sha}" = "${actual_sha}" ]; then
            ok "${package} offline bundle matches the APT payload"
        else
            bad "${package} offline bundle is not the APT archive payload"
        fi
    fi
done

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
