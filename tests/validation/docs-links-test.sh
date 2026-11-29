#!/usr/bin/env bash
set -euo pipefail

# Documentation link checks.
#
# A moved file breaks every link that pointed at it, and a renamed heading
# breaks every anchor. Both are invisible until someone follows the reference
# while trying to recover a system. This suite resolves inline and reference-style
# links, plus heading anchors, inside the repository. External URLs are counted
# and not fetched: the check stays offline and deterministic.
#
# A scanner that crashes must fail the suite, never read as "nothing broken".
#
# Run: bash tests/validation/docs-links-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

if ! command -v python3 >/dev/null 2>&1; then
    printf 'SKIP  python3 is not installed; documentation links not checked\n'
    exit 0
fi

report=$(python3 - "${REPO}" <<'PY'
import os
import re
import sys

repo = sys.argv[1]
files = [os.path.join(repo, "README.md"), os.path.join(repo, "TEST_PLAN.md"),
         os.path.join(repo, "tests", "README.md")]
docs = os.path.join(repo, "docs")
if os.path.isdir(docs):
    files += sorted(
        os.path.join(docs, name) for name in os.listdir(docs) if name.endswith(".md")
    )

inline = re.compile(r'(?<!!)\[[^\]]*\]\(([^)\s]+?)(?:\s+"[^"]*")?\)')
definition = re.compile(r"^\[([^\]]+)\]:\s*(\S+)")
reference = re.compile(r"\[[^\]]*\]\[([^\]]+)\]")
fence = re.compile(r"^\s*(```|~~~)")


def headings(path):
    """Return the GitHub-style anchors a file defines."""
    if path in _anchors:
        return _anchors[path]

    seen = {}
    result = set()
    inside = False
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            if fence.match(line):
                inside = not inside
                continue
            if inside:
                continue
            match = re.match(r"^(#{1,6})\s+(.*)$", line)
            if not match:
                continue
            # GitHub replaces each whitespace character with one hyphen and does
            # not collapse runs, so "SUPER + C" becomes "super--c". Collapsing
            # here would accept anchors GitHub cannot resolve.
            text = re.sub(r"[^\w\s-]", "", match.group(2).strip().lower())
            text = re.sub(r"\s", "-", text)
            count = seen.get(text, 0)
            seen[text] = count + 1
            result.add(text if not count else f"{text}-{count}")

    _anchors[path] = result
    return result


_anchors = {}
missing = []
internal = 0
external = 0

for path in files:
    if not os.path.isfile(path):
        missing.append(f"{os.path.basename(path)}: the file itself is missing")
        continue

    with open(path, encoding="utf-8") as handle:
        lines = handle.readlines()

    definitions = {}
    inside = False
    for line in lines:
        if fence.match(line):
            inside = not inside
            continue
        if inside:
            continue
        match = definition.match(line.strip())
        if match:
            definitions[match.group(1).lower()] = match.group(2)

    targets = []
    inside = False
    for line in lines:
        if fence.match(line):
            inside = not inside
            continue
        if inside:
            continue
        targets.extend(inline.findall(line))
        for name in reference.findall(line):
            target = definitions.get(name.lower())
            if target:
                targets.append(target)

    for target in targets:
        if target.startswith(("http://", "https://", "mailto:")):
            external += 1
            continue

        if target.startswith("#"):
            anchor = target[1:]
            if anchor and anchor not in headings(path):
                missing.append(f"{os.path.relpath(path, repo)}: {target}")
            internal += 1
            continue

        internal += 1
        where, _, anchor = target.partition("#")
        resolved = os.path.normpath(os.path.join(os.path.dirname(path), where or "."))

        if not os.path.exists(resolved):
            missing.append(f"{os.path.relpath(path, repo)} -> {target}")
            continue

        if anchor and resolved.endswith(".md") and os.path.isfile(resolved):
            if anchor not in headings(resolved):
                missing.append(f"{os.path.relpath(path, repo)} -> {target}")

print(f"internal:{internal}")
print(f"external:{external}")
for item in missing:
    print(f"missing:{item}")
PY
)

if ! printf '%s\n' "${report}" | grep -q '^internal:'; then
    printf 'FAIL  the documentation link scanner did not run\n'
    printf '\nSummary: 0 passed, 1 failed\n'
    exit 1
fi

internal=$(printf '%s\n' "${report}" | sed -n 's/^internal://p')
external=$(printf '%s\n' "${report}" | sed -n 's/^external://p')
broken=$(printf '%s\n' "${report}" | sed -n 's/^missing://p')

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

if [ -z "${broken}" ]; then
    ok "all ${internal:-0} internal documentation links resolve"
else
    while IFS= read -r entry; do
        bad "broken documentation link: ${entry}"
    done <<<"${broken}"
fi

printf 'INFO  %s external links were counted and not fetched (offline check)\n' "${external:-0}"

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
