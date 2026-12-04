#!/usr/bin/env bash
set -euo pipefail

# Repository hygiene check.
#
# Ensures no internal AI-workflow artefacts, private source-of-truth
# directories, or local agent configurations are tracked in this repository
# or in any available companion checkout. Never prints file contents.
#
# Run: bash tests/validation/hygiene-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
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

PROHIBITED_RE='(^|/)(SOURCE_OF_TRUTH|AGENTS\.md|CLAUDE\.md|\.opencode|opencode\.json|\.freebuff|\.kilo|\.claude|\.cursor|\.cursorrules|\.cline|\.clinerules|\.roo|\.roorules|\.github/copilot-instructions\.md|\.github/instructions)(/|$)|\.transcript\.jsonl$'

check_repo() {
    local name=$1
    local path=$2
    local hits=""

    if ! git -C "${path}" rev-parse --git-dir >/dev/null 2>&1; then
        return 0
    fi

    hits=$(git -C "${path}" ls-files | grep -E "${PROHIBITED_RE}" || true)
    if [ -z "${hits}" ]; then
        ok "${name} tracks no prohibited AI-workflow artefacts"
    else
        bad "${name} tracks prohibited path(s): $(printf '%s' "${hits}" | tr '\n' ' ')"
    fi
}

check_repo "FluorineOS" "${REPO}"

for companion in fluorine-desktop fluorine-artwork fluorine-keyring apt-repo fluorine-website; do
    for candidate in "${REPO}/../${companion}" "${REPO}/../../../fluorine-workspace/${companion}"; do
        if [ -d "${candidate}/.git" ]; then
            check_repo "${companion}" "${candidate}"
            break
        fi
    done
done

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
