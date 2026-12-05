#!/usr/bin/env bash
set -euo pipefail

# Run every static validation suite and summarise the result.
#
# This is the single entry point for local runs and for CI. Each suite is a
# standalone script that prints PASS/FAIL lines and a summary, so one can always
# be run on its own while iterating; this runner adds the aggregate verdict and
# keeps every suite's output in a log directory for the failure report.
#
# Nothing here needs root, a network connection, a compositor, or an installed
# image. The cross-repository suite requires all public companion checkouts;
# other integration suites skip when their optional checkout is absent.
#
# Usage:
#   bash tests/run-all.sh            run every suite
#   bash tests/run-all.sh --verbose  stream each suite's output as it runs
#   bash tests/run-all.sh --list     list the suites without running them
#
# Environment:
#   FLUORINEOS_VALIDATION_LOG_DIR  where per-suite logs are written
#                                  (default: ${TMPDIR:-/tmp}/fluorine-validation)

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VALIDATION="${REPO}/tests/validation"
LOG_DIR="${FLUORINEOS_VALIDATION_LOG_DIR:-${TMPDIR:-/tmp}/fluorine-validation}"

usage() {
    cat <<'EOF'
Usage: bash tests/run-all.sh [--verbose] [--list]

Runs every static validation suite under tests/validation plus the desktop
package unit tests when the companion checkout is present, and prints one
verdict. Exit status is 0 only when every suite passed.

Options:
  --verbose   stream suite output instead of only writing it to a log
  --list      print the suite paths and exit
EOF
}

verbose=0
while [ "$#" -gt 0 ]; do
    case "$1" in
        --verbose | -v)
            verbose=1
            ;;
        --list)
            find "${VALIDATION}" -maxdepth 1 -name '*-test.sh' -type f |
                LC_ALL=C sort
            exit 0
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            usage >&2
            exit 2
            ;;
    esac
    shift
done

mkdir -p "${LOG_DIR}"

printf 'FluorineOS static validation\n'
printf 'repository: %s\n' "${REPO}"
printf 'platform:   %s %s\n' "$(uname -s)" "$(uname -m)"
printf 'bash:       %s\n' "${BASH_VERSION}"

for tool in shellcheck jq luac desktop-file-validate python3 dpkg-deb; do
    if command -v "${tool}" >/dev/null 2>&1; then
        printf '%-24s %s\n' "${tool}:" "$(command -v "${tool}")"
    else
        printf '%-24s %s\n' "${tool}:" "not installed"
    fi
done

case "$(cd "${REPO}" && git rev-parse --short HEAD 2>/dev/null)" in
    "") printf 'commit:     (not a git checkout)\n' ;;
    *) printf 'commit:     %s\n' "$(cd "${REPO}" && git rev-parse --short HEAD)" ;;
esac

printf '\n'

suites_total=0
suites_passed=0
suites_failed=0
suites_skipped=0
checks_passed=0
checks_failed=0
failed_names=""

run_suite() {
    local script=$1
    local label=$2
    # The label can carry a path separator (a companion checkout), which is not
    # a directory inside the log folder.
    local log_name=${label//\//-}
    local log="${LOG_DIR}/${log_name}.log"
    local rc counts passed failed

    suites_total=$((suites_total + 1))
    printf '== %s\n' "${label}"

    if [ "${verbose}" -eq 1 ]; then
        bash "${script}" 2>&1 | tee "${log}"
        rc=${PIPESTATUS[0]}
    else
        # Capture the status instead of letting errexit end the run: a failing
        # suite must be recorded, and the remaining suites must still execute.
        rc=0
        bash "${script}" >"${log}" 2>&1 || rc=$?
    fi

    counts=$(sed -n 's/.*Summary: \([0-9]\{1,\}\) passed, \([0-9]\{1,\}\) failed.*/\1 \2/p' "${log}" | tail -n 1)
    if [ -z "${counts}" ]; then
        counts=$(sed -n 's/^\([0-9]\{1,\}\) passed, \([0-9]\{1,\}\) failed$/\1 \2/p' "${log}" | tail -n 1)
    fi

    if [ -n "${counts}" ]; then
        passed=${counts%% *}
        failed=${counts##* }
    else
        passed=0
        failed=0
    fi

    checks_passed=$((checks_passed + passed))
    checks_failed=$((checks_failed + failed))

    if [ -z "${counts}" ] && [ "${rc}" -eq 0 ]; then
        suites_skipped=$((suites_skipped + 1))
        printf '   %s\n' "skipped (companion checkout absent)"
        return 0
    fi

    if [ "${rc}" -eq 0 ] && [ "${failed}" -eq 0 ]; then
        suites_passed=$((suites_passed + 1))
        printf '   %s checks, all passed\n' "${passed}"
        return 0
    fi

    suites_failed=$((suites_failed + 1))
    failed_names="${failed_names} ${label}"
    printf '   %s checks, %s failed\n' "${passed}" "${failed}"

    if [ "${verbose}" -eq 0 ]; then
        grep -E '^(FAIL|WARN|SKIP)' "${log}" 2>/dev/null | sed 's/^/   /' | head -n 12 || true
        printf '   full log: %s\n' "${log}"
    fi
}

while IFS= read -r suite; do
    label=$(basename -- "${suite}" .sh)
    run_suite "${suite}" "${label}"
done < <(find "${VALIDATION}" -maxdepth 1 -name '*-test.sh' -type f | LC_ALL=C sort)

desktop=""
# The workspace's own checkouts come first: a maintainer may also keep an
# older clone in the sibling or workspace layout, and running that one reports
# a pass for code that is not in the tree under review.
for candidate in "${REPO}/.audit/repos/fluorine-desktop" \
    "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -x "${candidate}/tests/run-tests.sh" ] || [ -r "${candidate}/tests/run-tests.sh" ]; then
        desktop="${candidate}"
        break
    fi
done

if [ -n "${desktop}" ]; then
    printf 'desktop suite: %s\n\n' "${desktop}"
    run_suite "${desktop}/tests/run-tests.sh" "fluorine-desktop/tests"
fi

printf '\nSummary: %d suites, %d passed, %d failed, %d skipped\n' \
    "${suites_total}" "${suites_passed}" "${suites_failed}" "${suites_skipped}"
printf 'Checks:  %d passed, %d failed\n' "${checks_passed}" "${checks_failed}"

if [ "${suites_failed}" -ne 0 ]; then
    printf 'Failing suites:%s\n' "${failed_names}"
    exit 1
fi

if [ "${suites_skipped}" -ne 0 ]; then
    printf 'Skipped suites need the companion repositories next to this checkout.\n'
fi

exit 0
