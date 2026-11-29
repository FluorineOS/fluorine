# Release artifacts

A FluorineOS release is three files, and one of them exists to check the other
two:

| File | Purpose |
| --- | --- |
| `FluorineOS-<version>-amd64.iso` | The image |
| `FluorineOS-<version>-amd64.iso.sha256` | `sha256sum` sidecar for the image |
| `build-info.txt` | Provenance: commit, version, staged packages, tool versions |

The naming is fixed by `auto/config` (ISO identity), the release workflow
(asset name and sidecar), and `scripts/build-info.sh` (provenance). The
verifier below enforces the same convention from the outside.

## Verifying a download

```sh
bash scripts/release-verify.sh verify --dir . --version 0.4.0
```

Defaults: `--dir .`, `--arch amd64`, `--version` from the repository `VERSION`
file, `--manifest <iso>.sha256`. Exit status is 0 when every check passed, 1 when
any failed, 2 for a usage error.

What it checks:

| Check | Failure means |
| --- | --- |
| Expected artifact present | The download is incomplete or the version is wrong |
| Manifest name matches the artifact | A sidecar from another version or another file |
| Every manifest line well formed | A digest shorter than 64 hex digits, a missing filename, an absolute path, or `..` |
| No duplicate entries | The manifest says two things about one file |
| Checksum matches | The bytes changed after checksumming |
| Listed file exists and is not empty | A truncated or partially downloaded artifact |
| Manifest lists the image | A sidecar that does not cover the artifact beside it |
| No unlisted `FluorineOS-*` file | A stray artifact that would be mistaken for part of the release; `--allow-extra` downgrades this to a warning |
| `build-info.txt` version and commit | Provenance for a different build |
| `git_dirty=yes` in provenance | The image came from a tree with uncommitted changes; a warning, not a failure |

It never writes, moves, or deletes anything in the directory it checks.

## Generating the sidecar

```sh
bash scripts/release-verify.sh generate --dir dist --version 0.4.0
```

Writes `dist/FluorineOS-0.4.0-amd64.iso.sha256` in `sha256sum` format with a bare
filename, then re-reads its own output and compares it. It refuses to overwrite
an existing sidecar (exit 3) and refuses to run when the image is absent. The
release workflow produces the same sidecar with `sha256sum`; this mode exists so
a local build or a mirror operator can reproduce it without shelling out by hand.

## Example output

Synthetic files, not an image:

```text
$ bash scripts/release-verify.sh verify --dir /tmp/demo-release --version 0.4.0
Release verification for 0.4.0 (amd64)
Directory: /tmp/demo-release

PASS  the expected artifact is present (FluorineOS-0.4.0-amd64.iso)
PASS  the manifest name matches the artifact
PASS  every manifest line is well formed
PASS  the manifest lists 1 entry(ies)
PASS  the manifest has no duplicate entries
PASS  checksum matches: FluorineOS-0.4.0-amd64.iso
PASS  no unlisted FluorineOS artifact is present
PASS  provenance records the expected version
PASS  provenance records a commit (0123456789ab)

Checksums verify file integrity against this manifest. They do not prove
who published it: treat the checksum source as trusted only if you obtained
it independently of the artifact.

Summary: 9 passed, 0 warnings, 0 failed
```

After one byte is appended to the image:

```text
FAIL  checksum mismatch: FluorineOS-0.4.0-amd64.iso (expected 5d0f..., computed 8c31...)

Summary: 8 passed, 0 warnings, 1 failed
```

## A checksum is not a signature

A sidecar proves that a file matches the sidecar. It says nothing about who
produced either one. Anyone who can replace the image can replace the sidecar in
the same upload, and a checksum fetched from the same page as the file has no
independent authority.

| Question | Answered by a checksum | Answered by a signature |
| --- | --- | --- |
| Did the download complete intact? | yes | yes |
| Do two copies match? | yes | yes |
| Did the publisher create these bytes? | no | yes, if the key is trusted |
| Was the file altered on the server? | only if the checksum came from elsewhere | yes |
| Is this build's source what the project claims? | no | only if provenance is signed too |

Practical rule for a user: obtain the checksum from a second channel (the
project page, this document, a mirror you trust) before trusting it. For the APT
archive, the package manager already verifies signatures; the ISO has no such
layer.

## Signing: design only, not implemented

No signing key was created, no key material was handled, and no artifact was
signed. Any signature on a release today would be invented; there is none.

The realistic option for this project is a detached signature over the sidecar,
because the sidecar already covers the image:

1. **Key type.** A dedicated release key, separate from the APT archive key in
   `config/archives/fluorine.key.chroot`. One key with two jobs cannot be rotated
   or revoked independently.
2. **Format.** `minisign` or `signify` produce a small detached signature and a
   public key short enough to paste into documentation. OpenPGP is the
   alternative, at the cost of a larger trust story.
3. **Signing in CI.** Sign in the release job only, with the key held as a
   repository secret and the signing step gated on a tag. A pull request must
   never reach the key.
4. **Publication.** Publish `FluorineOS-<version>-amd64.iso.sha256.sig` and the
   public key, plus the fingerprint in two places: the repository and the
   website. A signature published beside the file it signs is only as good as the
   channel that delivered both.
5. **Verification.** Extend `scripts/release-verify.sh` with a `--signature` and
   `--public-key` pair that runs the signature check before the digest checks,
   and prints which key verified.
6. **Rotation.** Document expiry and revocation before the first signed release,
   not after.

A transparency log (Sigstore/Rekor style) would answer "was this the build that
was published" better than a key, but it needs an identity provider and a
network dependency. That is a decision for the maintainer, not a default.

Until then, the honest statement is: releases are checksummed, and the checksum
is only as trustworthy as the page it came from.

## Limitations

- The verifier understands the `sha256sum` format and nothing else: no BSD
  `SHA256 (file) = digest` manifests, no base64 digests, no multi-algorithm
  manifests.
- It checks one image per run. A release with several architectures would need
  one invocation per architecture, which is the current shape of the project.
- It does not compare against a published, independently fetched digest; that
  requires the user to supply one, and the tool has no `--expect-digest` yet.
- Provenance is read, not authenticated. `build-info.txt` is a claim by whoever
  built the image.
- The verifier is not run automatically against published releases. It runs in
  the test suite against synthetic files, and it is available to a maintainer or
  user.
