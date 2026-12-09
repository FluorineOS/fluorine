# Dependency and Supply Chain Inventory

What FluorineOS installs, where every byte comes from, and which parts of that chain
are trusted, pinned, or only assumed. The manifests and workflow files remain the
source of truth for individual entries; this document records the trust model and the
facts that are not visible from a single package name.

Refresh it whenever a package list, APT source, workflow action, or staged package
changes. `tests/validation/dependencies-test.sh` fails when this document and the tree
disagree about counts, sources, or pinned actions.

## Debian packages by manifest

Every package comes from Debian 13 `trixie` or `trixie-backports`. There are no
version pins in the manifests, so the candidate is whatever `trixie` carries at build
time; `build-info.txt` records the versions that were actually installed.

| Manifest | Packages | Supplies |
| --- | --- | --- |
| `base.list.chroot` | 28 | Kernel, systemd, NetworkManager, PipeWire, firewall, fonts, console and user tools, installer runtime libraries, unattended security updates |
| `hardware.list.chroot` | 36 | Firmware, microcode, wireless, VA-API and Vulkan, audio capture, storage, power, printing, accessibility, bar layer-shell |
| `hyprland.list.chroot` | 32 | Hyprland and its session tools, CJK input methods, screen recording and clipboard persistence, portals, greeter, bar, launcher, file manager |
| `installer.list.chroot` | 15 | Calamares, GRUB EFI, live-boot, LUKS, Btrfs, filesystem tools, os-prober, squashfs-tools |
| `fluorine.list.chroot_install` | 5 | The three project packages, `cryptsetup-initramfs`, and `snapper` |

The `_install` suffix is a live-build pass selector: those five names come from
`config/packages.chroot`, and live-build consumes that local repository during the
install pass, so a list that asked for them again in the live pass would fail with
no installation candidate. The packages are installed once, in the same chroot the
live system is built from.

No package appears in more than one manifest. Some entries are also declared in
`fluorine-desktop`'s `Depends` (`git`, `jq`, `python3`, `udisks2`, `polkitd`, `sudo`);
the duplication is deliberate, because the image must remain coherent even if the
desktop package metadata changes, and APT installs a duplicated dependency once.

`mesa-utils` is a desktop package dependency because `docs/HARDWARE_COMPATIBILITY.md`
uses it for graphics diagnostics.

`wget` is the one base entry with no consumer in the image or in the shipped desktop
utilities. It is retained as a general-purpose user tool rather than as a build or
runtime dependency; nothing breaks if it is removed. `curl` is different: `flr-doctor`
uses it for the APT repository reachability check and degrades to an INFO finding when
it is absent, so the base manifest is its only declaration in this tree.

## APT sources

| Source | URL | Suite | Verification |
| --- | --- | --- | --- |
| Debian primary | `https://deb.debian.org/debian` | `trixie` | `debian-archive-keyring`, GPG |
| Debian backports | `https://deb.debian.org/debian` | `trixie-backports` | `debian-archive-keyring`, GPG, pinned |
| FluorineOS archive | `https://fluorineos.github.io/apt-repo` | `trixie` | Project key, `arch=amd64` |

All configured sources use HTTPS. APT also verifies Debian metadata against
`debian-archive-keyring`; HTTPS protects repository requests and metadata in transit.

`config/archives/backports.pref.chroot` matches the verified Debian Backports
origin and `trixie-backports` codename at priority 100, matching Debian's
not-automatic backports default. It applies only to the Hyprland dependency
family: `hyprland*`, `hypridle*`, `hyprlock*`, `libaquamarine*`, `libhypr*`,
`xdg-desktop-portal-hyprland`, and `wayland-protocols`.
Everything else keeps ordinary trixie resolution. The `.binary` copies are identical
and apply to the binary stage.

That priority cannot install `libxkbcommon0`: Hyprland 0.55 requires 1.12.3 or
newer, trixie ships 1.7.0, and apt will not select a priority-100 candidate over
the installed copy, so the solver calls the dependency unsatisfiable. The
`libxkbcommon0`, `libxkbcommon-x11-0` and `libxkbregistry0` names therefore carry their own stanza
at the standard backports priority of 500. APT applies the first paragraph that
matches a package name, so that stanza comes first in the file; every other name
and every other package keeps the not-automatic default.

### Project archive trust

The archive is a `reprepro` tree published as static files by GitHub Pages. Releases are
signed by one Ed25519 key:

- UID: `FluorineOS Archive Signing Key <gowthamgkofficial@gmail.com>`
- Fingerprint: `DCF8 D117 1411 43E6 5F93  0B55 206E 4955 40B3 6253`
- Created: 2026-11-22
- Expiry: none
- Capability: signing and certification (`[SC]`)

The build tree carries the key three times by design: `config/archives/fluorine.key.chroot`
for the chroot APT configuration, `fluorine.key.binary` for the binary stage, and the
published `fluorineos-archive-keyring.asc` used to build the `fluorine-keyring` package.
The test suite checks that all copies are byte-identical. live-build installs the key into
the build chroot's `/etc/apt/trusted.gpg.d` and removes it again before the image is
assembled, so the installed system does not inherit a globally trusted key from this tree.

The installed system gets the key from `fluorine-keyring`: it installs
`/usr/share/keyrings/fluorineos-archive-keyring.gpg` and
`/etc/apt/sources.list.d/fluorineos.sources` with `Signed-By`, which scopes the key to the
project archive instead of trusting it for every source.

## Staged project packages

These binaries are built outside this repository and copied into `config/packages.chroot`.
They are installed from the local filesystem, not downloaded by APT.

