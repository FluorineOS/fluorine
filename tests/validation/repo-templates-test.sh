#!/usr/bin/env bash
set -euo pipefail

# Repository contribution files.
#
# Checks the files GitHub reads: issue templates, their config, the pull request
# template, and the security policy. A template with broken front matter is
# silently ignored by GitHub, which is the failure this suite exists to catch.
#
# Run: bash tests/validation/repo-templates-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

python3 - "${REPO}" <<'PY'
import re
import sys
from pathlib import Path

import yaml

repo = Path(sys.argv[1])
templates = repo / ".github" / "ISSUE_TEMPLATE"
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


EXPECTED = {
    "bug_report.md",
    "installation-problem.md",
    "hardware-compatibility.md",
    "feature-request.md",
    "documentation-correction.md",
}
ALLOWED_LABELS = {
    "bug",
    "documentation",
    "enhancement",
    "question",
    "duplicate",
    "invalid",
    "wontfix",
    "help wanted",
    "accessibility",
    "good first issue",
}

finding = templates / "config.yml"
if finding.is_file():
    try:
        with finding.open(encoding="utf-8") as handle:
            config = yaml.safe_load(handle)
    except yaml.YAMLError as error:
        bad(f"the issue template config does not parse: {error}")
        config = {}
    if config is None:
        config = {}
    if isinstance(config, dict):
        ok("the issue template config parses")
    else:
        bad("the issue template config is not a mapping")

    links = config.get("contact_links") or []
    broken = [
        str(link.get("url", ""))
        for link in links
        if not str(link.get("url", "")).startswith(
            "https://github.com/FluorineOS/fluorine"
        )
    ]
    if not broken:
        ok("every contact link points at this repository")
    else:
        bad(f"contact links outside the repository: {', '.join(broken)}")

    unnamed = [link for link in links if not link.get("name") or not link.get("about")]
    if not unnamed:
        ok("every contact link has a name and a description")
    else:
        bad("a contact link is missing its name or description")
else:
    bad("the issue template config is missing")

found = sorted(path.name for path in templates.glob("*.md"))
missing = sorted(EXPECTED - set(found))
extra = sorted(set(found) - EXPECTED)
if not missing and not extra:
    ok(f"the five expected templates are present and nothing else")
else:
    if missing:
        bad(f"missing issue templates: {', '.join(missing)}")
    if extra:
        bad(f"unexpected template files: {', '.join(extra)}")

names = {}
internal_terms = re.compile(r"SOURCE_OF_TRUTH|AGENTS\.md|opencode", re.IGNORECASE)

for path in sorted(templates.glob("*.md")):
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        bad(f"{path.name} has no front matter")
        continue

    try:
        _, front, body = text.split("---\n", 2)
        meta = yaml.safe_load(front)
    except (ValueError, yaml.YAMLError) as error:
        bad(f"{path.name} front matter does not parse: {error}")
        continue

    if not isinstance(meta, dict):
        bad(f"{path.name} front matter is not a mapping")
        continue

    required = {"name", "about", "title", "labels", "assignees"}
    absent = sorted(required - set(meta))
    if absent:
        bad(f"{path.name} front matter is missing: {', '.join(absent)}")
        continue

    labels = meta.get("labels")
    if isinstance(labels, str):
        labels = [labels]
    if not isinstance(labels, list) or not labels:
        bad(f"{path.name} declares no label")
    else:
        unknown = [label for label in labels if str(label) not in ALLOWED_LABELS]
        if unknown:
            bad(f"{path.name} uses labels that do not exist: {', '.join(map(str, unknown))}")
        else:
            ok(f"{path.name} front matter parses with existing labels")

    name = str(meta.get("name", "")).strip()
    if name in names:
        bad(f"two templates share the name: {name}")
    else:
        names[name] = path.name

    if not body.strip():
        bad(f"{path.name} has an empty body")
    else:
        ok(f"{path.name} has guidance in its body")

    if internal_terms.search(text):
        bad(f"{path.name} references an internal-only file")

template_text = "\n".join(
    path.read_text(encoding="utf-8") for path in sorted(templates.glob("*"))
)
if not internal_terms.search(template_text):
    ok("no template references an internal-only file")

pr = repo / ".github" / "PULL_REQUEST_TEMPLATE.md"
if pr.is_file():
    text = pr.read_text(encoding="utf-8")
    sections = [
        "## Summary",
        "## Motivation",
        "## Changes",
        "## Affected components",
        "## Validation",
        "## Potential regressions",
        "## Documentation updates",
    ]
    absent = [section for section in sections if section not in text]
    if absent:
        bad(f"the pull request template is missing: {', '.join(absent)}")
    else:
        ok("the pull request template has every required section")

    if internal_terms.search(text):
        bad("the pull request template references an internal-only file")
    else:
        ok("the pull request template is free of internal-only references")
else:
    bad("the pull request template is missing")

policy = repo / "SECURITY.md"
if policy.is_file():
    text = policy.read_text(encoding="utf-8")
    if "Report a vulnerability" in text and "Do not open a public issue" in text:
        ok("the security policy routes reports to private advisories")
    else:
        bad("the security policy does not describe a private reporting route")

    if re.search(r"[\w.+-]+@[\w-]+\.[\w.]+", text):
        bad("the security policy contains an email address")
    else:
        ok("the security policy does not invent a contact address")

    if "docs/KNOWN_ISSUES.md" in text:
        ok("the security policy says which behaviour is not a vulnerability")
    else:
        bad("the security policy does not exclude documented design limits")
else:
    bad("the security policy is missing")

for path in [*templates.glob("*"), pr, policy]:
    if not path.is_file():
        continue
    raw = path.read_bytes()
    try:
        raw.decode("ascii")
    except UnicodeDecodeError:
        bad(f"{path.name} contains non-ASCII bytes")

readme = repo / "README.md"
if readme.is_file() and "actions/workflows/validation.yml" in readme.read_text(encoding="utf-8"):
    ok("the README links to the validation workflow")
else:
    bad("the README does not link to CI status")

guide = repo / "docs" / "CONTRIBUTING.md"
if guide.is_file():
    text = guide.read_text(encoding="utf-8")
    for phrase in ("Development setup", "Pull request expectations", "Repository settings"):
        if phrase not in text:
            bad(f"the contributor guide lacks a '{phrase}' section")
            break
    else:
        ok("the contributor guide covers setup, pull requests, and repository settings")
else:
    bad("the contributor guide is missing")

print(f"\nSummary: {passed} passed, {failed} failed")
sys.exit(0 if failed == 0 else 1)
PY
