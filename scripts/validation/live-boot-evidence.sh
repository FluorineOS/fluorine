#!/usr/bin/env bash
set -euo pipefail

# Read-only evidence collector for a booted FluorineOS live medium.
#
# This script runs on the live system, not on a build host. It gathers the facts
# the live boot matrix asks for into one directory so a result can be recorded
# without hand-copying terminal output. It does not install, remove, mount,
# unmount, restart a unit, or write outside --output. It never invokes sudo.
#
# Usage:
#   bash scripts/validation/live-boot-evidence.sh --output DIR [--label TEXT]
#
# DIR must be outside the source repository and empty or absent. The run is
# repeatable: one directory per boot.

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "${SCRIPT_DIR}/../.." && pwd)

OUTPUT=""
LABEL="unlabelled run"

usage() {
    cat <<'EOF'
Usage: live-boot-evidence.sh --output DIR [--label TEXT]

Collect read-only live-boot evidence into DIR.

Options:
  --output DIR    Destination directory. Must be outside the repository and
                  empty or absent. Required.
  --label TEXT    Free-text environment label stored in summary.txt.
  -h, --help      Show this help.

Exit: 0 when the evidence directory was written, 2 on a usage error.
EOF
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 2
}

outside_repo() {
    local path=$1
    local resolved=""
    local repo_real=""

    resolved=$(realpath -m -- "${path}") || return 1
    repo_real=$(realpath -m -- "${REPO_ROOT}") || return 1
    case "${resolved}/" in
        "${repo_real}/"*) return 1 ;;
        *) return 0 ;;
    esac
}

# capture FILE COMMAND [ARGS...]
# Records the command line, its output, and a non-zero status without aborting
# the collection. A missing tool is recorded, not treated as a failure.
capture() {
    local file=$1
    shift

    {
        printf '$ %s\n' "$*"
        if command -v "$1" >/dev/null 2>&1; then
            "$@" 2>&1 || printf '(exit %s)\n' "$?"
        else
            printf '(command not found: %s)\n' "$1"
        fi
        printf '\n'
    } >>"${OUTPUT}/${file}"
}

# capture_shell FILE COMMAND_STRING
# For read-only pipelines. The command string is fixed in this script; it is
# never built from user input.
capture_shell() {
    local file=$1
    local command=$2

    {
        printf '$ %s\n' "${command}"
        bash -c "${command}" 2>&1 || printf '(exit %s)\n' "$?"
        printf '\n'
    } >>"${OUTPUT}/${file}"
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --output)
            [ "$#" -ge 2 ] || die "--output requires a value"
            OUTPUT=$2
            shift 2
            ;;
        --label)
            [ "$#" -ge 2 ] || die "--label requires a value"
            LABEL=$2
            shift 2
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        --)
            shift
            [ "$#" -eq 0 ] || die "unexpected positional argument: $1"
            break
            ;;
        *)
            usage >&2
            die "unknown option: $1"
            ;;
    esac
done

[ -n "${OUTPUT}" ] || die "--output is required"
outside_repo "${OUTPUT}" ||
    die "evidence must be outside the source repository: ${OUTPUT}"