| Package | Version | Source repository | License |
| --- | --- | --- | --- |
| `fluorine-desktop` | 0.18.10 staged | `FluorineOS/fluorine-desktop` | MIT |
| `fluorine-artwork` | 0.9.3 staged | `FluorineOS/fluorine-artwork` | MIT |
| `fluorine-keyring` | 0.0.2 | `FluorineOS/fluorine-keyring` | MIT |

The `.deb` files carry no GPG signature. Provenance is the source repository and the
version in the filename; `build-config-test.sh` warns when a staged version lags its
source changelog, and `scripts/build-info.sh` records the installed versions in the
release evidence. A staged `.deb` must be rebuilt from its source before an image
can carry changes made after that artifact was produced.

## Build host and CI tooling

`docs/BUILD.md` lists the host packages (`live-build`, `debootstrap`, `xorriso`,
`squashfs-tools`, GRUB and syslinux payloads, `mtools`, `dosfstools`, QEMU, OVMF,
`ca-certificates`, `git`, `sudo`). Versions are not pinned: live-build images are built
against current trixie, and `scripts/build-info.sh` captures the tool versions that
produced each artifact.

The build workflow runs inside the `debian:trixie` container image, a mutable tag, and
installs its build dependencies with `apt-get install` without version constraints. The
validation workflow runs on `ubuntu-24.04` and installs `shellcheck`, `jq`, `lua5.4`,
`python3-yaml`, `desktop-file-utils`, and `xz-utils` the same way.

### GitHub Actions

Every action is pinned to a full commit SHA so a moved tag cannot change the code that
runs with the workflow token. The comment records the major version the SHA belongs to;
updating an action means replacing both the SHA and, when needed, the comment.

| Action | Pinned commit | Version |
| --- | --- | --- |
| `actions/checkout` | `11d5960a326750d5838078e36cf38b85af677262` | v4 |
| `actions/cache` | `0057852bfaa89a56745cba8c7296529d2fc39830` | v4 |
| `actions/upload-artifact` | `ea165f8d65b6e75b540449e92b4886f43607fa02` | v4 |
| `softprops/action-gh-release` | `3bb12739c298aeb8a4eeaf626c5b8d85266b0e65` | v2 |

`.github/dependabot.yml` proposes a weekly SHA update for these actions; the tag
comment is what makes the resulting diff reviewable. The validation workflow
requests `contents: read` only and references no secret. The
build workflow needs `contents: write` to publish a release and runs its build as root
inside the container, which is why its trigger is limited to version tags and manual
dispatch.

## Runtime dependencies in the image

The desktop session's dependency list lives in `fluorine-desktop`'s `Depends` field. In
this tree, the base manifest adds the tools that must exist before or independently of
that package: `curl` for `flr-doctor`, `jq` for `flr-keys`, `git` for `flr-sync`, and
`python3` through the desktop dependency chain for the Python utilities.

Shipped Python code uses the standard library only (`argparse`, `configparser`, `json`,
`pathlib`, `re`, `sys`, `yaml`). `PyYAML` is needed by the validation suite, not by the
image. No Python package is installed from PyPI at build time or at runtime. Shell
tooling in the image relies on Bash, coreutils, and the utilities named above.

## Assets and licensing

- Repository code and documentation: MIT, see `LICENSE`.
- Shipped wallpapers, Plymouth theme, GRUB theme, icons, and fonts: produced by
  `fluorine-artwork` (MIT) and installed through its package. Wallpaper PNGs are rendered
  from SVG sources at package build time with `rsvg-convert`.
- `fluorine-banner.png` and `fluorine-logo.png` at the repository root are site assets.
  Shipped artwork comes from `fluorine-artwork`, not from copies in this tree.
- All Debian packages keep their own licenses, installed under
  `/usr/share/doc/<package>/copyright`; nothing is vendored or relicensed by this tree.
- No asset is downloaded at build time. The only network fetches are APT package
  retrieval during the build and the public companion repositories cloned read-only by CI.

## Validation

`tests/validation/dependencies-test.sh` checks the parts of this inventory that can be
verified offline: manifest counts, package-name syntax and duplicates, archive URLs and
architecture scoping, key-copy identity, staged package coverage, action pinning, and the
presence of every source and action named here. `build-config-test.sh` covers backports
pin coverage and staged package metadata, and `shell-hygiene-test.sh` covers how the
build scripts source each other.

Static checks cannot prove that a Debian candidate resolves, that the archive answers, or
that a staged package installs. Those require the network, `apt-cache`, and a build; see
the residual risks below.

## Residual risks

1. The archive signing key has no expiry. A compromise is contained only by rotating the
   key, rebuilding `fluorine-keyring`, and shipping an image with the new key.
2. The archive is hosted on GitHub Pages. Availability and access control are outside the
   project; an outage or a repository compromise affects both the packages and the
   website that serves them.
3. Staged project packages are unsigned. The build trusts the files in
   `config/packages.chroot`; only their package metadata and version lag are checked.
4. The `debian:trixie` container tag and all CI `apt-get install` versions move. Builds
   are reproducible in inputs, not in toolchain bytes, and `build-info.txt` is the record
   of what actually ran.
5. The build chroot trusts the project key globally for its own archive during the chroot
   stage. The installed system scopes it through `Signed-By`; the difference is a
   live-build mechanism, not a decision of this tree.
6. Release checksums are published beside the ISO but are not signed, and the container
   image digest is not pinned. Verifying an ISO proves it matches the published checksum,
   not who built it.
7. The validation workflow clones `fluorine-desktop` and `fluorine-artwork` at
their default branch. A companion change can therefore affect this repository's
checks without a commit here; a failed clone degrades to `SKIP`, not a failure.
8. There is no SBOM or provenance attestation for the image. The package manifests,
   `build-info.txt`, and this document are the current substitute.
