# Versioning

One version number, `VERSION`, at the repository root, is the only value anyone
edits to change the OS version. Everything else is either generated from it at
build time or updated by hand at release time, and this document says which is
which. `docs/MAINTENANCE.md` places it in the release sequence;
`tests/validation/release-consistency-test.sh` enforces it.

`VERSION` is a bare `MAJOR.MINOR.PATCH`, for example `0.4.0`. `auto/config`
rejects anything else before `lb config` runs, and this document is where the
rule is stated and the bump procedure lives.

## Generated at build time

| Artifact | Produced by | Value |
| --- | --- | --- |
| `config/includes.chroot/usr/share/fluorineos/version` | `auto/config` | `VERSION`, one line, mode 0644 |
| `/etc/os-release` (`VERSION`, `VERSION_ID`, `VERSION_CODENAME`, `PRETTY_NAME`, `DOCUMENTATION_URL`) | `config/hooks/normal/0100-branding.hook.chroot` | Read from the file above; the codename and URL are fixed project facts |
| `/etc/issue` first line | same hook | Read from the file above |
| ISO filename, volume label, application id | `auto/config` | `FluorineOS-<version>-amd64.iso`, `FLUORINEOS_<major>_<minor>_<patch>`, `FluorineOS <version>` |
| Release asset name, checksum sidecar | `.github/workflows/build-iso.yml` | Derived from the tag |

The generated file is gitignored. It exists only inside a build tree, so the
image identity cannot be committed out of step with `VERSION`. If it is missing
when the hook runs, the hook stops the build and says to run `auto/config`,
rather than writing an empty or default version.

Installed desktop diagnostics read `VERSION_ID` from `/etc/os-release`, which
the branding hook generates from that same file. Configuration headers do not
carry a second copy of the FluorineOS version. `flr-sync --version` reports the
independent `flr-sync` application version, not the OS release.

The codename in `PRETTY_NAME` (`Trixie`) and the architecture are not version
values: they are fixed properties of the project identity, and changing either
is a project decision rather than a version bump.

## Updated by hand at release

| Reference | Who updates it | Check that catches it |
| --- | --- | --- |
| `VERSION` | Maintainer, first step of a release | `release-consistency-test.sh` format check |
| Git tag `vX.Y.Z` | Maintainer, after the version is fixed | tag format and tag-vs-VERSION warnings |
| `README.md` download table, links, and filenames | Maintainer, at publish time | README must equal the newest tag |
| Calamares branding `version`, `shortVersion`, `versionedName` | Maintainer, in the `fluorine-artwork` repository | compared with `VERSION` when that checkout is present |
| `debian/changelog` per package, staged `.deb` in `config/packages.chroot` | Maintainer, per package build | `build-config-test.sh` warns until the staged package matches its source |
| Release notes and workflow highlights | Maintainer, when publishing | the checks only verify the Secure Boot statement, not the highlights |

The README intentionally tracks the **newest published release**, not the next
`VERSION`. That is why the suite compares it with the tag instead of with
`VERSION`, and why a tag behind `VERSION` is a warning rather than a failure:
between a bump and a release the two disagree by design.

## Bumping the version

1. Edit `VERSION`. Nothing else is required for the image identity.
2. Run `bash tests/run-all.sh`. Expect a warning that the newest tag is behind
   `VERSION`; nothing else should fail.
3. Rebuild each `fluorine-*` package whose contents changed, copy the `.deb` into
   `config/packages.chroot/`, and confirm `build-config-test.sh` reports no
   staged-version warning.
4. Update the branding in `fluorine-artwork` and confirm
   `release-consistency-test.sh` passes the three branding comparisons.
5. Update `README.md` to the version being published, including the download
   links and the file names in the commands.
6. Tag `v<version>` and push the tag only with explicit release approval. The tag
   is what the build workflow reads; a push of a tag publishes.
7. After publishing, confirm `release-consistency-test.sh` reports no warnings.

## What the checks guarantee

| Check | Guarantee |
| --- | --- |
| `VERSION` format | A bare `MAJOR.MINOR.PATCH`, before anything reads it |
| Hook has no hardcoded version | The image identity cannot drift from `VERSION` |
| Hook reads the generated path | The path the hook uses is the path `auto/config` writes |
| Generated file is gitignored | A stale generated identity cannot be committed |
| Hook validates the value | A malformed generated file stops the build, not the boot |
| Branding comparison | The installer shows the same version as the image |
| Tag format and ordering | A tag is always parseable to a version; a stale tag warns |
| README equals newest tag | The public download page cannot point at a missing file |
| `build-config-test.sh` ISO identity | Filename, volume label, and application id derive from `VERSION` |
| `VER-01` on an artifact | A built ISO or installed root agrees with the checkout that produced it |

## Not centralised, on purpose

These are literals that appear more than once and are **not** generated. Each
was considered and left alone:

- **`trixie` and `amd64`** appear in `auto/config`, package-list names, docs, and
  the test plan. There is one architecture and one base distribution by policy;
  templating them would suggest a configurability the project does not support.
  `build-config-test.sh` checks the build configuration for both.
- **Package lists** name packages, not versions. Versions come from the archive
  at build time; nothing in the tree pins them.
- **Hook ordering prefixes** are part of the hooks' identity and are checked for
  uniqueness rather than generated.
- **`tests/validation/phase2-test.sh` fixtures** use a synthetic OS version as
  parser input, so it does not track `VERSION`. Their package-version examples
  represent the canonical release package versions and change only when that
  release state changes.
- **Documentation prose** may name a version when explaining a historical
  decision. Those mentions are descriptive; the suite does not treat them as
  claims.

The generated identity covers what a user can see and what a bug report quotes.
Everything else above is either a policy constant or a release-time manual step,
and the checks fail loudly on the two that can silently break a release: a second
hardcoded copy of the version, and a README that points at a file that does not
exist.
