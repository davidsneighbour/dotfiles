# shellcheck shell=bash

# Shared logging for Bash.
#
# Every entry goes to one logfile per day: `~/.logs/YYYYMMDD.log`.
#
# Logfile format:
#
#   Dec06 06:25:48 success [slug] single line message
#
#   ################################################################################
#   Dec06 06:25:48 info    [slug] first line of a multi-line message
#   second line
#   third line
#   ################################################################################
#
# Writers take an exclusive `flock` on the daily file and write each entry in
# one piece, so entries from parallel scripts never interleave.
#
# Environment:
#   DNB_LOG_SLUG     Slug shown in brackets (default: script basename, or `shell`).
#   DNB_LOG_DIR      Log folder (default: ~/.logs).
#   DNB_LOG_SUFFIX   Write to ~/.logs/YYYYMMDD-SUFFIX.log instead, for sources
#                    with too much output for the shared file (polybar,
#                    msgvault). Letters, digits, and `-` only.
#   DNB_LOG_FILE     Explicit logfile override, for tests only.
#   DNB_LOG_CONSOLE  `off` writes to the logfile only (set by `dnb-log --run`).
#   LOG_LEVEL        Threshold: error, warn, info, dry, skip (default: info).

# __dnb_log_level_to_priority
#
# Internal helper to map log levels to comparable numeric values.
__dnb_log_level_to_priority() {
  case "${1:-info}" in
  error) printf '0\n' ;;
  warn) printf '1\n' ;;
  info | success) printf '2\n' ;;
  dry) printf '3\n' ;;
  skip) printf '4\n' ;;
  *) printf '2\n' ;;
  esac
}

