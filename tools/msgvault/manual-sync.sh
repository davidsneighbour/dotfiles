#!/bin/bash

set -Eeuo pipefail

SCRIPT_NAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
DOTFILES_DIR="${DNB_DOTFILES_DIR:-$(cd "${SCRIPT_DIR}/../.." && pwd -P)}"
MSGVAULT_BIN="${DNB_MSGVAULT_BIN:-${HOME}/.local/bin/msgvault}"
# indicator.sh reads the age of this file to show when the last run was.
STATE_FILE="${DNB_MSGVAULT_STATE_FILE:-${XDG_STATE_HOME:-${HOME}/.local/state}/msgvault/last-run}"
PAUSE_ON_EXIT="0"
VERBOSE="0"
TRANSCRIPT_FILE=""

usage() {
  cat <<USAGE
${SCRIPT_NAME} - run a visible manual msgvault sync

Usage:
  ${SCRIPT_NAME} [--msgvault-bin <path>] [--pause-on-exit] [--verbose]
  ${SCRIPT_NAME} --help

Messages and the sync transcript go to the msgvault daily logfile
~/.logs/YYYYMMDD-msgvault.log (slug msgvault/manual-sync).

Options:
  --msgvault-bin <path>  msgvault executable path (default: ~/.local/bin/msgvault).
  --pause-on-exit       Wait for Enter before exiting, useful from Polybar terminals.
  --verbose             Print extra progress messages.
  --help                Show this help.
USAGE
}

parse_args() {
  while [[ "$#" -gt 0 ]]; do
    case "${1}" in
    --help)
      usage
      exit 0
      ;;
    --msgvault-bin)
      shift
      [[ "$#" -gt 0 ]] || {
        echo "ERROR: --msgvault-bin requires a value" >&2
        usage >&2
        exit 1
      }
      MSGVAULT_BIN="${1}"
      shift
      ;;
    --pause-on-exit)
      PAUSE_ON_EXIT="1"
      shift
      ;;
    --verbose)
      VERBOSE="1"
      shift
      ;;
    *)
      echo "ERROR: Unknown option: ${1}" >&2
      usage >&2
      exit 1
      ;;
    esac
  done
}

source_libs() {
  local colors_lib="${DOTFILES_DIR}/bashrc/lib/00-core/dnb-core-colors.bash"
  local log_lib="${DOTFILES_DIR}/bashrc/lib/00-core/dnb-core-log.bash"

  if [[ ! -f "${colors_lib}" || ! -f "${log_lib}" ]]; then
    echo "ERROR: required logging libraries not found below ${DOTFILES_DIR}" >&2
    exit 1
  fi

  # shellcheck source=/dev/null
  source "${colors_lib}"
  # shellcheck source=/dev/null
  source "${log_lib}"
}

# Messages and the transcript go to the msgvault daily logfile, next to the
# shared one, like the output of sync.sh.
init_logging() {
  export DNB_LOG_SUFFIX='msgvault'
  export DNB_LOG_SLUG='msgvault/manual-sync'
  dnb_log_init >/dev/null
}

# Update the modification time of STATE_FILE, which indicator.sh reads.
mark_run() {
  if ! mkdir -p "$(dirname "${STATE_FILE}")" || ! touch "${STATE_FILE}"; then
    dnb_log warn "cannot update the last-run marker ${STATE_FILE}"
  fi
}

# Write the sync transcript as one logfile entry and remove it. Progress
# lines that overwrite themselves with a carriage return keep their last
# state only.
write_transcript() {
  local level="${1}"
  local title="${2}"

  if [[ -z "${TRANSCRIPT_FILE}" || ! -f "${TRANSCRIPT_FILE}" ]]; then
    return 0
  fi
  sed -E 's/\r$//; s/.*\r//' "${TRANSCRIPT_FILE}" | dnb_log_stdin "${level}" "${title}" || :
  rm -f -- "${TRANSCRIPT_FILE}"
  TRANSCRIPT_FILE=""
}

log_verbose() {
  if [[ "${VERBOSE}" == "1" ]]; then
    dnb_log info "msgvault manual sync: ${*}"
  fi
}

pause_before_exit() {
  if [[ "${PAUSE_ON_EXIT}" != "1" || ! -t 0 ]]; then
    return 0
  fi

  printf '\nPress Enter to close this terminal... '
  if ! read -r; then
    printf '\n'
  fi
}

abort_run() {
  local exit_code="${1:-143}"

  dnb_log warn "msgvault manual sync interrupted"
  write_transcript warn "\$ msgvault sync --verbose (interrupted, exit ${exit_code})"
  mark_run
  exit "${exit_code}"
}

run_msgvault_sync() {
  local command_line=""
  local sync_exit_code="0"

  printf -v command_line "%q sync --verbose" "${MSGVAULT_BIN}"
  TRANSCRIPT_FILE="$(mktemp "${TMPDIR:-/tmp}/msgvault-manual-sync.XXXXXX")"

  if command -v script >/dev/null 2>&1; then
    script --quiet --return --command "${command_line}" "${TRANSCRIPT_FILE}" || sync_exit_code="$?"
    return "${sync_exit_code}"
  fi

  dnb_log warn "script command not found; falling back to tee logging without a pseudo-terminal"
  "${MSGVAULT_BIN}" sync --verbose 2>&1 | tee "${TRANSCRIPT_FILE}"
  sync_exit_code="${PIPESTATUS[0]}"
  return "${sync_exit_code}"
}

main() {
  local sync_exit_code="0"

  parse_args "$@"
  source_libs
  init_logging

  dnb_log info "Manual msgvault sync requested"
  dnb_log info "Sync transcript: $(dnb_log_file)"
  mark_run

  if [[ ! -x "${MSGVAULT_BIN}" ]]; then
    dnb_log error "msgvault binary not found or not executable: ${MSGVAULT_BIN}"
    pause_before_exit
    exit 1
  fi

  trap 'abort_run 129' HUP
  trap 'abort_run 130' INT
  trap 'abort_run 143' TERM

  log_verbose "running ${MSGVAULT_BIN} sync --verbose"
  if run_msgvault_sync; then
    sync_exit_code="0"
  else
    sync_exit_code="$?"
  fi

  mark_run
  if [[ "${sync_exit_code}" -ne 0 ]]; then
    write_transcript error "\$ msgvault sync --verbose (exit ${sync_exit_code})"
    dnb_log error "msgvault sync failed with exit code ${sync_exit_code}"
    pause_before_exit
    exit "${sync_exit_code}"
  fi

  write_transcript success '$ msgvault sync --verbose (exit 0)'
  dnb_log success "msgvault sync finished successfully"
  pause_before_exit
}

main "$@"
