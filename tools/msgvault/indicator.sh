#!/bin/bash

set -Eeuo pipefail

SCRIPT_NAME="$(basename "$0")"

usage() {
  cat <<USAGE
Usage:
  ${SCRIPT_NAME} [--issues-file <path>] [--settings-file <path>] [--unread-file <path>] [--state-file <path>] [--healthy-window-minutes <number>] [--show-unread] [--verbose]
  ${SCRIPT_NAME} --help

Options:
  --issues-file <path>        TOML issues file to read (default: ~/.config/polybar/issues.toml).
  --settings-file <path>      Polybar settings INI file used for colours (default: ~/.dotfiles/configs/session/polybar/configs/01-colours.ini).
  --unread-file <path>        Optional plain-text file containing a numeric unread count.
  --state-file <path>         Last-run marker that sync.sh and manual-sync.sh update; its age is the
                               time since the last msgvault run (default: ~/.local/state/msgvault/last-run).
  --log-dir <path>            Ignored. Accepted so a running Polybar with an older configuration keeps working.
  --healthy-window-minutes <number>
                               Time window in minutes to keep mailbox green when no errors occurred (default: 5).
  --show-unread               Attempt to append unread count when available.
  --verbose                   Print debug messages to stderr.
  --help                      Show this help.
USAGE
}

log_debug() {
  local message="$1"
  if [[ "${VERBOSE}" == "1" ]]; then
    printf 'DEBUG: %s\n' "${message}" >&2
  fi
}

get_colour() {
  local key="$1"
  local value=""

  value="$({ grep -E "^${key}[[:space:]]*=" "${SETTINGS_FILE}" || true; } | head -n1 | awk -F'=' '{gsub(/[[:space:]]/, "", $2); print $2}')"
  printf '%s' "${value}"
}

get_unread_count() {
  local unread_raw=""

  if [[ -n "${MSGVAULT_UNREAD_COUNT:-}" ]]; then
    unread_raw="${MSGVAULT_UNREAD_COUNT}"
    log_debug "Using unread count from MSGVAULT_UNREAD_COUNT"
  elif [[ -f "${UNREAD_FILE}" ]]; then
    unread_raw="$(head -n1 "${UNREAD_FILE}" | tr -d '[:space:]')"
    log_debug "Using unread count from unread file: ${UNREAD_FILE}"
  fi

  if [[ "${unread_raw}" =~ ^[0-9]+$ ]]; then
    printf '%s' "${unread_raw}"
    return 0
  fi

  printf ''
}

seconds_since_last_run() {
  local now_epoch=""
  local newest_epoch=""
  local age_seconds=""

  newest_epoch="$(stat -c %Y "${STATE_FILE}" 2>/dev/null || printf -- '-1')"
  if [[ ! "${newest_epoch}" =~ ^[0-9]+$ ]]; then
    log_debug "No last-run marker at ${STATE_FILE}"
    printf -- '-1'
    return 0
  fi

  now_epoch="$(date +%s)"

  age_seconds="$((now_epoch - newest_epoch))"
  if [[ "${age_seconds}" -lt 0 ]]; then
    age_seconds=0
  fi

  printf '%s' "${age_seconds}"
}

