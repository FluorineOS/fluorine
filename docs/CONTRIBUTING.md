# Contributing

FluorineOS is a small distribution with a deliberately narrow surface. A change
is judged by whether it keeps the shipped configuration and its documentation
consistent, not by how much it adds.

## Before you change anything

- Read [Known issues](KNOWN_ISSUES.md) and [Installer contracts](INSTALLER.md).
  Several behaviours that look like bugs are documented decisions, and several
  decisions are documented because changing them breaks boot.
- Build or install nothing as part of a documentation or test change. An ISO
  build, an installation, a VM boot, or a release publication is a separate
  action that the maintainer authorises.

## Repository map

The project is split across repositories. A change belongs to the repository
that owns the file, and a change that needs two repositories is two changes.

| Repository | Owns |
| --- | --- |
| `FluorineOS/fluorine` | live-build tree, hooks, package lists, Calamares configuration, tests, documentation, workflows |
| `FluorineOS/fluorine-desktop` | Hyprland Lua, Waybar, terminal, launcher, `flr-*` tools, `/etc/skel` configuration |
| `FluorineOS/fluorine-artwork` | wallpapers, Plymouth, fonts, GTK/Qt themes, Calamares branding |
| `FluorineOS/fluorine-keyring` | archive keyring and APT source definition |
| `FluorineOS/apt-repo` | signed package archive and its Pages site |
| `FluorineOS/fluorine-website` | website and documentation portal |

The image installs the three staged packages from `config/packages.chroot/`, not
from the archive. A desktop fix that is committed but not rebuilt, republished,
and restaged is absent from the next image; `docs/MAINTENANCE.md` describes that
release step.

## Development setup

Editing and testing need nothing beyond a Linux host with `bash`, `git`,
`shellcheck`, `python3` with `PyYAML`, and `jq`. Optional: `luac` for the
Hyprland Lua, `dpkg-dev` for package builds, and the live-build toolchain for an
image; `docs/BUILD.md` lists the full set.

```sh
git clone https://github.com/FluorineOS/fluorine.git
cd fluorine
bash tests/run-all.sh
```

A single suite runs on its own, which is faster while iterating:

```sh
bash tests/validation/build-config-test.sh
```

The ISO build is not part of this loop. `auto/config` and `auto/build` need root,
a native Linux filesystem (not a Windows mount), and about 8 GiB of free space;
run `scripts/build-preflight.sh` first and read `docs/BUILD.md`.

## Pull request expectations

- One change per pull request. A documentation fix and a package change are two
  pull requests.
- Fill in the template. The validation section is the part a reviewer reads
  first: command, result, and anything that could not be run.
- Keep the diff reviewable. A refactor and a behaviour change in one commit are
  hard to review separately, and the second one hides the first.
- Link the issue it closes, if one exists. A change that contradicts a documented
  decision in `docs/KNOWN_ISSUES.md` needs the argument in the description.
- Do not include build output, an ISO, a staged `.deb` that is not the point of
  the change, or a log file.

## Repository settings

These live in the GitHub interface, not in a file, so they are recorded here:

| Setting | Value |
| --- | --- |
| Description | Main repository: live-build ISO tree, system configuration, and official releases |
| Topics | `debian`, `hyprland`, `iso`, `linux`, `wayland`, `fluorineos` |
| Labels | The nine GitHub defaults (`bug`, `documentation`, `enhancement`, `question`, `duplicate`, `invalid`, `wontfix`, `help wanted`, `good first issue`) plus `accessibility`. Issue templates use only these |
| Milestones | None. A release is a tag and a GitHub release, not a milestone |
| Discussions | Disabled. Issues are the single channel; a question that turns into a bug stays in one place |
| CI | `validation.yml` runs on every pull request and push to `main`; `build-iso.yml` runs on a tag or a manual dispatch. The README links to the validation workflow |
| Private vulnerability reporting | Off in this repository at the time of writing. When it is on, the Security tab offers a private report form, which `SECURITY.md` names as the intended channel. While it is off, that page directs a reporter to open an issue with no vulnerability detail and wait for a private channel |

Adding a label is a decision, not a reflex: a label that no template, filter, or
search uses is noise.

## Code standards

| Area | Requirement |
| --- | --- |
| Shell | `#!/usr/bin/env bash`, `set -euo pipefail`, quoted expansions, no `ls` parsing |
| Shell lint | `shellcheck -x` reports zero warnings (0.10.0 in this tree) |
| Hooks | `config/hooks/normal/<NNNN>-<name>.hook.chroot`, numeric ordering prefix (the shipped hooks use `0100` to `0400`), lowercase kebab-case, idempotent, non-interactive |
| Lua | Hyprland configuration is native Lua using `hl.config`, `hl.bind`, `hl.dsp.*`; parse it with `luac -p` |
| Text | ASCII only. No emoji, no decorative Unicode, no typographic dashes |
| Line endings | LF everywhere; `.gitattributes` enforces it |

Hook and script skeletons, including the required comment block, are in
`docs/BUILD.md` and the existing hooks under `config/hooks/normal/`.

## Tests

Run the whole suite before sending a change:

```sh
bash tests/run-all.sh
```

Each suite is a standalone script that prints `PASS`, `FAIL`, `WARN`, or `SKIP`
lines and ends with a summary line. New static checks belong in
`tests/validation/<area>-test.sh`; `tests/run-all.sh` discovers them by name, so
no registration step exists. `tests/README.md` lists what each suite covers.

Assertions must fail on a real defect and pass on the shipped tree. A suite that
passes without reading the files it claims to check is worse than no suite.

Runtime checks live in `TEST_PLAN.md`. They are recorded as results, never
asserted as passed until they have been executed.

## Documentation

- Every document describes the current tree, with the file that implements the
  behaviour named where it matters.
- A claim that has not been executed is labelled as such. `docs/INDEX.md`
  defines the labels.
- New documents are added to `docs/INDEX.md` in the same change.
- Internal references, local paths, and local-only notes do not belong in a
  public document or a README.

## Commits

Use Conventional Commits with a required lowercase kebab-case scope:

```text
fix(hyprland): keep the lock screen armed after resume
docs(installer): state that LUKS2 is not offered
```

- Types: `feat`, `fix`, `chore`, `docs`, `refactor`, `build`, `ci`, `style`.
- The subject is imperative, lowercase, at most 72 characters, and has no
  trailing period.
- One change per commit. Do not mix a package bump with a documentation edit, and
  do not commit generated output, ISOs, or staged `.deb` files that are not part
  of the change.
- No emoji anywhere in a commit, tag, changelog, or release note.

## Changes that need review before merging

These affect bootability or a supported contract, and a review should say which
gate in `TEST_PLAN.md` covers the change:

- the Calamares module sequence, `partition.conf`, `fstab.conf`, or the
  initramfs steps;
- the backports pin, archive definitions, or package lists;
- anything that changes Secure Boot, encryption, or hibernation behaviour;
- the greetd command, the session wrapper, or `hyprland.lua`;
- release workflows and artifact naming.

## License

FluorineOS is released under the MIT License. A contribution is accepted under
the same terms; see `LICENSE`.

## Reporting a problem

Use the issue templates in `.github/ISSUE_TEMPLATE/`. A useful report contains
the redacted `flr-doctor --export` file, the commands that failed with their
output, and whether the system is the live medium or an installed system.
[Troubleshooting](TROUBLESHOOTING.md) describes what to collect.

Do not paste a full journal, a keyring dump, or anything containing a token or
passphrase.