if [ -e "${OUTPUT}" ]; then
    [ -d "${OUTPUT}" ] || die "output path is not a directory: ${OUTPUT}"
    if [ -n "$(find "${OUTPUT}" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
        die "output directory is not empty: ${OUTPUT}"
    fi
fi
mkdir -p -- "${OUTPUT}" || die "cannot create output directory: ${OUTPUT}"

for file in \
    summary.txt boot.txt systemd.txt session.txt graphics.txt input.txt \
    audio.txt network.txt bluetooth.txt storage.txt permissions.txt \
    packages.txt firmware.txt; do
    : >"${OUTPUT}/${file}" || die "cannot write ${OUTPUT}/${file}"
done

# --- boot and kernel --------------------------------------------------------

capture boot.txt cat /proc/cmdline
capture boot.txt findmnt -no SOURCE,FSTYPE,OPTIONS /
capture boot.txt mount
capture boot.txt swapon --show
capture boot.txt zramctl
capture boot.txt timedatectl
capture boot.txt lsblk -f
capture boot.txt uname -a

# --- systemd ----------------------------------------------------------------

capture systemd.txt systemctl is-system-running
capture systemd.txt systemctl get-default
capture systemd.txt systemctl --failed --no-legend
capture systemd.txt systemctl status greetd --no-pager -l
capture systemd.txt systemctl status live-config --no-pager -l
capture_shell systemd.txt "journalctl -b -p err --no-pager -n 200"

# --- session ----------------------------------------------------------------

capture session.txt who
capture session.txt tty
capture session.txt loginctl list-sessions --no-legend
capture session.txt pgrep -a Hyprland
capture session.txt pgrep -a start-hyprland
capture session.txt pgrep -a waybar
capture session.txt pgrep -a hypridle
capture session.txt pgrep -a kanshi
capture session.txt pgrep -a swaybg
capture session.txt hyprctl version
capture session.txt hyprctl getoption general:border_size
capture session.txt hyprctl getoption decoration:rounding
capture session.txt hyprctl getoption decoration:shadow:enabled
capture session.txt hyprctl getoption decoration:active_opacity
capture session.txt hyprctl getoption decoration:inactive_opacity

# --- graphics and input -----------------------------------------------------

capture graphics.txt lspci -nn
capture graphics.txt hyprctl systeminfo
capture graphics.txt hyprctl monitors
capture graphics.txt glxinfo -B
capture_shell graphics.txt "journalctl -b -k --no-pager | grep -iE 'amdgpu|i915|nouveau|nvidia|drm|renderer|llvmpipe' | tail -n 80"

capture input.txt hyprctl devices
capture input.txt localectl status

# --- audio ------------------------------------------------------------------

capture audio.txt wpctl status
capture audio.txt pactl info
capture audio.txt aplay -l

# --- network and bluetooth --------------------------------------------------

capture network.txt nmcli device status
capture network.txt ip -br address
capture network.txt ip route
capture network.txt cat /etc/resolv.conf
capture network.txt rfkill list
capture network.txt nmcli radio

capture bluetooth.txt rfkill list
capture bluetooth.txt bluetoothctl show

# --- storage ----------------------------------------------------------------

capture storage.txt lsblk -f
capture storage.txt findmnt -t overlay,squashfs,iso9660,udf
capture storage.txt df -h

# --- permissions ------------------------------------------------------------

capture permissions.txt id
capture permissions.txt getent passwd "${USER:-user}"
capture permissions.txt getent group sudo
capture permissions.txt stat -c '%a %U %G %n' /etc/sudoers.d/99-fluorine-live-installer
capture permissions.txt find /etc/sudoers.d -maxdepth 1 -type f -printf '%m %u %g %p\n'
capture permissions.txt test -e /run/live

# --- packages and firmware --------------------------------------------------

# shellcheck disable=SC2016 # the format string is expanded by dpkg-query
capture packages.txt dpkg-query -W -f='${Package} ${Version} ${Status}\n' \
    fluorine-desktop fluorine-artwork fluorine-keyring hyprland waybar \
    live-boot live-config calamares
capture_shell firmware.txt "journalctl -b -k --no-pager | grep -iE 'firmware|microcode|failed to load' | tail -n 80"
capture_shell firmware.txt "dmesg | grep -iE 'firmware|microcode' | tail -n 80"

# --- summary ----------------------------------------------------------------

live_medium=no
if [ -d /run/live ]; then
    live_medium=yes
fi

# shellcheck disable=SC1091 # /etc/os-release exists on the target, not on every host
os_name=$(. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-unknown}" || printf 'unknown')

system_state=$(systemctl is-system-running 2>/dev/null || true)
failed_units=$(systemctl --failed --no-legend 2>/dev/null | wc -l | tr -d ' ' || true)
hyperland_version=$(hyprctl version 2>/dev/null | awk 'NR == 1 { print; exit }' || true)
session_type=${XDG_SESSION_TYPE:-unknown}

{
    printf 'schema=fluorineos.live-boot-evidence/1\n'
    printf 'label=%s\n' "${LABEL}"
    printf 'timestamp_utc=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'live_medium=%s\n' "${live_medium}"
    printf 'user=%s\n' "${USER:-unknown}"
    printf 'uid=%s\n' "$(id -u 2>/dev/null || printf 'unknown')"
    printf 'hostname=%s\n' "$(hostname 2>/dev/null || printf 'unknown')"
    printf 'kernel=%s\n' "$(uname -r 2>/dev/null || printf 'unknown')"
    printf 'os=%s\n' "${os_name:-unknown}"
    printf 'system_state=%s\n' "${system_state:-unknown}"
    printf 'failed_units=%s\n' "${failed_units:-unknown}"
    printf 'session_type=%s\n' "${session_type}"
    printf 'hyprland=%s\n' "${hyperland_version:-not running}"
    printf 'evidence_dir=%s\n' "$(realpath -- "${OUTPUT}")"
} >"${OUTPUT}/summary.txt"

printf 'Wrote live-boot evidence to %s\n' "$(realpath -- "${OUTPUT}")"
printf 'Next: scripts/validation/record-result.sh --test-id <ID> --result <STATUS> \\\n'
printf '  --environment "%s" --evidence %s/summary.txt\n' "${LABEL}" "$(realpath -- "${OUTPUT}")"
