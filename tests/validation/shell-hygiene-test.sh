#!/usr/bin/env bash
set -euo pipefail

# Shell hygiene.
#
# A script that sources a helper library and then defines a function with the
# same name replaces the shared implementation without any error. That is how
# qemu-boot-gate.sh shadowed qemu-common.sh's flr_die: every reader saw one
# definition and bash used the other. This suite makes the situation visible.
#
# Run: bash tests/validation/shell-hygiene-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

python3 - "${REPO}" <<'PY'
import re
import sys
from pathlib import Path

repo = Path(sys.argv[1])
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


FUNCTION = re.compile(r"^\s*([a-zA-Z_][a-zA-Z0-9_]*)\(\)\s*\{", re.M)
SOURCE = re.compile(r'^\s*(?:source|\.)\s+"?([^"\s]+)"?', re.M)

scripts = sorted(
    [p for p in (repo / "scripts").rglob("*.sh") if p.is_file()]
    + [p for p in (repo / "auto").glob("*") if p.is_file()]
)

checked = 0
for script in scripts:
    text = script.read_text(encoding="utf-8", errors="replace")
    own = set(FUNCTION.findall(text))

    for raw in SOURCE.findall(text):
        # The scripts build source paths from SCRIPT_DIR, so expand the two
        # variables the tree uses before deciding a path is dynamic.
        raw = raw.replace("${SCRIPT_DIR}", str(script.parent))
        raw = raw.replace("${REPO_ROOT}", str(script.parent.parent))
        if "${" in raw:
            continue
        target = (script.parent / raw).resolve()
        if not target.is_file():
            bad(f"{script.relative_to(repo)} sources a missing file: {raw}")
            continue

        shared = set(FUNCTION.findall(target.read_text(encoding="utf-8", errors="replace")))
        shadowed = sorted(own & shared)
        if shadowed:
            bad(
                f"{script.relative_to(repo)} redefines {', '.join(shadowed)} "
                f"from {target.relative_to(repo)}"
            )
        else:
            checked += 1

if failed == 0:
    ok(f"no script shadows a function from the {checked} library it sources")

# A library is sourced, never executed: it must not carry a main call.
for library in sorted((repo / "scripts" / "lib").glob("*.sh")):
    text = library.read_text(encoding="utf-8")
    if re.search(r"^\s*main\b", text, re.M) and "main() {" not in text:
        bad(f"{library.name} calls main but defines none")
    if re.search(r"^main\(\)\s*\{", text, re.M) and re.search(r"^main\s", text, re.M):
        bad(f"{library.name} defines and calls main; a sourced library must not execute")
    else:
        ok(f"{library.name} does not execute on load")

print(f"\nSummary: {passed} passed, {failed} failed")
sys.exit(0 if failed == 0 else 1)
PY
