#!/usr/bin/env python3
"""Generate docs/QA_MATRIX.md from TEST_PLAN.md.

The matrix is a derived document: every test heading in the plan becomes one
row, and the status column stays NOT TESTED until a result is recorded with
scripts/validation/record-result.sh. Editing the matrix by hand makes it drift
from the plan, which is what tests/validation/test-matrix-test.sh catches.

Usage:
    python3 tests/tools/gen-qa-matrix.py           rewrite the matrix
    python3 tests/tools/gen-qa-matrix.py --check   exit 1 if it is out of date
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
PLAN_DEFAULT = REPO / "TEST_PLAN.md"
MATRIX_DEFAULT = REPO / "docs" / "QA_MATRIX.md"

AREAS = [
    ("ISO", "A"), ("GRUB", "A"), ("LIVE", "A"),
    ("CAL", "B"), ("PART", "B"), ("BTRFS", "B"), ("LUKS", "B"), ("BOOT", "B"),
    ("DM", "C"), ("HYPR", "C"), ("WB", "C"), ("LAUNCH", "C"), ("TERM", "C"),
    ("NOTIF", "C"), ("AUD", "C"), ("NET", "C"), ("BT", "C"), ("BRT", "C"),
    ("MON", "C"), ("SHOT", "C"), ("CLIP", "C"), ("IDLE", "C"), ("UTIL", "C"),
    ("APT", "C"), ("UPG", "C"), ("FIRST", "C"), ("SNAP", "C"), ("REC", "C"),
    ("SVC", "C"), ("APP", "C"),
    ("GRAPH", "D"), ("INPUT", "D"), ("BAT", "D"),
    ("SEC", "E"),
    ("REG", "F"), ("VER", "F"),
]
area_of = dict(AREAS)


def slug(text: str) -> str:
    text = text.strip().lower()
    text = re.sub(r"[^\w\s-]", "", text)
    return text.replace(" ", "-")


def sentence(text: str, limit: int = 200) -> str:
    text = " ".join(text.split()).replace("|", "\\|")
    text = text[0].upper() + text[1:] if text else text
    match = re.search(r"(?<=[.;])\s", text)
    if match and match.start() < limit:
        return text[: match.start()].rstrip(".;") + "."
    if len(text) <= limit:
        return text.rstrip(".;") + "."
    cut = text.rfind(" ", 0, limit)
    return text[:cut] + " ..."


def parse_plan(lines: list[str]) -> list[dict[str, str]]:
    tests: list[dict[str, str]] = []
    section = 0
    current: dict[str, str] | None = None
    in_gate = False

    for line in lines:
        section_match = re.match(r"^## (\d+)\.", line)
        if section_match:
            section = int(section_match.group(1))
            if current:
                tests.append(current)
                current = None
            in_gate = section == 35
            continue
        if in_gate:
            continue
        if section > 34:
            if current:
                tests.append(current)
                current = None
            break
        head = re.match(r"^### ([A-Z]+-\d{2,3}) (.+)$", line)
        if head:
            if current:
                tests.append(current)
            current = {
                "id": head.group(1),
                "title": head.group(2).strip(),
                "heading": head.group(1) + " " + head.group(2).strip(),
                "severity": "",
                "pre": "",
                "proc": "",
                "expected": "",
                "evidence": "",
            }
            continue
        if current is None:
            continue
        header = re.match(
            r"^Subsystem: (.+?) \| Failure severity: (.+?) \| Test environment: (.+?) \|",
            line,
        )
        if header:
            current["severity"] = header.group(2)
            continue
        bullet = re.match(
            r"^- (Preconditions|Test procedure|Automated procedure|Expected result|Gate evidence): (.*)$",
            line,
        )
        if bullet:
            key, text = bullet.group(1), bullet.group(2)
            target = {
                "Preconditions": "pre",
                "Test procedure": "proc",
                "Automated procedure": "proc",
                "Expected result": "expected",
                "Gate evidence": "evidence",
            }[key]
            if not current[target]:
                current[target] = ("Automated: " if key == "Automated procedure" else "") + text
            continue
        if current and line.startswith("  ") and line.strip():
            for key in ("evidence", "expected", "proc", "pre"):
                if current[key]:
                    current[key] += " " + line.strip()
                    break

    if current:
        tests.append(current)
    return tests


def build_table(tests: list[dict[str, str]]) -> str:
    rows = []
    for test in tests:
        area = area_of.get(test["id"].split("-")[0], "?")
        link = "[Plan detail](../TEST_PLAN.md#" + slug(test["heading"]) + ")"
        proc = (sentence(test["proc"]) + " " + link) if test["proc"] else link
        expected = sentence(test["expected"]) if test["expected"] else "See the plan section."
        evidence = (
            "gate.txt, serial.log, and the QEMU log for that run"
            if "gate" in test["evidence"].lower()
            else "Command output, journal excerpt, or screenshot in a dated evidence directory"
        )
        rows.append(
            "| {id} | {area} | {obj} | {pre} | {proc} | {exp} | {sev} | NOT TESTED | {ev} |".format(
                id=test["id"],
                area=area,
                obj=test["title"],
                pre=sentence(test["pre"]) if test["pre"] else "As stated in the plan.",
                proc=proc,
                exp=expected,
                sev=test["severity"] or "Unspecified",
                ev=evidence,
            )
        )

    return "\n".join(
        [
            "### Full matrix",
            "",
            "Area letters: **A** boot and live environment, **B** installer and storage, "
            "**C** installed system and session, **D** hardware, **E** security, "
            "**F** regression and release identity.",
            "",
            "| Test ID | Area | Test objective | Preconditions | Procedure | Expected result | Severity if failed | Status | Evidence |",
            "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
        ]
        + rows
    ) + "\n\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plan", type=Path, default=PLAN_DEFAULT)
    parser.add_argument("--matrix", type=Path, default=MATRIX_DEFAULT)
    parser.add_argument(
        "--check",
        action="store_true",
        help="compare instead of writing; exit 1 when the matrix is stale",
    )
    args = parser.parse_args()

    lines = args.plan.read_text(encoding="utf-8").splitlines(keepends=True)
    tests = parse_plan(lines)

    document = args.matrix.read_text(encoding="utf-8")
    start = document.index("### Full matrix")
    end = document.index("## Evidence recording guidelines")
    generated = document[:start] + build_table(tests) + document[end:]

    if args.check:
        if generated != document:
            print("docs/QA_MATRIX.md is out of date; run tests/tools/gen-qa-matrix.py", file=sys.stderr)
            return 1
        print(f"docs/QA_MATRIX.md matches TEST_PLAN.md ({len(tests)} tests)")
        return 0

    args.matrix.write_text(generated, encoding="utf-8")
    by_area = {
        letter: sum(1 for t in tests if area_of.get(t["id"].split("-")[0]) == letter)
        for letter in "ABCDEF"
    }
    severities: dict[str, int] = {}
    for test in tests:
        key = test["severity"] or "Unspecified"
        severities[key] = severities.get(key, 0) + 1
    print("tests:", len(tests))
    print("by area:", by_area)
    print("by severity:", severities)
    return 0


if __name__ == "__main__":
    sys.exit(main())
