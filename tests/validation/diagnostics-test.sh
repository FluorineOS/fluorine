#!/usr/bin/env bash
set -euo pipefail

# Diagnostic safety.
#
# flr-doctor is the one program a user is told to run when something is broken,
# and its report is the one file a user is told to attach to a bug. It therefore
# has two contracts that are cheap to break and expensive to get wrong: it never
# changes the system, and its exported copy never carries an identity.
#
# This suite reads the source and the documentation. It does not run the doctor;
# the behavioural tests for redaction, export refusal, and failed-unit reporting
# live in the desktop repository's tests/run-tests.sh, which runs without root.
#
# Run: bash tests/validation/diagnostics-test.sh

REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
DOCTOR=""
for candidate in "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -f "${candidate}/bin/flr-doctor" ]; then
        DOCTOR="${candidate}/bin/flr-doctor"
        break
    fi
done

if [ -z "${DOCTOR}" ]; then
    printf 'SKIP  fluorine-desktop is not checked out beside this repository\n'
    exit 0
fi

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

# absent <extended regex> <description>
absent() {
    local hits
    hits="$(grep -nE "$1" "${DOCTOR}" 2>/dev/null || true)"
    if [ -z "${hits}" ]; then
        ok "$2"
    else
        bad "$2 (found: ${hits%%$'\n'*})"
    fi
}

# only <word> <required substring> <description>
# Every line mentioning the word must also contain the required substring, so a
# documented remediation string is allowed and an actual invocation is not.
only() {
    local lines offending
    lines="$(grep -nE "$1" "${DOCTOR}" 2>/dev/null || true)"
    if [ -z "${lines}" ]; then
        ok "$3"
        return
    fi
    offending="$(printf '%s\n' "${lines}" | grep -vF -- "$2" || true)"
    if [ -z "${offending}" ]; then
        ok "$3"
    else
        bad "$3 (found: ${offending%%$'\n'*})"
    fi
}

if head -1 "${DOCTOR}" | grep -q '^#!/usr/bin/env bash$'; then
    ok "flr-doctor uses the Bash shebang"
else
    bad "flr-doctor does not use #!/usr/bin/env bash"
fi

if grep -q '^set -euo pipefail$' "${DOCTOR}"; then
    ok "flr-doctor enables strict mode"
else
    bad "flr-doctor does not enable set -euo pipefail"
fi

absent 'systemctl[[:space:]]+(start|stop|restart|reload|try-restart|enable|disable|mask|unmask|set-default)' \
    "flr-doctor never asks systemd to change state"
absent 'apt(-get)?[[:space:]]+(install|remove|purge|dist-upgrade|upgrade|update)' \
    "flr-doctor never runs a package operation"
absent '\b(mkfs|dd|fdisk|sfdisk|parted|wipefs|cryptsetup)\b' \
    "flr-doctor touches no disk and no container"
absent '\b(chmod|chown|setfacl)\b' \
    "flr-doctor changes no permission and no ownership"
absent '\b(ip[[:space:]]+link[[:space:]]+set|nmcli[[:space:]]+device[[:space:]]+(up|down)|nmcli[[:space:]]+connection[[:space:]]+(up|down|modify))' \
    "flr-doctor changes no network setting"
absent '\bprintenv\b' \
    "flr-doctor dumps no environment"

# The doctor is allowed to create its export directory and to remove its own
# temporary file. Every other write would break the read-only contract.
only '\brm[[:space:]]' 'report_file' "flr-doctor removes only its own temporary file"
only '\bmkdir\b' 'export_dir' "flr-doctor creates only the export directory"
only '\bsudo\b' 'run: sudo dpkg --configure -a' "flr-doctor only mentions sudo inside a remediation message"

for marker in '<user>' '<host>' '<mac>' '<uuid>' '/home/<user>'; do
    if grep -qF -- "${marker}" "${DOCTOR}"; then
        ok "redaction defines ${marker}"
    else
        bad "redaction does not define ${marker}"
    fi
done

for flag in '\-\-export' '\-\-offline'; do
    if sed -n '/^usage()/,/^}/p' "${DOCTOR}" | grep -qE -- "${flag}"; then
        ok "usage documents ${flag//\\/}"
    else
        bad "usage does not document ${flag//\\/}"
    fi
done

if grep -q 'umask 077' "${DOCTOR}"; then
    ok "the exported copy is created under umask 077"
else
    bad "the exported copy is not created under a restrictive umask"
fi

if grep -q 'refusing to overwrite existing file' "${DOCTOR}"; then
    ok "an existing export is never overwritten"
else
    bad "an existing export is not protected"
fi

DOC="${REPO}/docs/TROUBLESHOOTING.md"
if [ ! -f "${DOC}" ]; then
    bad "docs/TROUBLESHOOTING.md is missing"
else
    ok "docs/TROUBLESHOOTING.md exists"

    for phrase in 'flr-doctor --offline --export' 'redacted' 'does not' 'refuses to overwrite'; do
        if grep -qF -- "${phrase}" "${DOC}"; then
            ok "troubleshooting documents: ${phrase}"
        else
            bad "troubleshooting does not document: ${phrase}"
        fi
    done

    if grep -qiE 'never upload|does not upload|nothing was uploaded' "${DOC}"; then
        ok "troubleshooting states that nothing is uploaded"
    else
        bad "troubleshooting does not state that nothing is uploaded"
    fi

    # Every flr-* command named in the document must be a real utility; advice
    # that names a command the image does not ship is worse than no advice.
    missing=""
    while IFS= read -r command_name; do
        if [ -x "$(dirname "${DOCTOR}")/${command_name}" ] ||
            [ -f "$(dirname "${DOCTOR}")/${command_name}" ]; then
            continue
        fi
        missing="${missing} ${command_name}"
    done < <(grep -oE 'flr-[a-z]+' "${DOC}" | sort -u || true)
    if [ -z "${missing}" ]; then
        ok "every flr-* command in the document is shipped"
    else
        bad "the document names commands that do not exist:${missing}"
    fi
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