# __dnb_json_escape
#
# Print TEXT as JSON string content (without the surrounding quotes).
# Escapes backslash, quote, and all control characters.
__dnb_json_escape() {
  local text="${1-}"
  local out='' char='' code=0
  local i=0

  text="${text//\\/\\\\}"
  text="${text//\"/\\\"}"
  text="${text//$'\n'/\\n}"
  text="${text//$'\t'/\\t}"
  text="${text//$'\r'/\\r}"

  if [[ "${text}" != *[[:cntrl:]]* ]]; then
    printf '%s' "${text}"
    return 0
  fi

  for ((i = 0; i < ${#text}; i++)); do
    char="${text:i:1}"
    if [[ "${char}" == [[:cntrl:]] ]]; then
      printf -v code '%d' "'${char}"
      printf -v char '\\u%04x' "${code}"
    fi
    out+="${char}"
  done
  printf '%s' "${out}"
}

# __dnb_log_time VAR FORMAT [EPOCH]
#
# Store EPOCH (default: now) formatted with strftime FORMAT in VAR.
# Uses the C locale, so month names are always English (`Dec06`).
__dnb_log_time() {
  local LC_ALL=C
  printf -v "${1}" "%(${2})T" "${3:--1}"
}

# dnb_log_slug
#
# Print the slug for logfile entries.
#
# Behaviour:
#   - Uses DNB_LOG_SLUG when set.
#   - Otherwise uses the basename of the running script without extension.
#   - Falls back to `shell` for interactive shells.
#   - Replaces characters other than letters, digits, `.`, `_`, `/`, and `-`.
dnb_log_slug() {
  local slug="${DNB_LOG_SLUG:-}"

  if [[ -z "${slug}" ]]; then
    slug="${0##*/}"
    slug="${slug%.*}"
    case "${slug}" in
    '' | -* | bash | sh) slug='shell' ;;
    *) ;;
    esac
  fi

  printf '%s\n' "${slug//[^A-Za-z0-9._\/-]/-}"
}

# __dnb_log_path VAR [EPOCH]
#
# Store the logfile path for EPOCH (default: now) in VAR: DNB_LOG_FILE when
# set, else DNB_LOG_DIR/YYYYMMDD.log, or YYYYMMDD-SUFFIX.log with
# DNB_LOG_SUFFIX.
__dnb_log_path() {
  local day='' suffix="${DNB_LOG_SUFFIX:-}"

  if [[ -n "${DNB_LOG_FILE:-}" ]]; then
    printf -v "${1}" '%s' "${DNB_LOG_FILE}"
    return 0
  fi

  __dnb_log_time day '%Y%m%d' "${2:--1}"
  suffix="${suffix//[^A-Za-z0-9-]/-}"
  printf -v "${1}" '%s/%s%s.log' "${DNB_LOG_DIR:-${HOME}/.logs}" "${day}" "${suffix:+-${suffix}}"
}

# dnb_log_file
#
# Print the path of today's logfile (see __dnb_log_path).
# Does not create anything.
dnb_log_file() {
  local logfile=''

  __dnb_log_path logfile
  printf '%s\n' "${logfile}"
}

# dnb_log_init
#
# Create the log folder and print the path of today's logfile.
#
# Parameters:
#   none
#
# Behaviour:
#   - Creates the folder of the logfile when missing.
#   - Prints the logfile path to stdout, for example for "See <path>" hints.
#   - Entries after midnight go to the next day's file, so print the path
#     close to where you show it.
#
# Examples:
#   log_file="$(dnb_log_init)"
#
# Requirements:
#   - bash
dnb_log_init() {
  local logfile=''

  logfile="$(dnb_log_file)"
  if ! mkdir -p -- "${logfile%/*}"; then
    printf 'dnb_log_init: cannot create %s\n' "${logfile%/*}" >&2
    return 1
  fi
  printf '%s\n' "${logfile}"
}

# __dnb_log_append LEVEL SLUG MESSAGE [EPOCH]
#
# Format MESSAGE as one logfile entry and append it to the daily file under
# an exclusive lock. A message with more than one line becomes a block
# between separator lines. Failures print a short warning on stderr and
# return 1; they never stop the caller.
__dnb_log_append() {
  local level="${1}"
  local slug="${2}"
  local msg="${3-}"
  local epoch="${4:--1}"
  local timestamp='' logfile='' entry='' header=''
  # Separator line (80 characters) around multi-line entries.
  local rule='################################################################################'

  __dnb_log_path logfile "${epoch}"
  __dnb_log_time timestamp '%b%d %H:%M:%S' "${epoch}"

  # Remove trailing newlines, so "text\n" stays a single-line entry.
  while [[ "${msg}" == *$'\n' ]]; do
    msg="${msg%$'\n'}"
  done

  printf -v header '%s %-7s [%s]' "${timestamp}" "${level}" "${slug}"
  if [[ "${msg}" == *$'\n'* ]]; then
    entry="${rule}"$'\n'"${header} ${msg}"$'\n'"${rule}"$'\n'
  else
    entry="${header} ${msg}"$'\n'
  fi

  if ! mkdir -p -- "${logfile%/*}" 2>/dev/null; then
    printf 'dnb_log: cannot create %s\n' "${logfile%/*}" >&2
    return 1
  fi

  # Lock the logfile itself (no separate lock file in the log tree). Without
  # flock, the single append is still attempted.
  if ! {
    if command -v flock >/dev/null 2>&1; then
      flock -x -w 10 9 || printf 'dnb_log: lock timeout on %s, writing unlocked\n' "${logfile}" >&2
    fi
    printf '%s' "${entry}" >&9
  } 9>>"${logfile}"; then
    printf 'dnb_log: cannot write %s\n' "${logfile}" >&2
    return 1
  fi
  return 0
}

# dnb_log
#
# Unified logger for sourced helper functions and standalone helper scripts.
#
# Parameters:
#   level     Log level: error, warn, info, success, dry, skip.
#   message   Message text. More than one line makes a logfile block.
#
# Options:
#   --json         Print JSON output instead of formatted text.
#   --slug SLUG    Slug for this entry (default: dnb_log_slug).
#   --help         Show help output.
#
# Behaviour:
#   - Writes console lines to stderr, so stdout stays free for results,
#     and writes every entry to today's logfile (see top of this file).
#   - --json prints the JSON line to stdout; the logfile gets the normal entry.
#   - DNB_LOG_CONSOLE=off skips the console line (the logfile still gets it).
#   - Uses LOG_LEVEL filtering when set.
#   - Colours console output only for a terminal stderr (DNB_COLOR_MODE=auto)
#     and never emits a reset escape without colour.
#   - JSON mode escapes quotes, backslashes, and control characters.
#
# Examples:
#   dnb_log info "Loaded local environment"
#   dnb_log --json warn "Fallback used"
#   DNB_LOG_SLUG='cron/repo-update' dnb_log success "All repositories updated"
#
# Requirements:
#   - bash
#   - flock (util-linux), optional

dnb_log() {
  local json_mode='false'
  local level='info'
  local msg=''
  local slug=''
  local epoch=''
  local timestamp=''
  local threshold=''
  local current=''

  if [[ "$#" -eq 0 || "${1:-}" == '--help' ]]; then
    cat <<EOF2
${FUNCNAME[0]} - unified logger

Usage:
  ${FUNCNAME[0]} [--json] [--slug SLUG] <level> <message>
  ${FUNCNAME[0]} --help

Levels:
  error, warn, info, success, dry, skip

Logfile:
  $(dnb_log_file)
EOF2
    return 0
  fi

  while [[ "$#" -gt 0 ]]; do
    case "${1}" in
    --json)
      json_mode='true'
      shift
      ;;
    --slug)
      slug="${2:-}"
      shift 2 || shift
      ;;
    *) break ;;
    esac
  done

  level="${1:-info}"
  shift || true
  msg="${*}"

  threshold="$(__dnb_log_level_to_priority "${LOG_LEVEL:-info}")"
  current="$(__dnb_log_level_to_priority "${level}")"
  if ((current > threshold)); then
    return 0
  fi

  if [[ -n "${slug}" ]]; then
    slug="${slug//[^A-Za-z0-9._\/-]/-}"
  else
    slug="$(dnb_log_slug)"
  fi

  __dnb_log_time epoch '%s'
  __dnb_log_time timestamp '%b%d %H:%M:%S' "${epoch}"

  # A logfile problem must not stop the caller; the helper already warned.
  __dnb_log_append "${level}" "${slug}" "${msg}" "${epoch}" || :

  if [[ "${json_mode}" == 'true' ]]; then
    local json_line=''
    printf -v json_line '{"timestamp":"%s","level":"%s","message":"%s"}' \
      "$(__dnb_json_escape "${timestamp}")" "$(__dnb_json_escape "${level}")" "$(__dnb_json_escape "${msg}")"
    printf '%s\n' "${json_line}"
    return 0
  fi

  if [[ "${DNB_LOG_CONSOLE:-on}" == 'off' ]]; then
    return 0
  fi

  local color=''
  local color2=''
  local reset=''

  # In auto mode, only colour the console when stderr is a terminal.
  if [[ "${DNB_COLOR_MODE:-auto}" != 'auto' || -t 2 ]]; then
    color="$(__dnb_log_color "${level}")"
    color2="$(__dnb_log_color "debug")"
  fi
  if [[ -n "${color}" || -n "${color2}" ]]; then
    reset='\033[0m'
  fi

  local padded_level=''
  printf -v padded_level '%-7s' "${level}"

  printf '%b%s %b%s%b %s\n' "${color2}" "${timestamp}" "${color}" "${padded_level}" "${reset}" "${msg}" >&2
}

