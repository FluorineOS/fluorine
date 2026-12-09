#!/usr/bin/env bash
set -euo pipefail

# Static cross-subsystem checks.
#
# Each component can be individually correct while the seams between them are
# wrong: a bar module that calls a command the image does not ship, two files
# that disagree about a timeout, an installer choice the session never reads, a
# second daemon fighting for the same device. This suite reads the shipped
# configuration and the package metadata and asserts the contracts that join
# them.
#
# Nothing here needs a session, a compositor, root, or the installed packages.
# The command itself is the evidence; the comment above each check says which
# seam it holds together.
#
# Run: bash tests/validation/cross-subsystem-test.sh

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

DESKTOP=""
ARTWORK=""
for candidate in "${REPO}/../fluorine-desktop" \
    "${REPO}/../../../fluorine-workspace/fluorine-desktop"; do
    if [ -r "${candidate}/debian/control" ]; then
        DESKTOP="${candidate}"
        break
    fi
done
for candidate in "${REPO}/../fluorine-artwork" \
    "${REPO}/../../../fluorine-workspace/fluorine-artwork"; do
    if [ -r "${candidate}/debian/control" ]; then
        ARTWORK="${candidate}"
        break
    fi
done

if [ -z "${DESKTOP}" ] || [ -z "${ARTWORK}" ]; then
    printf 'SKIP  desktop or artwork checkout not present\n'
    exit 0
fi

HYPR="${DESKTOP}/skel/.config/hypr/hyprland.lua"
HYPRIDLE="${DESKTOP}/skel/.config/hypr/hypridle.conf"
HYPRLOCK="${DESKTOP}/skel/.config/hypr/hyprlock.conf"
WAYBAR="${DESKTOP}/skel/.config/waybar/config.jsonc"
FUZZEL="${DESKTOP}/skel/.config/fuzzel/fuzzel.ini"
KITTY="${DESKTOP}/skel/.config/kitty/kitty.conf"
CONTROL="${DESKTOP}/debian/control"
ART_CONTROL="${ARTWORK}/debian/control"
ART_INSTALL="${ARTWORK}/debian/install"
ART_FONT_ALIAS="${ARTWORK}/fonts/50-fluorineos-alias.conf"
CALAMARES_STYLE="${ARTWORK}/calamares/branding/fluorineos/stylesheet.qss"
GREETD="${REPO}/config/includes.chroot/etc/greetd/config.toml"
GREETER="${REPO}/config/includes.chroot/usr/local/bin/fluorineos-greeter"
PROFILE_D="${REPO}/config/includes.chroot/etc/profile.d/zzz-flr-live-session.sh"
CLEANUP="${REPO}/config/includes.chroot/usr/lib/fluorineos/installer-cleanup"
CAL_SETTINGS="${REPO}/config/includes.chroot/etc/calamares/settings.conf"
CAL_PACKAGES="${REPO}/config/includes.chroot/etc/calamares/modules/packages.conf"
LISTS="${REPO}/config/package-lists"

# A package name declared by the desktop package or by the live image.
declared() {
    local package=$1

    grep -qE "(^|[ ,])${package}([ ,]|$)" "${CONTROL}" && return 0
    grep -rqE "^${package}\$" "${LISTS}" && return 0
    grep -qE "(^|[ ,])${package}([ ,]|$)" "${ART_CONTROL}" 2>/dev/null && return 0
    return 1
}

# A command a shipped desktop entry or bar module is allowed to start.
resolvable() {
    local command=$1

    case "${command}" in
        activate | ignore | "") return 0 ;;
        swaync-client)
            declared sway-notification-center && return 0
            ;;
        nmtui)
            declared network-manager && return 0
            ;;
        bluetoothctl | bluetoothd)
            declared bluez && return 0
            ;;
    esac

    if [ -x "${DESKTOP}/bin/${command}" ] || [ -f "${DESKTOP}/bin/${command}" ]; then
        return 0
    fi

    declared "${command}"
}

