#!/usr/bin/env python3
"""Compare every staged .deb payload with the source tree that produces it.

The image is assembled from `config/packages.chroot`, so those files are the
build's real input. A version-only comparison is not enough: three commits can
land in a package tree, the `debian/changelog` version can stay the same, and
the image silently ships the older code. That is exactly how v0.3.0 shipped
`fluorine-desktop` 0.17.0 while the tree carried 0.18.13.

This script expands each package's `debian/install` rules, hashes the result,
and compares it with the payload of the staged .deb in both directions:
missing files, extra files, and files whose bytes differ.

Run through tests/validation/staged-parity-test.sh.
"""

import glob
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

PACKAGES = [
    ("fluorine-desktop", "fluorine-desktop"),
    ("fluorine-artwork", "fluorine-artwork"),
    ("fluorine-keyring", "fluorine-keyring"),
]

SKIP_PREFIXES = ("usr/share/doc/", "DEBIAN/")

# debhelper installs these through dh_lintian rather than debian/install, so
# they are expected payload that the install rules cannot describe.
LINTIAN_DEST = "usr/share/lintian/overrides/"


def find_source(name):
    """Return the checkout of the companion repository, or None."""
    env = os.environ.get("FLUORINE_SOURCE_ROOT")
    # Order matters: a maintainer may keep several checkouts of the same
    # package, and comparing the staged .deb with an older one reports a false
    # pass. An explicit root wins, then the checkouts this workspace actually
    # edits, then the sibling layout CI uses.
    candidates = [
        os.path.join(REPO, ".audit", "repos", name),
        os.path.join(REPO, "..", name),
        os.path.join(REPO, "..", "..", "..", "fluorine-workspace", name),
    ]
    if env:
        candidates.insert(0, os.path.join(env, name))
    for candidate in candidates:
        if os.path.isdir(os.path.join(candidate, "debian")):
            return os.path.normpath(candidate)
    return None


def changelog_version(tree):
    path = os.path.join(tree, "debian", "changelog")
    with open(path, encoding="utf-8") as handle:
        first = handle.readline()
    if "(" not in first or ")" not in first:
        raise SystemExit("cannot parse version from %s" % path)
    return first.split("(", 1)[1].split(")", 1)[0]


def expected_payload(tree):
    """Expand debian/install rules into (expected, generated) state.

    `expected` maps a destination path to its source file. `generated` holds
    install inputs the source tree does not carry because a build step produces
    them (the artwork package renders wallpapers into wallpapers/out). A
    literal rule with no match is recorded as generated rather than failed; a
    glob rule with no match is still an error, because that is how a typo looks.
    """
    expected = {}
    generated = []
    install = os.path.join(tree, "debian", "install")
    if not os.path.exists(install):
        return expected, generated
    overrides = glob.glob(os.path.join(tree, "debian", "*.lintian-overrides"))
    for override in overrides:
        package = os.path.basename(override)[: -len(".lintian-overrides")]
        expected[LINTIAN_DEST + package] = override

    with open(install, encoding="utf-8") as handle:
        for line in handle:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            fields = line.split()
            if len(fields) < 2:
                raise SystemExit("cannot parse install rule: %s" % line)
            dest = fields[-1]
            if not dest.endswith("/"):
                raise SystemExit("install rule does not name a directory: %s" % line)
            for pattern in fields[:-1]:
                matches = glob.glob(os.path.join(tree, pattern))
                if not matches:
                    if glob.has_magic(pattern):
                        raise SystemExit("install rule matches nothing: %s" % pattern)
                    generated.append(dest + os.path.basename(pattern))
                    continue
                for match in matches:
                    if os.path.isdir(match):
                        for root, _, files in os.walk(match):
                            for filename in sorted(files):
                                source = os.path.join(root, filename)
                                rel = os.path.relpath(source, match)
                                expected[dest + os.path.basename(match) + "/" + rel] = source
                    else:
                        expected[dest + os.path.basename(match)] = match
    return expected, generated


def digest(path):
    hasher = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(65536), b""):
            hasher.update(block)
    return hasher.hexdigest()


def deb_payload(deb, workdir):
    subprocess.run(["dpkg-deb", "-R", deb, workdir], check=True)
    payload = {}
    for root, _, files in os.walk(workdir):
        for filename in files:
            full = os.path.join(root, filename)
            rel = os.path.relpath(full, workdir).replace(os.sep, "/")
            if rel.startswith(SKIP_PREFIXES):
                continue
            payload[rel] = digest(full)
    return payload


def staged_debs():
    directory = os.path.join(REPO, "config", "packages.chroot")
    return sorted(glob.glob(os.path.join(directory, "*.deb")))


def deb_field(deb, field):
    return subprocess.run(
        ["dpkg-deb", "-f", deb, field],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()


def main():
    passed = 0
    failed = 0
    tmp = tempfile.mkdtemp(prefix="flr-staged-parity.")
    try:
        seen = set()
        for deb in staged_debs():
            package = deb_field(deb, "Package")
            seen.add(package)
            if package not in dict(PACKAGES):
                print("FAIL  %s: no source tree is mapped to this staged package" % package)
                failed += 1
                continue
            source = find_source(package)
            if source is None:
                print("SKIP  %s: source checkout not available" % package)
                continue

            version = deb_field(deb, "Version")
            source_version = changelog_version(source)
            if version != source_version:
                print(
                    "FAIL  %s: staged %s but debian/changelog in %s is %s"
                    % (package, version, source, source_version)
                )
                failed += 1

            workdir = os.path.join(tmp, package)
            os.makedirs(workdir, exist_ok=True)
            payload = deb_payload(deb, workdir)
            wanted, generated = expected_payload(source)
            if generated:
                print(
                    "note  %s: %d install input(s) come from a package build step, not the tree"
                    % (package, len(generated))
                )
                for rel in generated:
                    payload.pop(rel, None)

            problems = []
            for rel in sorted(set(wanted) | set(payload)):
                if rel not in payload:
                    problems.append("missing from the staged package: %s" % rel)
                elif rel not in wanted:
                    problems.append("not produced by the source tree: %s" % rel)
                elif digest(wanted[rel]) != payload[rel]:
                    problems.append("different bytes: %s" % rel)

            if problems:
                failed += 1
                print(
                    "FAIL  %s %s: %d file(s) do not match %s"
                    % (package, version, len(problems), source)
                )
                for problem in problems[:12]:
                    print("      %s" % problem)
                if len(problems) > 12:
                    print("      ... and %d more" % (len(problems) - 12))
            else:
                passed += 1
                print("PASS  %s %s matches %s" % (package, version, os.path.basename(source)))

        for package, _ in PACKAGES:
            if package not in seen and find_source(package) is not None:
                print("FAIL  %s: source tree present but no staged package" % package)
                failed += 1
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print("\n%d passed, %d failed" % (passed, failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
