# Static validation

Everything under `tests/` is deterministic, unprivileged, and offline. It reads
the tree, the git index, and the package indexes that are already cached; it
never builds an ISO, boots a machine, installs a package, or touches a disk.

Runtime and installation testing is a different exercise and lives in
[`TEST_PLAN.md`](../TEST_PLAN.md): the suites here cannot prove that a machine
boots, that an install completes, or that a laptop's backlight responds.

## Running everything

```sh
bash tests/run-all.sh
```

The runner executes every suite under `tests/validation/` plus the desktop
package's unit tests when `../fluorine-desktop` is present, prints one verdict,
and writes a log per suite to `${TMPDIR:-/tmp}/fluorine-validation`.

- `bash tests/run-all.sh --verbose` streams each suite as it runs.
- `bash tests/run-all.sh --list` prints the suite paths without running them.
- Exit status is 0 only when every suite passed.

Most integration suites that use an optional companion checkout print `SKIP`
when it is absent. The cross-repository release suite is intentionally
fail-closed and requires `fluorine-desktop`, `fluorine-artwork`,
`fluorine-keyring`, `apt-repo`, and `fluorine-website` beside this checkout.
This prevents a missing repository from being mistaken for a passing freshness
or signature check.

The desktop integration suite accepts `FLUORINE_ARTWORK_REPO` when validating
against an artwork checkout outside the expected sibling paths; this is useful
when the local sibling checkout is behind the package source being validated.

## Suites

| Suite | Covers |
| --- | --- |
| `build-config-test.sh` | `VERSION` format, live-build flags, hook naming/strict mode/exec bits, destructive commands in hooks, package-name syntax, duplicates, architecture-critical packages, backports pin coverage, archive list pairs, staged `.deb` integrity, installer script paths, empty includes, installer module configs, branding directory, documentation set, CRLF endings |
| `config-syntax-test.sh` | `bash -n`, `shellcheck`, Lua parse, Waybar JSONC, CSS brace balance, Python compile, Calamares YAML, greetd TOML, systemd drop-in structure, desktop entry validation, console palette |
| `release-consistency-test.sh` | `VERSION` against the installer branding, the `/etc/issue` banner, tag naming and the newest tag, the README download table, and the release workflow's version resolution, checksum, and boot-chain claims |
| `dependencies-test.sh` | Dependency inventory: manifest counts, package-name syntax and duplicates, archive sources and key copies, staged package coverage, action pinning, documented residual risks |
| `shell-hygiene-test.sh` | A script must not redefine a function it sources from `scripts/lib`, and a sourced library must not execute on load |
| `repo-templates-test.sh` | Issue template front matter, template labels, the pull request template sections, the security policy, and CI visibility in the README |
| `release-verify-test.sh` | `scripts/release-verify.sh` against synthetic artifacts: valid, tampered, missing, malformed, duplicate, empty, unlisted, wrong-version, provenance, generation, and usage cases |
| `cross-repository-test.sh` | Current package source, staged `.deb`, and signed APT version/digest/dependency agreement; website release checksum, historical package versions, and installation sequence |
| `diagnostics-test.sh` | `flr-doctor` read-only contract (no service, package, disk, permission, or network mutation), redaction markers, export safety, and `docs/TROUBLESHOOTING.md` accuracy |
| `test-matrix-test.sh` | `docs/QA_MATRIX.md` against `TEST_PLAN.md`: same test IDs, permitted status and severity values, gate references that exist |
| `docs-links-test.sh` | relative links and heading anchors across `README.md`, `TEST_PLAN.md`, `tests/README.md` and `docs/`; external URLs counted, not fetched |
| `cross-subsystem-test.sh` | seams between compositor, bar, idle, wallpaper, theme, installer, session, and live/installed branches |
| `integration-test.sh` | MIME defaults, desktop entry categories, handler packages, `docs/DESKTOP.md` consistency |
| `maintenance-test.sh` | update path, snapshot boundaries, automatic-upgrade absence, maintenance documentation |
| `security-test.sh` | firewall defaults, privilege surfaces, secret handling, hardening decisions |
| `performance-test.sh` | boot path, timers, CUPS activation, documented measurements |
| `hardware-test.sh` | firmware and driver package coverage, microcode, power management |
| `live-boot-config-test.sh` | Live boot matrix consistency: boot menu entries and default, live boot parameters, live package set, tty1 session chain, greetd skip, hardware and desktop manifests, scoped sudo rule, installer entry and cleanup, evidence collector safety, and the matrix's categories, columns, IDs, and severities |
| `phase2-test.sh`, `phase3-test.sh`, `phase4-test.sh` | launcher, manifest, disk-boundary, boot-gate, and installer configuration contracts |
| `fluorine-desktop/tests/run-tests.sh` | behavioural tests of the `flr-*` utilities against stub tools |

## Prerequisites

The cross-repository suite requires the public APT key and `gnupg`; the other
validators remain optional and produce `SKIP` when their individual tools are
missing rather than a false pass:

| Check | Debian package |
| --- | --- |
| `shellcheck` | `shellcheck` |
| `luac` | `lua5.4` |
| `desktop-file-validate` | `desktop-file-utils` |
| Calamares YAML | `python3-yaml` |
| `jq`, `dpkg-deb`, `python3` | `jq`, `dpkg`, `python3` |
| APT signature verification | `gnupg` |

## Adding a check

Add it to the suite whose subject it belongs to, in the existing style:

```sh
if <condition>; then
    ok "what the check proves"
else
    bad "what is wrong, naming the file and the correction"
fi
```

Every suite prints `Summary: N passed, M failed` as its last line; `run-all.sh`
parses that, so a new suite needs no registration. A failure message names the
subsystem and the file, and states what to change: the reader is usually looking
at a red CI run, not at this file.

Warnings use `WARN` and do not fail the suite. They exist for states that are
expected during normal work but are wrong at release time, such as a staged
`.deb` that lags its source.

## Tools

`tests/tools/gen-qa-matrix.py` derives `docs/QA_MATRIX.md` from `TEST_PLAN.md`.
Run it after editing the plan; `--check` exits non-zero when the committed matrix
is stale, and `test-matrix-test.sh` runs that check so the two cannot drift.

## CI

[`../docs/CI.md`](../docs/CI.md) documents both workflows, their permissions,
and the release gate. In short:
[`../.github/workflows/validation.yml`](../.github/workflows/validation.yml)
runs `tests/run-all.sh` on pull requests, on pushes to `main`, and on manual
dispatch. It clones the public companion repositories into the sibling layout
the suites expect, installs the validators listed above, and uploads the per-suite
logs when a run fails. A weekly run checks companion-repository changes that do
not trigger this repository's push workflow. It uses `contents: read` only and
references no secrets.