ISSUES_FILE="${HOME}/.config/polybar/issues.toml"
SETTINGS_FILE="${HOME}/.dotfiles/configs/session/polybar/configs/01-colours.ini"
UNREAD_FILE="${MSGVAULT_UNREAD_FILE:-${HOME}/.cache/msgvault/unread_count}"
STATE_FILE="${DNB_MSGVAULT_STATE_FILE:-${XDG_STATE_HOME:-${HOME}/.local/state}/msgvault/last-run}"
HEALTHY_WINDOW_MINUTES="5"
SHOW_UNREAD="0"
VERBOSE="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    usage
    exit 0
    ;;
  --issues-file)
    shift
    [[ $# -gt 0 ]] || {
      echo "ERROR: --issues-file requires a value" >&2
      usage >&2
      exit 1
    }
    ISSUES_FILE="$1"
    shift
    ;;
  --settings-file)
    shift
    [[ $# -gt 0 ]] || {
      echo "ERROR: --settings-file requires a value" >&2
      usage >&2
      exit 1
    }
    SETTINGS_FILE="$1"
    shift
    ;;
  --unread-file)
    shift
    [[ $# -gt 0 ]] || {
      echo "ERROR: --unread-file requires a value" >&2
      usage >&2
      exit 1
    }
    UNREAD_FILE="$1"
    shift
    ;;
  --state-file)
    shift
    [[ $# -gt 0 ]] || {
      echo "ERROR: --state-file requires a value" >&2
      usage >&2
      exit 1
    }
    STATE_FILE="$1"
    shift
    ;;
  --log-dir)
    # Ignored, see --help.
    shift
    [[ $# -gt 0 ]] || {
      echo "ERROR: --log-dir requires a value" >&2
      usage >&2
      exit 1
    }
    shift
    ;;
  --healthy-window-minutes)
    shift
    [[ $# -gt 0 ]] || {
      echo "ERROR: --healthy-window-minutes requires a value" >&2
      usage >&2
      exit 1
    }
    HEALTHY_WINDOW_MINUTES="$1"
    shift
    ;;
  --show-unread)
    SHOW_UNREAD="1"
    shift
    ;;
  --verbose)
    VERBOSE="1"
    shift
    ;;
  *)
    echo "ERROR: Unknown option: $1" >&2
    usage >&2
    exit 1
    ;;
  esac
done

if [[ ! "${HEALTHY_WINDOW_MINUTES}" =~ ^[0-9]+$ ]]; then
  echo "ERROR: --healthy-window-minutes must be a non-negative integer" >&2
  exit 1
fi

if [[ ! -f "${SETTINGS_FILE}" ]]; then
  echo "ERROR: settings file not found: ${SETTINGS_FILE}" >&2
  exit 1
fi

red="$(get_colour red)"
green="$(get_colour green)"
yellow="$(get_colour yellow)"

if [[ -z "${red}" || -z "${green}" || -z "${yellow}" ]]; then
  echo "ERROR: could not resolve red/green/yellow colours from ${SETTINGS_FILE}" >&2
  exit 1
fi

issue_state="OK"
if [[ -f "${ISSUES_FILE}" ]]; then
  issue_state="$({
    python3 - "${ISSUES_FILE}" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])

try:
    import tomllib
except ModuleNotFoundError:
    print("OK", end="")
    raise SystemExit(0)

try:
    data = tomllib.loads(path.read_text(encoding="utf-8"))
except Exception:
    print("OK", end="")
    raise SystemExit(0)

issues = data.get("issue", [])
if not isinstance(issues, list):
    issues = []

for item in issues:
    if not isinstance(item, dict):
        continue

    id_value = str(item.get("id", ""))
    label_value = str(item.get("label", ""))
    description_value = str(item.get("description", ""))
    blob = f"{id_value} {label_value} {description_value}".lower()

    if "msgvault" in blob:
        print("ISSUE", end="")
        raise SystemExit(0)

print("OK", end="")
PY
  } 2>/dev/null)"
fi

colour="${green}"
if [[ "${issue_state}" == "ISSUE" ]]; then
  colour="${red}"
else
  healthy_window_seconds="$((HEALTHY_WINDOW_MINUTES * 60))"
  run_age_seconds="$(seconds_since_last_run)"
  if [[ "${run_age_seconds}" == "-1" || "${run_age_seconds}" -gt "${healthy_window_seconds}" ]]; then
    colour="${yellow}"
  fi
fi

mail_icon=""
output="%{F${colour}}${mail_icon}%{F-}"

if [[ "${SHOW_UNREAD}" == "1" ]]; then
  unread_count="$(get_unread_count)"
  if [[ -n "${unread_count}" ]]; then
    output="${output} ${unread_count}"
  fi
fi

printf '%s\n' "${output}"