# dnb_log_stdin
#
# Read all of stdin and write it to the logfile as one entry.
#
# Parameters:
#   level   Log level (default: info).
#   title   Optional first line of the block, for example the command.
#
# Options:
#   --slug SLUG   Slug for this entry (default: dnb_log_slug).
#
# Behaviour:
#   - Removes ANSI colour and cursor escape sequences.
#   - Writes nothing when stdin is empty and no title is given.
#   - Does not print to the console and ignores LOG_LEVEL: captured output
#     is always kept.
#
# Examples:
#   some_command 2>&1 | dnb_log_stdin info '$ some_command --flag'
#
# Requirements:
#   - bash
#   - sed
dnb_log_stdin() {
  local slug='' level='' title='' body=''

  if [[ "${1:-}" == '--slug' ]]; then
    slug="${2:-}"
    shift 2 || shift
  fi
  level="${1:-info}"
  title="${2:-}"

  if [[ -n "${slug}" ]]; then
    slug="${slug//[^A-Za-z0-9._\/-]/-}"
  else
    slug="$(dnb_log_slug)"
  fi

  # C locale: bracket ranges must be byte ranges.
  body="$(LC_ALL=C sed -E 's/\x1b\[[0-9;?]*[ -\/]*[@-~]//g; s/\x1b\][^\x07]*\x07//g; s/\r$//')"
  if [[ -z "${body}" && -z "${title}" ]]; then
    return 0
  fi
  if [[ -n "${title}" && -n "${body}" ]]; then
    body="${title}"$'\n'"${body}"
  elif [[ -n "${title}" ]]; then
    body="${title}"
  fi

  __dnb_log_append "${level}" "${slug}" "${body}"
}