# The waybar configuration is JSONC, so it is parsed with a small reader rather
# than a strict JSON tool. It prints the modules named in the layout arrays and
# the commands each module starts.
waybar_report=$(python3 - "${WAYBAR}" <<'PY'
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

text = re.sub(r",(\s*[}\]])", r"\1", "".join(stripped))
config = json.loads(text)

layout = []
for key in ("modules-left", "modules-center", "modules-right"):
    for name in config.get(key, []):
        layout.append(name)

missing = sorted({name for name in layout if name not in config})
commands = set()
for name, module in config.items():
    if not isinstance(module, dict):
        continue
    for key in ("exec", "on-click", "on-click-middle", "on-click-right",
                "on-scroll-up", "on-scroll-down"):
        value = module.get(key)
        if not isinstance(value, str):
            continue
        first = value.split()[0]
        commands.add(first)

print("missing:" + " ".join(missing))
print("commands:" + " ".join(sorted(commands)))
PY
)
waybar_missing=$(printf '%s\n' "${waybar_report}" | sed -n 's/^missing://p')
waybar_commands=$(printf '%s\n' "${waybar_report}" | sed -n 's/^commands://p')

# Hyprland and Waybar: a module named in the layout with no definition renders
# nothing, and the bar reports no error while doing it.
if [ -z "${waybar_missing}" ]; then
    ok "every Waybar module in the layout is defined"
else
    bad "Waybar modules named but not defined: ${waybar_missing}"
fi

# Hyprland and Waybar: every command a module starts has to exist in the image.
unresolved=""
for command in ${waybar_commands}; do
    if ! resolvable "${command}"; then
        unresolved="${unresolved} ${command}"
    fi
done

if [ -z "${unresolved}" ]; then
    ok "every command a Waybar module starts is shipped or declared"
else
    bad "Waybar starts commands the image does not declare:${unresolved}"
fi

