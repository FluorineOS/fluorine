#!/usr/bin/env bash
set -euo pipefail

# Configuration syntax checks.
#
# Every file that a component parses at runtime is parsed here with the same
# kind of parser: Lua for the compositor, JSON for the bar, YAML for Calamares,
# TOML for greetd, an INI reader for systemd drop-ins, and the desktop entry
# validator for launchers. A file that does not parse is a boot failure, and a
# syntax error is the cheapest defect to catch.
#
# Validators that are not installed produce SKIP lines instead of passing
# silently. The suite never installs anything.
#
# Run: bash tests/validation/config-syntax-test.sh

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

skip() {
    printf 'SKIP  %s\n' "$1"
}

DESKTOP=""
for candidate in "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -d "${candidate}/skel" ]; then
        DESKTOP="${candidate}"
        break
    fi
done

MODULES="${REPO}/config/includes.chroot/etc/calamares/modules"
SETTINGS="${REPO}/config/includes.chroot/etc/calamares/settings.conf"

# --- Shell ----------------------------------------------------------------

# An array, because a path may contain a space and shellcheck receives the
# whole list in one invocation.
shell_files=()
while IFS= read -r file; do
    shell_files+=("${file}")
done < <(find "${REPO}/tests" "${REPO}/scripts" "${REPO}/config/hooks" \
    -type f \( -name '*.sh' -o -name '*.hook.chroot' \) | LC_ALL=C sort)

if [ -n "${DESKTOP}" ]; then
    for file in "${DESKTOP}"/bin/flr-*; do
        [ -f "${file}" ] || continue
        if head -n 1 "${file}" | grep -qE '^#!/usr/bin/env (bash|sh)$'; then
            shell_files+=("${file}")
        fi
    done
fi

broken=""
for file in "${shell_files[@]}"; do
    if ! bash -n "${file}" 2>/dev/null; then
        broken="${broken} ${file#"${REPO}"/}"
    fi
done

if [ -z "${broken}" ]; then
    ok "every shell script parses with bash -n"
else
    bad "shell scripts with syntax errors:${broken}"
fi

if command -v shellcheck >/dev/null 2>&1; then
    shellcheck_output=$(shellcheck -x -S warning "${shell_files[@]}" 2>&1)
    if [ -z "${shellcheck_output}" ]; then
        ok "shellcheck reports no warnings across the shell scripts"
    else
        bad "shellcheck: $(printf '%s' "${shellcheck_output}" | grep -E '^In |\^-- ' | head -n 4 | tr '\n' ' ')"
    fi
else
    skip "shellcheck is not installed"
fi

# --- Lua ------------------------------------------------------------------

# Debian ships the compiler as luac5.4 and only some systems link a bare luac,
# so the check resolves whichever name exists.
lua_compiler=""
for candidate in luac luac5.4 luac5.3; do
    if command -v "${candidate}" >/dev/null 2>&1; then
        lua_compiler=${candidate}
        break
    fi
done

if [ -n "${DESKTOP}" ]; then
    if [ -n "${lua_compiler}" ]; then
        lua_broken=""
        for file in "${DESKTOP}"/skel/.config/hypr/hyprland.lua \
            "${DESKTOP}"/skel/.config/hypr/local.lua \
            "${DESKTOP}"/skel/.config/fluorine/config.lua; do
            [ -f "${file}" ] || continue
            if ! "${lua_compiler}" -p "${file}" 2>/dev/null; then
                lua_broken="${lua_broken} ${file#"${DESKTOP}"/}"
            fi
        done

        if [ -z "${lua_broken}" ]; then
            ok "the Hyprland and desktop Lua configurations parse"
        else
            bad "Lua syntax errors in:${lua_broken}"
        fi
    else
        skip "no Lua compiler (luac, luac5.4) is installed; Lua configurations not parsed"
    fi

    if command -v python3 >/dev/null 2>&1; then
        if python3 - "${DESKTOP}/skel/.config/waybar/config.jsonc" <<'PY'
import json
import re
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    source = handle.read()

stripped = []
index = 0
in_string = False
while index < len(source):
    char = source[index]
    if in_string:
        stripped.append(char)
        if char == "\\":
            stripped.append(source[index + 1])
            index += 2
            continue
        if char == '"':
            in_string = False
        index += 1
        continue
    if char == '"':
        in_string = True
        stripped.append(char)
        index += 1
        continue
    if source[index:index + 2] == "//":
        while index < len(source) and source[index] != "\n":
            index += 1
        continue
    stripped.append(char)
    index += 1

json.loads(re.sub(r",(\s*[}\]])", r"\1", "".join(stripped)))
PY
        then
            ok "the Waybar configuration parses as JSONC"
        else
            bad "the Waybar configuration does not parse"
        fi

        css_broken=""
        for file in "${DESKTOP}"/skel/.config/waybar/style.css \
            "${DESKTOP}"/skel/.config/swaync/style.css; do
            [ -f "${file}" ] || continue
            if ! python3 - "${file}" <<'PY'
import sys

text = open(sys.argv[1], encoding="utf-8").read()
depth = 0
for char in text:
    if char == "{":
        depth += 1
    elif char == "}":
        depth -= 1
        if depth < 0:
            raise SystemExit(1)
raise SystemExit(0 if depth == 0 else 1)
PY
            then
                css_broken="${css_broken} ${file#"${DESKTOP}"/}"
            fi
        done

        if [ -z "${css_broken}" ]; then
            ok "the bar and notification stylesheets have balanced braces"
        else
            bad "unbalanced CSS braces in:${css_broken}"
        fi
    fi