# dnb_log_capture_start
#
# Copy all output of the current shell into a temporary file, and keep
# showing it. dnb_log_capture_stop writes the copy to the logfile as one
# block entry. Use it for short traces, such as the shell startup.
#
# Parameters:
#   level   Log level of the entry (default: info).
#   title   Optional first line of the block.
#
# Options:
#   --slug SLUG   Slug for the entry (default: dnb_log_slug at stop time).
#
# Behaviour:
#   - Redirects stdout and stderr of the current shell through tee.
#   - Returns 1 and changes nothing when a capture is already running or no
#     temporary file can be made.
#
# Examples:
#   dnb_log_capture_start --slug bash/bashrc info 'Shell startup output'
#   source "${BASHRC_PATH}/bashrc"
#   dnb_log_capture_stop
#
# Requirements:
#   - bash, mktemp, tee
dnb_log_capture_start() {
  local slug=''

  if [[ "${1:-}" == '--slug' ]]; then
    slug="${2:-}"
    shift 2 || shift
  fi
  if [[ -n "${__DNB_LOG_CAPTURE_FILE:-}" ]]; then
    printf 'dnb_log_capture_start: a capture is already running\n' >&2
    return 1
  fi
  if ! __DNB_LOG_CAPTURE_FILE="$(mktemp "${TMPDIR:-/tmp}/dnb-log-capture.XXXXXX")"; then
    __DNB_LOG_CAPTURE_FILE=''
    printf 'dnb_log_capture_start: cannot create a temporary file\n' >&2
    return 1
  fi
  __DNB_LOG_CAPTURE_SLUG="${slug}"
  __DNB_LOG_CAPTURE_LEVEL="${1:-info}"
  __DNB_LOG_CAPTURE_TITLE="${2:-}"

  # Keep the original streams, so dnb_log_capture_stop can restore them.
  exec {__DNB_LOG_CAPTURE_OUT}>&1 {__DNB_LOG_CAPTURE_ERR}>&2
  exec > >(tee -- "${__DNB_LOG_CAPTURE_FILE}") 2>&1
  __DNB_LOG_CAPTURE_PID="$!"
}

# dnb_log_capture_stop
#
# End the capture of dnb_log_capture_start, restore stdout and stderr, and
# write the captured output to the logfile as one block entry. Does nothing
# when no capture is running.
dnb_log_capture_stop() {
  local -a slug_args=()
  local _=''

  if [[ -z "${__DNB_LOG_CAPTURE_FILE:-}" ]]; then
    return 0
  fi

  exec 1>&"${__DNB_LOG_CAPTURE_OUT}" 2>&"${__DNB_LOG_CAPTURE_ERR}"
  exec {__DNB_LOG_CAPTURE_OUT}>&- {__DNB_LOG_CAPTURE_ERR}>&-

  # tee ends when the last writer closes the pipe. A background job that
  # inherited the pipe can keep it open, so wait at most one second.
  for _ in {1..20}; do
    kill -0 "${__DNB_LOG_CAPTURE_PID}" 2>/dev/null || break
    sleep 0.05
  done

  if [[ -n "${__DNB_LOG_CAPTURE_SLUG}" ]]; then
    slug_args=(--slug "${__DNB_LOG_CAPTURE_SLUG}")
  fi
  dnb_log_stdin "${slug_args[@]}" "${__DNB_LOG_CAPTURE_LEVEL}" "${__DNB_LOG_CAPTURE_TITLE}" \
    <"${__DNB_LOG_CAPTURE_FILE}" || :
  rm -f -- "${__DNB_LOG_CAPTURE_FILE}"
  unset __DNB_LOG_CAPTURE_FILE __DNB_LOG_CAPTURE_SLUG __DNB_LOG_CAPTURE_LEVEL \
    __DNB_LOG_CAPTURE_TITLE __DNB_LOG_CAPTURE_OUT __DNB_LOG_CAPTURE_ERR __DNB_LOG_CAPTURE_PID
}