# flr-config and hypridle: the panel edits one timeout and hypridle enforces
# another unless the two numbers are the same constant.
config_idle=$(sed -n 's/^readonly default_idle=\([0-9]\{1,\}\)$/\1/p' "${DESKTOP}/bin/flr-config")
idle_timeout=$(awk '
    /^[[:space:]]*listener[[:space:]]*\{/ { block = ""; inside = 1 }
    inside { block = block $0 "\n" }
    inside && /^[[:space:]]*\}/ {
        if (block ~ /hyprlock/) {
            n = split(block, lines, "\n")
            for (i = 1; i <= n; i++) {
                if (lines[i] ~ /^[[:space:]]*timeout[[:space:]]*=/) {
                    gsub(/[^0-9]/, "", lines[i])
                    print lines[i]
                }
            }
        }
        inside = 0
    }
' "${HYPRIDLE}" | tail -n 1)

if [ -n "${config_idle}" ] && [ "${config_idle}" = "${idle_timeout}" ]; then
    ok "flr-config and hypridle agree on the idle lock timeout (${config_idle}s)"
else
    bad "flr-config says ${config_idle:-nothing}, hypridle locks at ${idle_timeout:-nothing}"
fi

# flr-mode and hyprland.lua: the work profile restores the session defaults, so
# its values have to be the ones the compositor starts with.
mode_gaps_in=$(sed -n 's/^readonly work_gaps_in=\([0-9]\{1,\}\)$/\1/p' "${DESKTOP}/bin/flr-mode")
mode_gaps_out=$(sed -n 's/^readonly work_gaps_out=\([0-9]\{1,\}\)$/\1/p' "${DESKTOP}/bin/flr-mode")
mode_border=$(sed -n 's/^readonly work_border=\([0-9]\{1,\}\)$/\1/p' "${DESKTOP}/bin/flr-mode")
# Only the general block is the session default: window and workspace rules
# below it also set border_size or gaps, and a rule for a borderless overlay
# is not the geometry the work profile restores.
hypr_general=$(awk '
    /^[[:space:]]*general[[:space:]]*=[[:space:]]*\{/ { inside = 1; next }
    inside && /^[[:space:]]*\},?[[:space:]]*$/        { inside = 0 }
    inside
' "${HYPR}")
hypr_gaps_in=$(printf '%s\n' "${hypr_general}" |
    sed -n 's/^[[:space:]]*gaps_in[[:space:]]*=[[:space:]]*\([0-9]\{1,\}\),\?$/\1/p')
hypr_gaps_out=$(printf '%s\n' "${hypr_general}" |
    sed -n 's/^[[:space:]]*gaps_out[[:space:]]*=[[:space:]]*\([0-9]\{1,\}\),\?$/\1/p')
hypr_border=$(printf '%s\n' "${hypr_general}" |
    sed -n 's/^[[:space:]]*border_size[[:space:]]*=[[:space:]]*\([0-9]\{1,\}\),\?$/\1/p')

if [ "${mode_gaps_in}" = "${hypr_gaps_in}" ] &&
    [ "${mode_gaps_out}" = "${hypr_gaps_out}" ] &&
    [ "${mode_border}" = "${hypr_border}" ]; then
    ok "flr-mode restores the session geometry (${hypr_gaps_in}/${hypr_gaps_out}/${hypr_border})"
else
    bad "flr-mode restores ${mode_gaps_in}/${mode_gaps_out}/${mode_border}, session starts ${hypr_gaps_in}/${hypr_gaps_out}/${hypr_border}"
fi

# Design tokens and every runtime writer: the compositor config is not the only
# place opacity is set, and a profile that dims windows contradicts the rule
# even though the Lua file keeps 1.0.
opacity_drift=$(grep -oE 'inactive_opacity[[:space:]]+[0-9.]+' "${DESKTOP}/bin/flr-mode" 2>/dev/null |
    awk '{ print $2 }' | grep -vx '1.0' || true)

if [ -z "${opacity_drift}" ]; then
    ok "no profile sets window opacity below 1.0"
else
    bad "a profile sets inactive_opacity ${opacity_drift}"
fi

if grep -qE '^[[:space:]]*active_opacity[[:space:]]*=[[:space:]]*1\.0' "${HYPR}" &&
    grep -qE '^[[:space:]]*inactive_opacity[[:space:]]*=[[:space:]]*1\.0' "${HYPR}" &&
    grep -qE '^[[:space:]]*enabled[[:space:]]*=[[:space:]]*false' "${HYPR}"; then
    ok "compositor keeps full opacity and disabled shadows"
else
    bad "compositor no longer pins opacity or shadows to the design tokens"
fi

# Installer and session keyboard: the choice made during the installation is
# written to /etc/default/keyboard and has to reach the compositor, which
# otherwise types US on every layout.
if grep -q "keyboard_conf=\"\${FLR_KEYBOARD_CONF:-/etc/default/keyboard}\"" "${DESKTOP}/bin/flr-config" &&
    grep -q 'XKBLAYOUT' "${DESKTOP}/bin/flr-config" &&
    grep -q 'input:kb_layout' "${DESKTOP}/bin/flr-config"; then
    ok "flr-config applies the installed keyboard layout to Hyprland"
else
    bad "flr-config does not read /etc/default/keyboard for the session layout"
fi

# Startup ordering: hypridle reads its timeout once, at start, so the script
# that rewrites that file has to run before it.
config_line=$(grep -n 'flr-config apply' "${HYPR}" | head -n 1 | cut -d: -f1)
idle_line=$(grep -n 'exec_cmd("hypridle")' "${HYPR}" | head -n 1 | cut -d: -f1)

if [ -n "${config_line}" ] && [ -n "${idle_line}" ] && [ "${config_line}" -lt "${idle_line}" ]; then
    ok "flr-config apply starts before hypridle reads its timeout"
else
    bad "hypridle starts before flr-config rewrites the idle timeout"
fi

# Wallpaper: flr-wall, hyprlock, and the artwork package have to name the same
# directory, and the file they default to has to be installed.
wall_dir=$(sed -n 's/^readonly system_dir="\(.*\)"$/\1/p' "${DESKTOP}/bin/flr-wall")
default_wall=$(sed -n 's/^readonly default_wall="\(.*\)"$/\1/p' "${DESKTOP}/bin/flr-wall")
lock_path=$(sed -n 's/^[[:space:]]*path[[:space:]]*=[[:space:]]*\(.*\)$/\1/p' "${HYPRLOCK}" | head -n 1)

if [ -n "${wall_dir}" ] && grep -q "${wall_dir#/}/" "${ART_INSTALL}" &&
    [ -n "$(basename -- "${default_wall}")" ] &&
    grep -q "$(basename -- "${default_wall}")" "${ART_INSTALL}"; then
    ok "flr-wall wallpaper directory and default are installed by fluorine-artwork"
else
    bad "flr-wall points at ${wall_dir:-nothing}, which fluorine-artwork does not install"
fi

if [ "$(dirname -- "${lock_path}")" = "${wall_dir}" ]; then
    ok "hyprlock shows the wallpaper from the same directory as flr-wall"
else
    bad "hyprlock path ${lock_path:-unset} is outside ${wall_dir:-unset}"
fi

# One locker, one wallpaper daemon, one notification server. A second one in
# the package set fights the first for the same protocol.
duplicates=""
for package in swaylock hyprpaper dunst mako-notifier; do
    if declared "${package}"; then
        duplicates="${duplicates} ${package}"
    fi
done

if [ -z "${duplicates}" ]; then
    ok "no duplicate locker, wallpaper daemon, or notification server"
else
    bad "competing session components declared:${duplicates}"
fi

if grep -q 'lock_cmd = pidof hyprlock || hyprlock' "${HYPRIDLE}" &&
    grep -q 'pidof hyprlock || hyprlock' "${HYPRIDLE}" &&
    grep -q 'hyprlock' "${HYPR}" ; then
    ok "idle, manual lock, and the cheatsheet all reach hyprlock"
else
    bad "the lock path is not wired to hyprlock"
fi

# Session chain: greetd -> greeter wrapper -> tuigreet -> start-hyprland. The
# wrapper is the only place the theme is applied, and start-hyprland is the
# command the image requires instead of Hyprland directly.
greetd_user=$(sed -n 's/^user = "\(.*\)"$/\1/p' "${GREETD}")
if grep -q 'command = "/usr/local/bin/fluorineos-greeter"' "${GREETD}" &&
    [ "${greetd_user}" = "_greetd" ] &&
    grep -q -- '--cmd start-hyprland' "${GREETER}" &&
    [ -x "${GREETER}" ]; then
    ok "greetd runs the themed greeter as _greetd, ending in start-hyprland"
else
    bad "the greeter chain is broken"
fi

if grep -q 'exec start-hyprland' "${PROFILE_D}" && ! grep -qE '(^|[^t])Hyprland$' "${PROFILE_D}"; then
    ok "the live session starts through start-hyprland"
else
    bad "the live session does not start through start-hyprland"
fi

if find "${REPO}/config/includes.chroot" -name 'start-hyprland' | grep -q .; then
    bad "a file shadows the start-hyprland shipped by the hyprland package"
elif grep -rqE '^hyprland$' "${LISTS}"; then
    ok "start-hyprland comes from the hyprland package the image installs"
else
    bad "hyprland is not in any package list"
fi

# The installer removes what only the live medium needs, so a first boot does
# not offer an installer that is no longer there.
if grep -q '/etc/skel/Desktop/install-fluorineos.desktop' "${CLEANUP}" &&
    grep -q '/usr/share/applications/calamares' "${CLEANUP}"; then
    ok "installer-cleanup removes the live installer entry and shortcut"
else
    bad "installer-cleanup leaves the installer visible on the installed system"
fi

if grep -q 'calamares' "${CAL_PACKAGES}" && grep -q 'live-config' "${CAL_PACKAGES}" &&
    grep -q 'live-boot' "${CAL_PACKAGES}"; then
    ok "the packages step removes calamares and the live-system packages"
else
    bad "the packages step does not remove the live-only packages"
fi

# The modules that rewrite target configuration stay out of the sequence, and
# their configuration files say so.
off_sequence=""
for module in displaymanager networkcfg services-systemd grubcfg; do
    if awk '/^sequence:/{seq=1} seq && $0 ~ "^[[:space:]]*- " module "([[:space:]]|$)" {found=1} END{exit !found}' \
        module="${module}" "${CAL_SETTINGS}"; then
        off_sequence="${off_sequence} ${module}"
    fi
done

if [ -z "${off_sequence}" ]; then
    ok "no module that would rewrite greetd, network, units, or GRUB runs"
else
    bad "modules in the sequence that rewrite shipped configuration:${off_sequence}"
fi

# Toolkit selection: the environment variables the compositor sets only work
# when the packages behind them are installed.
if grep -q 'hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")' "${HYPR}" && declared qt6ct; then
    ok "QT_QPA_PLATFORMTHEME=qt6ct has qt6ct installed"
else
    bad "Qt platform theme is set to qt6ct but the package is not declared"
fi

if grep -q 'hl.env("XCURSOR_THEME", "Adwaita")' "${HYPR}" &&
    grep -qE 'adwaita-icon-theme' "${ART_CONTROL}"; then
    ok "the Adwaita cursor theme is provided by fluorine-artwork dependencies"
else
    bad "the cursor theme is set to Adwaita with nothing providing it"
fi

# Fonts: every theme names a family the image installs.
if grep -q 'font_family JetBrains Mono' "${KITTY}" &&
    grep -q 'font-family: "Space Grotesk"' "${DESKTOP}/skel/.config/waybar/style.css" &&
    grep -q '^font=Space Grotesk:' "${FUZZEL}" &&
    grep -q 'font-family: "Space Grotesk"' "${CALAMARES_STYLE}" &&
    grep -q '<family>Space Grotesk</family>' "${ART_FONT_ALIAS}" &&
    grep -q '<family>Inter</family>' "${ART_FONT_ALIAS}" &&
    declared fonts-jetbrains-mono && declared fonts-inter; then
    ok "terminal and UI fonts resolve through installed font packages"
else
    bad "a desktop surface names a font family nothing installs"
fi

if grep -q 'font_family = Space Grotesk' "${HYPRLOCK}" &&
    grep -q '<family>Space Grotesk</family>' "${ART_FONT_ALIAS}" &&
    grep -q '<family>Inter</family>' "${ART_FONT_ALIAS}" &&
    declared fonts-inter; then
    ok "the lock screen UI font resolves through the packaged alias"
else
    bad "the lock screen names a UI font without its packaged alias"
fi

# Desktop entries: every Exec= in a shipped entry starts something the package
# ships. A missing program turns a launcher row into a silent no-op.
entry_broken=""
for entry in "${DESKTOP}"/applications/*.desktop; do
    [ -r "${entry}" ] || continue
    exec_line=$(sed -n 's/^Exec=//p' "${entry}" | head -n 1)
    [ -n "${exec_line}" ] || continue
    command=$(printf '%s\n' "${exec_line}" | awk '{ print $1 }')
    case "${command}" in
        env | sh | bash) command=$(printf '%s\n' "${exec_line}" | awk '{ print $NF }') ;;
    esac
    if ! resolvable "${command}"; then
        entry_broken="${entry_broken} $(basename -- "${entry}"):${command}"
    fi
done

if [ -z "${entry_broken}" ]; then
    ok "every shipped desktop entry starts a program the image has"
else
    bad "desktop entries with unresolved commands:${entry_broken}"
fi

# The accessibility document tells a keyboard-only user which tools replace a
# pointer. A tool that ships nowhere turns that documented path into "command
# not found", which is worse than stating the path does not exist.
ACCESS_DOC="${REPO}/docs/ACCESSIBILITY.md"
missing_tools=""
for tool in fuzzel nmtui bluetoothctl flr-tui pulsemixer btop flr-store orca; do
    if grep -q "\`${tool}\`" "${ACCESS_DOC}" 2>/dev/null && ! resolvable "${tool}"; then
        missing_tools="${missing_tools} ${tool}"
    fi
done

if [ -z "${missing_tools}" ]; then
    ok "every keyboard-native tool named in docs/ACCESSIBILITY.md is installed"
else
    bad "docs/ACCESSIBILITY.md names keyboard tools the image does not install:${missing_tools}"
fi

# Live versus installed: every component that behaves differently has to test
# the same marker, or one of them takes the wrong branch.
if grep -q '/run/live' "${PROFILE_D}" &&
    grep -q 'ConditionPathExists=!/run/live' \
        "${REPO}/config/includes.chroot/etc/systemd/system/greetd.service.d/live-session.conf" &&
    grep -q '/run/live' "${DESKTOP}/bin/flr-ctl" &&
    grep -q '/run/live' "${DESKTOP}/bin/flr-welcome"; then
    ok "live detection uses the same /run/live marker everywhere"
else
    bad "a component detects the live medium differently from the others"
fi

# Present mode has to stop the idle daemon, or the screen locks in the middle of
# a presentation while the profile claims it will not.
present_block=$(awk '/present\)/,/;;/' "${DESKTOP}/bin/flr-mode")
if printf '%s' "${present_block}" | grep -q 'stop_idle'; then
    ok "present mode stops hypridle before it can lock the screen"
else
    bad "present mode leaves the idle lock armed"
fi

printf '\nSummary: %d passed, %d failed\n' "${PASS}" "${FAIL}"
[ "${FAIL}" -eq 0 ]