else
    skip "desktop checkout not present; Lua, Waybar, and CSS not parsed"
fi

# --- Python ---------------------------------------------------------------

if [ -n "${DESKTOP}" ] && command -v python3 >/dev/null 2>&1; then
    py_broken=""
    for file in "${DESKTOP}"/bin/flr-*; do
        [ -f "${file}" ] || continue
        head -n 1 "${file}" | grep -q '^#!/usr/bin/env python3$' || continue
        if ! python3 -c 'import py_compile, sys; py_compile.compile(sys.argv[1], doraise=True)' "${file}" 2>/dev/null; then
            py_broken="${py_broken} ${file#"${DESKTOP}"/}"
        fi
    done

    if [ -z "${py_broken}" ]; then
        ok "every Python utility compiles"
    else
        bad "Python utilities that do not compile:${py_broken}"
    fi
fi

# --- Calamares YAML -------------------------------------------------------

if command -v python3 >/dev/null 2>&1; then
    if python3 - "${MODULES}" "${SETTINGS}" <<'PY'
import glob
import os
import sys

try:
    import yaml
except ImportError:
    raise SystemExit(2)

files = sorted(glob.glob(os.path.join(sys.argv[1], "*.conf"))) + [sys.argv[2]]
broken = []
for path in files:
    try:
        with open(path, encoding="utf-8") as handle:
            yaml.safe_load(handle)
    except Exception as error:  # noqa: BLE001 - the message is the output
        broken.append(f"{os.path.basename(path)}: {error}".split("\n")[0])

if broken:
    print("; ".join(broken[:3]))
    raise SystemExit(1)
PY
    then
        ok "every Calamares module and settings file parses as YAML"
    else
        status=$?
        if [ "${status}" -eq 2 ]; then
            skip "PyYAML is not installed; Calamares files not parsed"
        else
            bad "Calamares YAML does not parse"
        fi
    fi
else
    skip "python3 is not installed; Calamares files not parsed"
fi

# --- greetd TOML ----------------------------------------------------------

if python3 - "${REPO}/config/includes.chroot/etc/greetd/config.toml" <<'PY'
import sys

try:
    import tomllib
except ImportError:
    raise SystemExit(2)

with open(sys.argv[1], "rb") as handle:
    data = tomllib.load(handle)

if not data.get("default_session", {}).get("command"):
    raise SystemExit(1)
PY
then
    ok "the greetd configuration parses and names a session command"
else
    status=$?
    if [ "${status}" -eq 2 ]; then
        skip "tomllib is unavailable; greetd configuration not parsed"
    else
        bad "the greetd configuration does not parse or has no session command"
    fi
fi

# --- systemd drop-ins -----------------------------------------------------

dropin_broken=""
while IFS= read -r unit; do
    [ -r "${unit}" ] || continue
    if ! python3 - "${unit}" <<'PY'
import configparser
import sys

parser = configparser.ConfigParser(strict=False)
parser.optionxform = str
with open(sys.argv[1], encoding="utf-8") as handle:
    parser.read_file(handle)

if "journald.conf.d" in sys.argv[1].replace("\\", "/").split("/"):
    if "Journal" not in parser or not parser["Journal"]:
        raise SystemExit(1)
else:
    if "Unit" not in parser:
        raise SystemExit(1)
    if not any(key.startswith(("Condition", "Wants", "Requires", "After")) for key in parser["Unit"]):
        raise SystemExit(1)
PY
    then
        dropin_broken="${dropin_broken} ${unit#"${REPO}"/}"
    fi
done < <(find "${REPO}/config/includes.chroot/etc/systemd" -type f 2>/dev/null | LC_ALL=C sort)

if [ -z "${dropin_broken}" ]; then
    ok "every systemd drop-in has a parsable [Unit] section"
else
    bad "systemd drop-ins without a valid [Unit] section:${dropin_broken}"
fi

# --- Desktop entries ------------------------------------------------------

if [ -n "${DESKTOP}" ]; then
    if command -v desktop-file-validate >/dev/null 2>&1; then
        entry_broken=""
        for entry in "${DESKTOP}"/applications/*.desktop; do
            [ -f "${entry}" ] || continue
            if ! desktop-file-validate "${entry}" 2>/dev/null; then
                entry_broken="${entry_broken} $(basename -- "${entry}")"
            fi
        done

        if [ -z "${entry_broken}" ]; then
            ok "every shipped desktop entry passes desktop-file-validate"
        else
            bad "invalid desktop entries:${entry_broken}"
        fi
    else
        skip "desktop-file-validate is not installed"
    fi
else
    skip "desktop checkout not present; desktop entries not validated"
fi

# --- Terminal palette -----------------------------------------------------

vtrgb="${REPO}/config/includes.chroot/etc/vtrgb"
if [ -r "${vtrgb}" ]; then
    if awk -F, '
        NF != 3 { bad = 1 }
        { for (i = 1; i <= 3; i++) if ($i !~ /^[0-9]+$/ || $i > 255) bad = 1 }
        END { exit (NR == 16 && !bad) ? 0 : 1 }
    ' "${vtrgb}"; then
        ok "the console palette is 16 well-formed RGB triples"
    else
        bad "the console palette is not 16 valid RGB triples"
    fi
else
    bad "etc/vtrgb is missing, so the greeter falls back to default colours"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
