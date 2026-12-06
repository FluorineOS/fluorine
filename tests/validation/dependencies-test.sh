#!/usr/bin/env bash
set -euo pipefail

# Dependency and supply-chain inventory.
#
# docs/DEPENDENCIES.md is only useful if it matches the tree. This suite keeps the
# inventory honest: manifest counts, package-name syntax, archive sources and keys,
# staged packages, action pinning, and the sources the document claims exist.
# Everything here is offline; no package is fetched and no build runs.
#
# Run: bash tests/validation/dependencies-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

python3 - "${REPO}" <<'PY'
import hashlib
import re
import sys
from pathlib import Path

repo = Path(sys.argv[1])
docs = repo / "docs" / "DEPENDENCIES.md"
archives = repo / "config" / "archives"
lists = repo / "config" / "package-lists"
staged = repo / "config" / "packages.chroot"
workflows = repo / ".github" / "workflows"

passed = 0
failed = 0


def ok(message):
    global passed
    passed += 1
    print(f"PASS  {message}")


def bad(message):
    global failed
    failed += 1
    print(f"FAIL  {message}")


if not docs.is_file():
    bad("docs/DEPENDENCIES.md is missing")
    print(f"\nSummary: {passed} passed, {failed} failed")
    sys.exit(1)

text = docs.read_text(encoding="utf-8")

# --- Manifest inventory ---------------------------------------------------

manifests = sorted(lists.glob("*.list.chroot*"))
if not manifests:
    bad("no package manifests found")
else:
    ok(f"found {len(manifests)} package manifests")

packages = {}
for manifest in manifests:
    names = [
        line.strip()
        for line in manifest.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    ]
    packages[manifest.name] = names

    invalid = [
        name
        for name in names
        if not re.fullmatch(r"[a-z0-9][a-z0-9+.-]+", name)
    ]
    if invalid:
        bad(f"{manifest.name} has invalid package names: {', '.join(invalid)}")
    else:
        ok(f"{manifest.name} names are valid Debian package names")

# The document states the count per manifest; a drift means the inventory lies.
# A list can carry a pass suffix (`_install`, `_live`), so the row name allows one.
documented = dict(
    re.findall(r"^\| `([a-z-]+\.list\.chroot(?:_[a-z]+)?)` \| (\d+) \|", text, re.M)
)
for name, names in sorted(packages.items()):
    count = documented.get(name)
    if count is None:
        bad(f"docs/DEPENDENCIES.md does not list {name}")
    elif int(count) != len(names):
        bad(f"docs/DEPENDENCIES.md says {name} has {count} packages, the file has {len(names)}")
    else:
        ok(f"docs/DEPENDENCIES.md and {name} agree on {count} packages")

seen = {}
duplicates = []
for name, names in packages.items():
    for package in names:
        if package in seen:
            duplicates.append(f"{package} ({seen[package]}, {name})")
        else:
            seen[package] = name
if duplicates:
    bad(f"packages declared in more than one manifest: {', '.join(duplicates)}")
else:
    ok(f"no package is declared twice across manifests ({len(seen)} total)")

# --- APT sources ----------------------------------------------------------

for suffix in ("list.chroot", "list.binary"):
    for path in sorted(archives.glob(f"*.{suffix}")):
        problems = []
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line.startswith("deb "):
                continue
            # `deb [arch=amd64] URL suite component`; drop the option group
            # before reading the URL.
            tokens = [token for token in line.split() if not token.startswith("[")]
            url = tokens[1] if len(tokens) > 1 else ""
            if url.startswith("http://"):
                if "deb.debian.org" not in url:
                    problems.append(f"{url} is fetched over plain HTTP")
            elif not url.startswith("https://"):
                problems.append(f"unsupported transport: {url}")
        if problems:
            bad(f"{path.name}: {'; '.join(problems)}")
        else:
            ok(f"{path.name} uses HTTPS for every non-Debian source")

# The project archive must be scoped to amd64 and must not inherit a suite wide open.
fluorine_lists = [archives / "fluorine.list.chroot", archives / "fluorine.list.binary"]
if all(p.is_file() for p in fluorine_lists):
    contents = {p: p.read_text(encoding="utf-8") for p in fluorine_lists}
    if len(set(contents.values())) != 1:
        bad("fluorine.list.chroot and fluorine.list.binary disagree")
    else:
        ok("the project archive source is identical in both stages")
    for path, body in contents.items():
        if "arch=amd64" not in body:
            bad(f"{path.name} does not restrict the project archive to amd64")
    if "https://fluorineos.github.io/apt-repo" not in next(iter(contents.values())):
        bad("the project archive URL changed without updating this inventory")
    else:
        ok("the project archive URL is the documented GitHub Pages source")
else:
    bad("the project archive has no source list")

for corpus in (archives / "backports.pref.chroot", archives / "backports.pref.binary"):
    if not corpus.is_file():
        bad(f"{corpus.name} is missing")
