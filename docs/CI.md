# Continuous integration

Two workflows live in `.github/workflows/`. One validates the tree on every
change; the other builds an image when a release is requested. Neither is
clever, and that is deliberate: this is a small distribution whose failure modes
are configuration mistakes, not scale.

## `validation.yml`

| | |
| --- | --- |
| Triggers | `pull_request`, `push` to `main`, weekly schedule, `workflow_dispatch` |
| Runner | `ubuntu-24.04` |
| Permissions | `contents: read` |
| Timeout | 15 minutes |
| Secrets | none |

It shallow-clones the five public companion repositories (`fluorine-desktop`,
`fluorine-artwork`, `fluorine-keyring`, `apt-repo`, and `fluorine-website`) into
the sibling layout the suites expect, installs the validators including GnuPG,
and runs `bash tests/run-all.sh`. A failed clone fails the job: cross-repository
version, package, signature, and installation checks must not silently skip.
The weekly run catches companion-repository changes that do not trigger this
repository's push workflow.

Per-suite logs are uploaded as an artifact when the run fails. The job is safe
to re-run, and it holds no credential that a pull request could reach: a fork's
code only ever runs with `contents: read` and no secrets.

## `build-iso.yml`

| | |
| --- | --- |
| Triggers | push of a `v*` tag, `workflow_dispatch` with an optional version |
| Runner | `ubuntu-latest`, `debian:trixie` container, privileged |
| Permissions | `contents: write` |
| Timeout | 150 minutes |
| Secrets | the workflow's own `GITHUB_TOKEN`, used to attach release assets |

It resolves the version from the tag or the input, checks the host with
`scripts/build-preflight.sh`, records provenance with `scripts/build-info.sh`,
builds the ISO, normalises the filename, writes and verifies the checksum, then
runs two boot gates against the finished image: UEFI firmware handoff and a
headless live boot. A third check compares the component versions inside the
image with the staged packages it was built from
(`scripts/validation/staged-packages.sh` feeding
`scripts/validation/inspect-artifact.sh --expected-packages`), so a build that
reuses an older staged package fails instead of shipping a desktop the tree no
longer matches. The provenance file is attached beside the ISO.
`docs/BUILD.md` describes the build itself, and `docs/RELEASE_ARTIFACTS.md`
describes how a download is verified against its sidecar. A workflow
dispatch uploads the ISO as a workflow artifact; a tag push publishes it as a
GitHub release.

`contents: write` is the minimum that allows attaching assets to a release. The
workflow does not push commits, change settings, or touch any other repository.
Building is privileged because `live-build` needs it; that is why this workflow
never runs on a pull request.

Every `uses:` entry in both workflows is pinned to a full commit SHA, with the
major version in a trailing comment. A moved tag cannot change the code that
runs with the workflow token, and updating an action is an explicit commit.
Tool installation inside the jobs is not version-pinned, because an image built
against current trixie is the point; `scripts/build-info.sh` records the
versions that actually ran. `docs/DEPENDENCIES.md` lists the pinned actions and
both decisions. `.github/dependabot.yml` proposes a weekly SHA update for the
actions; it never changes the container tag.

## The release gate

A release is the version number agreeing with itself everywhere before a tag
exists:

1. `VERSION` is the single source of truth.
2. `bash tests/validation/release-consistency-test.sh` compares it with the
   installer branding, the `/etc/issue` banner, the newest tag, and the README
   download table. Internal contradictions fail; public drift warns.
3. `bash tests/validation/cross-repository-test.sh` checks staged packages and
   signed APT metadata against the latest package sources, and checks website
   release/version/install instructions.
4. `bash tests/run-all.sh` passes; warnings about a staged `.deb` behind its
   source must be resolved by rebuilding the package rather than ignored.
5. Tag `vVERSION`. The tag push is what publishes: from that moment the image
   and its checksum are attached to a public release.

Steps 1 to 3 are readable and repeatable. Step 4 is a human decision, and the
repository's rules require asking for it explicitly.

## Working with a red run

Read the suite output, not the annotation: every failure line names the file and
what to change. Then run the same suite locally:

```bash
bash tests/run-all.sh --verbose              # everything
bash tests/validation/build-config-test.sh   # one suite
bash tests/validation/cross-repository-test.sh # release boundary
```

`WARN` lines do not fail a run. They exist for states that are normal during
work but wrong at release time, such as a staged `.deb` behind its source or a
README still advertising the previous release. Do not silence them; resolve them
or explain them in the pull request.

## Branch protection

The intended protection on `main` is: require a pull request, require the
`Static validation` check, and disallow force pushes. None of that is enforced
by anything in this repository, and CI cannot verify it; it is a repository
setting. The checking names a reviewer should require are the job names above.

## What CI does not prove

The workflows never boot a desktop, install the system, or touch hardware. A
green run means the tree is internally consistent and its configuration parses:
it is necessary before an image is built, and it is not evidence that a machine
works. That evidence comes from `TEST_PLAN.md`, executed against a built image,
with results recorded by `scripts/validation/record-result.sh`.
