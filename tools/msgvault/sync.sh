#!/bin/bash

set -uo pipefail

export PATH="/home/linuxbrew/.linuxbrew/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:${HOME}/.local/bin"

SCRIPT_NAME="$(basename "${0}")"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
DOTFILES_DIR="${DNB_DOTFILES_DIR:-$(cd "${SCRIPT_DIR}/../.." && pwd -P)}"
DNB_MSGVAULT_CONFIG_FILE="${DNB_MSGVAULT_CONFIG_FILE:-${SCRIPT_DIR}/config.env}"
# This marker records when the last run started.
STATE_FILE="${DNB_MSGVAULT_STATE_FILE:-${XDG_STATE_HOME:-${HOME}/.local/state}/msgvault/last-run}"
MSGVAULT_BIN="${DNB_MSGVAULT_BIN:-$(command -v msgvault || :)}"
QUIET="false"
VERBOSE="false"

print_help() {
  cat <<HELP
Usage:
  ${SCRIPT_NAME} [options]

Description:
  Run msgvault sync for scheduled automation. Each run is one entry in the
  msgvault daily logfile ~/.logs/YYYYMMDD-msgvault.log (slug msgvault/sync),
  separate from the shared ~/.logs/YYYYMMDD.log because of its size.
  Nothing is printed. Backups are handled by tools/msgvault/backup.

Options:
  --verbose  Enable verbose helper diagnostics through DNB_VERBOSE=1.
  --quiet    Disable helper diagnostics, even when DNB_VERBOSE=1.
  --help     Show this help.

Environment:
  DNB_MSGVAULT_BIN                 Executable override (default: msgvault from PATH).
  DNB_MSGVAULT_CONFIG_FILE         Helper config (default: ${SCRIPT_DIR}/config.env).
  DNB_MSGVAULT_STATE_FILE          Last-run marker
                                   (default: ${STATE_FILE}).
  DNB_MSGVAULT_IGNORED_ACCOUNTS    Space-separated retired accounts whose
                                   "no OAuth token" skip line is not logged.
HELP
}

parse_arguments() {
  while [[ "${#}" -gt 0 ]]; do
    case "${1}" in
    --verbose)
      VERBOSE="true"
      export DNB_VERBOSE="1"
      shift
      ;;
    --quiet)
      QUIET="true"
      shift
      ;;
    --help)
      print_help
      exit 0
      ;;
    --*)
      echo "ERROR: unknown option: ${1}" >&2
      print_help >&2
      exit 1
      ;;
    *)
      echo "ERROR: positional arguments are not supported: ${1}" >&2
      print_help >&2
      exit 1
      ;;
    esac
  done

  if [[ "${QUIET}" == "true" ]]; then
    VERBOSE="false"
    unset DNB_VERBOSE
  elif [[ "${DNB_VERBOSE:-}" == "1" ]]; then
    VERBOSE="true"
  fi
}

parse_arguments "$@"

for library in dnb-core-colors dnb-core-log; do
  # shellcheck disable=SC1090
  source "${DOTFILES_DIR}/bashrc/lib/00-core/${library}.bash"
done
export DNB_LOG_SUFFIX='msgvault'
export DNB_LOG_SLUG='msgvault/sync'
# Cron runs this script every 2 minutes; write to the logfile only.
export DNB_LOG_CONSOLE='off'

if [[ -f "${DNB_MSGVAULT_CONFIG_FILE}" ]]; then
  # shellcheck source=/dev/null
  source "${DNB_MSGVAULT_CONFIG_FILE}"
fi

# dnb_msgvault_mark_run
#
# Update the modification time of STATE_FILE, for the last sync.
dnb_msgvault_mark_run() {
  if ! mkdir -p "$(dirname "${STATE_FILE}")" || ! touch "${STATE_FILE}"; then
    dnb_log warn "cannot update the last-run marker ${STATE_FILE}"
  fi
}

# dnb_msgvault_write_output
#
# Write the collected sync output as one logfile entry and remove the file.
#
# Parameters:
#   $1 - Log level.
#   $2 - First line of the entry.
dnb_msgvault_write_output() {
  if [[ -n "${OUTPUT_FILE:-}" && -f "${OUTPUT_FILE}" ]]; then
    dnb_log_stdin "${1}" "${2}" <"${OUTPUT_FILE}" || :
    rm -f -- "${OUTPUT_FILE}"
  fi
}

dnb_msgvault_abort() {
  local exit_code="${1:-143}"

  dnb_msgvault_write_output warn "\$ msgvault sync --verbose (interrupted, exit ${exit_code})"
  dnb_msgvault_mark_run
  exit "${exit_code}"
}

# dnb_msgvault_filter_output
#
# Copy msgvault output from stdin to stdout, without the "Skipping <account>
# (no OAuth token ..." line for accounts in DNB_MSGVAULT_IGNORED_ACCOUNTS.
# These retired accounts stay in the archive, but are not synced any more.
#
# Example:
#   msgvault sync 2>&1 | dnb_msgvault_filter_output >"${OUTPUT_FILE}"
dnb_msgvault_filter_output() {
  local account=""
  local -a patterns=()

  for account in ${DNB_MSGVAULT_IGNORED_ACCOUNTS:-}; do
    patterns+=(-e "Skipping ${account} (no OAuth token")
  done

  if [[ "${#patterns[@]}" -eq 0 ]]; then
    cat
    return 0
  fi

  # grep exits 1 when every line is filtered out; that is not an error here.
  grep -v -F "${patterns[@]}" || true
}

trap 'dnb_msgvault_abort 129' HUP
trap 'dnb_msgvault_abort 130' INT
trap 'dnb_msgvault_abort 143' TERM

dnb_msgvault_mark_run

if [[ ! -x "${MSGVAULT_BIN}" ]]; then
  failure_reason="msgvault binary not found or not executable: ${MSGVAULT_BIN}"
  dnb_log error "${failure_reason}"
  exit 1
fi

if ! OUTPUT_FILE="$(mktemp "${TMPDIR:-/tmp}/msgvault-sync.XXXXXX")"; then
  failure_reason="cannot create a temporary file for the sync output"
  dnb_log error "${failure_reason}"
  exit 1
fi

started="${SECONDS}"
"${MSGVAULT_BIN}" sync --verbose 2>&1 | dnb_msgvault_filter_output >"${OUTPUT_FILE}"
sync_exit_code="${PIPESTATUS[0]}"
duration="$((SECONDS - started))"

if [[ "${sync_exit_code}" -ne 0 ]]; then
  dnb_msgvault_write_output error "\$ msgvault sync --verbose (exit ${sync_exit_code}, ${duration}s)"
  dnb_msgvault_mark_run
  exit "${sync_exit_code}"
fi

dnb_msgvault_write_output success "\$ msgvault sync --verbose (exit 0, ${duration}s)"
dnb_msgvault_mark_run