if archives.joinpath("backports.pref.chroot").is_file() and archives.joinpath(
    "backports.pref.binary"
).is_file():
    if (
        archives.joinpath("backports.pref.chroot").read_bytes()
        == archives.joinpath("backports.pref.binary").read_bytes()
    ):
        ok("the backports pin is identical in both stages")
    else:
        bad("the backports pin differs between chroot and binary stages")

# --- Key material ---------------------------------------------------------

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


key_chroot = archives / "fluorine.key.chroot"
key_binary = archives / "fluorine.key.binary"
if not key_chroot.is_file() or not key_binary.is_file():
    bad("a project archive key is missing from config/archives")
else:
    if digest(key_chroot) == digest(key_binary):
        ok("the project archive key is identical in both stages")
    else:
        bad("fluorine.key.chroot and fluorine.key.binary have diverged")

    # The published keyring is the same material; when the sibling checkout is
    # absent the check cannot run, which is not a failure.
    published = (
        repo.parent / "fluorine-workspace" / "apt-repo" / "fluorineos-archive-keyring.asc"
    )
    if not published.is_file():
        published = repo.parent.parent.parent / "fluorine-workspace" / "apt-repo" / "fluorineos-archive-keyring.asc"
    if published.is_file():
        if digest(published) == digest(key_chroot):
            ok("the build-tree key matches the published archive keyring")
        else:
            bad("the build-tree key differs from the published archive keyring")
    else:
        print("SKIP  the published archive keyring is not available in this checkout")

fingerprint = "DCF8 D117 1411 43E6 5F93"
if fingerprint in text:
    ok("docs/DEPENDENCIES.md records the archive key fingerprint")
else:
    bad("docs/DEPENDENCIES.md does not record the archive key fingerprint")

# --- Staged packages ------------------------------------------------------

staged_names = []
for deb in sorted(staged.glob("*.deb")):
    match = re.match(r"([a-z0-9][a-z0-9+.-]+)_", deb.name)
    if match:
        staged_names.append(match.group(1))

if not staged_names:
    bad("no staged packages found in config/packages.chroot")
else:
    missing = [name for name in staged_names if name not in seen]
    if missing:
        bad(f"staged packages are not in any manifest: {', '.join(missing)}")
    else:
        ok(f"all {len(staged_names)} staged packages are declared in a manifest")
    undocumented = [name for name in staged_names if f"`{name}`" not in text]
    if undocumented:
        bad(f"staged packages missing from the inventory: {', '.join(undocumented)}")
    else:
        ok("docs/DEPENDENCIES.md lists every staged package")

# --- GitHub Actions -------------------------------------------------------

# Dependabot rewrites the SHA and bumps the comment to v4.3.1, so accept a
# full semantic version as well as a bare major.
PINNED = re.compile(
    r"^\s*uses:\s+([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)@([0-9a-f]{40})\s*(?:#\s*(v\d+(?:\.\d+){0,2}))?$"
)
uses = []
for workflow in sorted(workflows.glob("*.yml")):
    for number, line in enumerate(workflow.read_text(encoding="utf-8").splitlines(), 1):
        if "uses:" not in line:
            continue
        match = PINNED.match(line)
        if not match:
            bad(f"{workflow.name}:{number} uses an action that is not pinned to a commit SHA: {line.strip()}")
            continue
        action, sha, version = match.groups()
        if not version:
            bad(f"{workflow.name}:{number} pins {action} without a version comment")
            continue
        uses.append((action, sha))

if uses:
    ok(f"all {len(uses)} action references are pinned to commit SHAs")

for action, sha in sorted(set(uses)):
    if action not in text or sha not in text:
        bad(f"docs/DEPENDENCIES.md does not record {action} at {sha}")
if uses and all(action in text and sha in text for action, sha in set(uses)):
    ok("docs/DEPENDENCIES.md records every pinned action and SHA")

# --- Documented sources and risks ----------------------------------------

for source in (
    "https://fluorineos.github.io/apt-repo",
    "https://deb.debian.org/debian",
    "debian:trixie",
    "ubuntu-24.04",
):
    if source in text:
        ok(f"docs/DEPENDENCIES.md names the source {source}")
    else:
        bad(f"docs/DEPENDENCIES.md does not name the source {source}")

if re.search(r"^## Residual risks", text, re.M):
    ok("docs/DEPENDENCIES.md records residual supply-chain risks")
else:
    bad("docs/DEPENDENCIES.md has no residual risks section")

# --- Unsafe download patterns --------------------------------------------

unsafe = []
for base in (repo / "scripts", repo / "config" / "hooks", repo / "auto"):
    for path in base.rglob("*"):
        if not path.is_file() or path.suffix not in {".sh", ""}:
            continue
        try:
            body = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        if re.search(r"\b(curl|wget)\b[^\n|]*\|\s*(ba)?sh\b", body):
            unsafe.append(str(path.relative_to(repo)))

if unsafe:
    bad(f"scripts pipe a download into a shell: {', '.join(unsafe)}")
else:
    ok("no script pipes a remote download into a shell")

print(f"\nSummary: {passed} passed, {failed} failed")
sys.exit(0 if failed == 0 else 1)
PY
