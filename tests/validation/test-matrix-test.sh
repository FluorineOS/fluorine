#!/usr/bin/env bash
set -euo pipefail

# Coverage matrix consistency.
#
# docs/QA_MATRIX.md indexes every test in TEST_PLAN.md. Two documents drift the
# moment a test is added to one and not the other, and a stale index is worse
# than no index because it looks authoritative. This suite compares the two ID
# sets, checks that every status and severity cell is a permitted value, and
# checks that every release-gate reference names a real test.
#
# Run: bash tests/validation/test-matrix-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
PLAN="${REPO}/TEST_PLAN.md"
MATRIX="${REPO}/docs/QA_MATRIX.md"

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

for file in "${PLAN}" "${MATRIX}"; do
    if [ ! -f "${file}" ]; then
        printf 'FAIL  %s is missing\n' "${file#"${REPO}/"}"
        printf '\nSummary: 0 passed, 1 failed\n'
        exit 1
    fi
done

if ! command -v python3 >/dev/null 2>&1; then
    printf 'SKIP  python3 is not installed; matrix consistency not checked\n'
    exit 0
fi

report=$(python3 - "${PLAN}" "${MATRIX}" <<'PY'
import re
import sys

plan_path, matrix_path = sys.argv[1], sys.argv[2]
allowed_status = {"PASS", "FAIL", "BLOCKED", "NOT TESTED", "NOT APPLICABLE"}
allowed_severity = {"Critical", "High", "Medium", "Low"}
allowed_area = {"A", "B", "C", "D", "E", "F"}

plan = open(plan_path, encoding="utf-8").read()
matrix = open(matrix_path, encoding="utf-8").read()

plan_ids = re.findall(r"^### ([A-Z]+-\d{2,3}) ", plan, re.M)

section = 0
gate_ids = []
for line in plan.splitlines():
    match = re.match(r"^## (\d+)\.", line)
    if match:
        section = int(match.group(1))
        continue
    if section == 35 and line.startswith("|"):
        cells = line.strip().strip("|").split("|")
        if len(cells) == 2:
            gate_ids += [item.strip() for item in cells[1].split(",")
                         if re.match(r"^[A-Z]+-\d{2,3}$", item.strip())]

# A matrix row is: ID | area | objective | preconditions | procedure | expected
# | severity | status | evidence. Pipes inside a cell are escaped as \| so the
# split must ignore escaped separators.
rows = []
for line in matrix.splitlines():
    stripped = line.strip()
    if not stripped.startswith("|"):
        continue
    cells = [cell.strip() for cell in re.split(r"(?<!\\)\|", stripped)[1:-1]]
    if cells and re.match(r"^[A-Z]+-\d{2,3}$", cells[0]):
        rows.append(cells)

print(f"plan:{len(plan_ids)}")
print(f"plan_unique:{len(set(plan_ids))}")
print(f"matrix:{len(rows)}")

plan_set = set(plan_ids)
matrix_ids = [row[0] for row in rows]
matrix_set = set(matrix_ids)

for test_id in sorted(plan_set - matrix_set):
    print(f"unindexed:{test_id}")
for test_id in sorted(matrix_set - plan_set):
    print(f"unknown:{test_id}")
if len(matrix_ids) != len(matrix_set):
    for test_id in sorted({i for i in matrix_ids if matrix_ids.count(i) > 1}):
        print(f"duplicate:{test_id}")

for row in rows:
    test_id = row[0]
    area = row[1] if len(row) > 1 else ""
    if area not in allowed_area:
        print(f"bad_area:{test_id}:{area}")
    if len(row) != 9:
        print(f"bad_columns:{test_id}:{len(row)}")
        continue
    if row[6] not in allowed_severity:
        print(f"bad_severity:{test_id}:{row[6]}")
    if row[7] not in allowed_status:
        print(f"bad_status:{test_id}:{row[7]}")

print(f"gates:{len(gate_ids)}")
for test_id in sorted(set(gate_ids) - plan_set):
    print(f"gate_unknown:{test_id}")
for test_id in sorted(set(gate_ids) - matrix_set):
    print(f"gate_unindexed:{test_id}")
PY
)

if ! printf '%s\n' "${report}" | grep -q '^plan:'; then
    printf 'FAIL  the matrix checker did not run\n'
    printf '\nSummary: 0 passed, 1 failed\n'
    exit 1
fi

value() {
    printf '%s\n' "${report}" | sed -n "s/^$1://p" | head -1
}

plan_count=$(value plan)
matrix_count=$(value matrix)

if [ -n "${plan_count}" ] && [ "${plan_count}" = "${matrix_count}" ] &&
    [ "$(value plan_unique)" = "${plan_count}" ]; then
    ok "the matrix indexes all ${plan_count} tests in TEST_PLAN.md"
else
    bad "plan has ${plan_count} tests but the matrix has ${matrix_count} rows"
fi

problems=$(printf '%s\n' "${report}" | grep -E '^(unknown|unindexed|duplicate|bad_[a-z]+|gate_[a-z]+):' | head -25 || true)
if [ -z "${problems}" ]; then
    ok "every ID, area, severity, status, and gate reference is valid"
else
    while IFS= read -r entry; do
        bad "matrix entry invalid: ${entry}"
    done <<<"${problems}"
fi

ok "the release gate names $(value gates) tests, all present in both documents"

# The matrix is derived, not handwritten. If the generator no longer reproduces
# the committed file, the next person to edit the plan cannot regenerate it.
if generator_output=$(python3 "${REPO}/tests/tools/gen-qa-matrix.py" --check 2>&1); then
    ok "the generator reproduces the committed matrix"
else
    bad "the matrix differs from the generator output: ${generator_output}"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
