#!/bin/bash
#
# gdrive-sync.sh - mirror Google Drive down to the Storage drive.
#
# Runs `rclone sync` from the read-only rclone remote `gdrive:` into
# /mnt/storage/GoogleDrive. The sync goes down only: files that are not on
# Google Drive are deleted from the local copy, and local changes are
# overwritten. See README.md in this folder.
#
# The cronjob (cron.yaml in this folder) runs `--run`. A lock makes sure that
# only one sync runs: every other start reports the running sync and exits 0.

set -Eeuo pipefail

SCRIPT_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null && pwd)/${BASH_SOURCE[0]##*/}"
REPO_ROOT="$(cd "${SCRIPT_PATH%/*}/../../.." >/dev/null && pwd)"

# shellcheck source=bashrc/lib/00-core/dnb-core-colors.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-colors.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui-theme.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-ui-theme.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-ui.bash"
# check_mount_responds
# shellcheck source=tools/system-checkup/lib.sh
source "${REPO_ROOT}/tools/system-checkup/lib.sh"
export DNB_LOG_SLUG='gdrive/sync'

# The GDRIVE_SYNC_* overrides exist for tests.
REMOTE="${GDRIVE_SYNC_REMOTE:-gdrive:}"
MOUNT_POINT="${GDRIVE_SYNC_MOUNT:-/mnt/storage}"
MOUNT_FSTYPE="${GDRIVE_SYNC_FSTYPE-ext4}"
TARGET_DIR="${MOUNT_POINT}/${GDRIVE_SYNC_FOLDER:-GoogleDrive}"
STATE_DIR="${GDRIVE_SYNC_STATE_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}/gdrive-sync}"

# rclone output goes to ~/.logs/YYYYMMDD-gdrive-sync.log; start, end, and
# summary go to the shared daily logfile.
LOG_SUFFIX='gdrive-sync'

LOCK_FILE="${STATE_DIR}/lock"
PID_FILE="${STATE_DIR}/pid"
PROGRESS_FILE="${STATE_DIR}/progress"
LAST_RUN_FILE="${STATE_DIR}/last-run"
LAST_SUCCESS_FILE="${STATE_DIR}/last-success"
FIFO="${STATE_DIR}/rclone.fifo"

# --log-format '' removes the rclone timestamp; dnb_log adds its own.
# Progress is logged every 10 minutes, also without --verbose.
STATS_INTERVAL=600
RCLONE_OPTS=(
  --fast-list
  --log-format ''
  --stats "${STATS_INTERVAL}s" --stats-one-line --stats-log-level NOTICE
  --contimeout 60s --timeout 5m
  --retries 3 --low-level-retries 10
)
# Seconds for the reachability probe of the remote, and for --stop.
PROBE_TIMEOUT=120
STOP_TIMEOUT=120
# Number of error and notice lines that the summary repeats.
SUMMARY_LINES=20

STATS_PATTERN='^NOTICE: +[0-9.]+ [A-Za-z]+ / [0-9.]+ [A-Za-z]+, (-|[0-9]+%),'

ACTION=''
VERBOSE=0
FOLLOW=0
# 1 when rclone logs every file: with --verbose, and until the first success.
VERBOSE_RCLONE=0
RCLONE_PID=''
STOP_REQUESTED=0
ERROR_COUNT=0
NOTICE_COUNT=0
ERROR_LINES=()
NOTICE_LINES=()
LAST_STATS=''

usage() {
  cat <<EOF
Usage: ${SCRIPT_PATH##*/} <action> [--follow] [--verbose]

Description:
  Mirror the read-only rclone remote ${REMOTE} into ${TARGET_DIR}.
  The sync goes down only: it deletes local files that are not on Google
  Drive and overwrites local changes. Only one sync runs at a time; a start
  while a sync runs reports that sync and exits without an error.

Options:
  --run          Run the sync in this terminal and wait for its end (cronjob).
  --start        Start the sync in the background and return.
  --restart      Stop the running sync, then start it in the background.
  --stop         Stop the running sync.
  --status       Show the running sync, its progress, and the last result.
  --check        Compare Google Drive with the local folder and show counts.
  --diff         Compare and also list different, missing, or unreadable files.
  --last-errors  Show errors, warnings, and notices from the last completed run,
                 with a count for each repeated message.
  --follow       With --status, watch for changes until Ctrl+C.
                 Show a minute countdown to the next expected progress report.
  --verbose      Log every file (rclone -v) and show rclone output here.
                 Until one sync has finished without errors, every sync does this.
  -h, --help     Show this help.

Examples:
  gdrive-sync --start
  gdrive-sync --status --follow
  gdrive-sync --check
  gdrive-sync --diff
  gdrive-sync --last-errors
  gdrive-sync --restart --verbose

Comparison markers (Google Drive is the source, local is the destination):
  = path       Matching under rclone's size and available checksum checks.
  + path       Only on Google Drive; missing locally.
  - path       Only locally; missing on Google Drive.
  * path       Present on both sides, but different.
  ! path       Could not read or check the file.
  --check shows counts for all markers; --diff also lists +, -, *, and ! paths.
  Comparisons scan both sides without changing their files. Files without a
  common checksum have limited content verification. Duplicate names and
  Google document exports can also limit verification; review diagnostics.
  A current comparison cannot identify which side changed or deleted a file.
  Comparison exit status: 0 if rclone finds a match, non-zero for differences,
  unavailable prerequisites, or errors. A partial report can accompany errors.

Logs:
  rclone output    ~/.logs/YYYYMMDD-${LOG_SUFFIX}.log
  start and result ~/.logs/YYYYMMDD.log (slug ${DNB_LOG_SLUG})
State: ${STATE_DIR/#"${HOME}"/\~}
EOF
}

set_action() {
  if [[ -n "${ACTION}" ]]; then
    dnb_ui_error "Use only one action: ${ACTION} and ${1}."
    usage >&2
    exit 2
  fi
  ACTION="${1}"
}

parse_args() {
  # Help remains safe even when combined with invalid options.
  local arg
  for arg in "$@"; do
    if [[ "${arg}" == --help || "${arg}" == -h ]]; then
      usage
      exit 0
    fi
  done
  if [[ "${#}" -eq 0 ]]; then
    usage
    exit 0
  fi
  while [[ "${#}" -gt 0 ]]; do
    case "${1}" in
    --run | --start | --restart | --stop | --status | --check | --diff | --last-errors) set_action "${1#--}" ;;
    --verbose) VERBOSE=1 ;;
    --follow) FOLLOW=1 ;;
    *)
      dnb_ui_error "Unknown option: ${1}"
      usage >&2
      exit 2
      ;;
    esac
    shift
  done
  if [[ -z "${ACTION}" ]]; then
    dnb_ui_error "Give an action listed in --help."
    usage >&2
    exit 2
  fi
  if [[ "${FOLLOW}" -eq 1 && "${ACTION}" != status ]]; then
    dnb_ui_error "Use --follow with --status."
    usage >&2
    exit 2
  fi
}

verbose() {
  if [[ "${VERBOSE}" -eq 1 ]]; then
    dnb_ui_info "$*"
  fi
}

format_time() {
  date -d "@${1}" '+%F %R'
}

format_duration() {
  local seconds="${1}"
  printf '%dh %02dm\n' "$((seconds / 3600))" "$((seconds % 3600 / 60))"
}

# Print KEY from a state file of key=value lines, or nothing.
state_value() {
  local file="${1}"
  local key="${2}"
  if [[ -f "${file}" ]]; then
    sed -n "s/^${key}=//p" "${file}"
  fi
}

write_state() {
  local file="${1}"
  shift
  printf '%s\n' "$@" >"${file}.tmp"
  mv -f -- "${file}.tmp" "${file}"
}

ensure_state_dir() {
  mkdir -p -- "${STATE_DIR}"
  chmod 0700 -- "${STATE_DIR}"
}

# Print the PID of the running sync. Returns 1 when no sync runs. The lock,
# not the PID file, decides: a PID file can be left over after a crash.
running_pid() {
  if [[ ! -f "${LOCK_FILE}" ]]; then
    return 1
  fi
  if flock -n "${LOCK_FILE}" true; then
    return 1
  fi
  state_value "${PID_FILE}" pid
}

report_running() {
  local pid="${1}"
  local started
  started="$(state_value "${PID_FILE}" started)"
  dnb_ui_info "A Google Drive sync is already running (PID ${pid:-unknown}${started:+, started $(format_time "${started}")}). Nothing started. See gdrive-sync --status, or use --restart."
}

# Checks before a sync. Returns 0 to sync, 1 on an error, and 2 to skip
# (rclone or the remote is missing, or the remote cannot be reached).
preflight() {
  local result
  local remote_name="${REMOTE%%:*}"

  if ! command -v rclone >/dev/null 2>&1; then
    dnb_ui_warning "rclone is not installed. Sync skipped."
    return 2
  fi
  if ! grep -qx -- "${remote_name}:" < <(rclone listremotes); then
    dnb_ui_warning "The rclone remote ${remote_name} is not configured (see README.md). Sync skipped."
    return 2
  fi
  # A missing drive must never fill the empty folder below the mount point.
  if ! result="$(check_mount_responds "${MOUNT_POINT}" "${MOUNT_FSTYPE}")"; then
    dnb_ui_error "${result}. Connect the Storage drive and try again."
    return 1
  fi
  if ! result="$(timeout "${PROBE_TIMEOUT}" rclone lsf --max-depth 1 --dirs-only -- "${REMOTE}" 2>&1 >/dev/null)"; then
    dnb_ui_warning "Cannot reach ${REMOTE}: ${result##*$'\n'}. Sync skipped; the next run tries again."
    return 2
  fi
  verbose "${MOUNT_POINT} is mounted and ${REMOTE} answers"
}

# Make the target folder and make sure that it is on the expected mount.
prepare_target() {
  mkdir -p -- "${TARGET_DIR}"
  check_target_mount
}

check_target_mount() {
  local mount
  mount="$(findmnt -n -o TARGET -T "${TARGET_DIR}")"
  if [[ "${mount}" != "${MOUNT_POINT}" ]]; then
    dnb_ui_error "${TARGET_DIR} is on ${mount}, not on ${MOUNT_POINT}. Check the target mount."
    return 1
  fi
}

# Write one rclone line to the rclone logfile. Errors are also shown here;
# with --verbose, all lines are.
log_rclone_line() {
  local line="${1}"
  local level='info'
  local console='off'

  if [[ "${VERBOSE}" -eq 1 ]]; then
    console='on'
  fi
  if [[ "${line}" =~ ${STATS_PATTERN} ]]; then
    LAST_STATS="${line#NOTICE: }"
    LAST_STATS="${LAST_STATS#"${LAST_STATS%%[![:space:]]*}"}"
    write_state "${PROGRESS_FILE}" "time=$(date +%s)" "stats=${LAST_STATS}"
  elif [[ "${line}" == ERROR* || "${line}" == CRITICAL* ]]; then
    level='error'
    console='on'
    ERROR_COUNT=$((ERROR_COUNT + 1))
    if [[ "${#ERROR_LINES[@]}" -lt "${SUMMARY_LINES}" ]]; then
      ERROR_LINES+=("${line}")
    fi
  elif [[ "${line}" == NOTICE* ]]; then
    NOTICE_COUNT=$((NOTICE_COUNT + 1))
    if [[ "${#NOTICE_LINES[@]}" -lt "${SUMMARY_LINES}" ]]; then
      NOTICE_LINES+=("${line}")
    fi
  fi
  DNB_LOG_SUFFIX="${LOG_SUFFIX}" DNB_LOG_CONSOLE="${console}" dnb_log "${level}" "${line}"
}

# Read rclone output until rclone closes it. A trapped signal interrupts
# `read` with a status above 128; keep reading, so that the last lines of a
# stopped rclone are logged too.
stream_rclone_log() {
  local line
  local rc
  while :; do
    rc=0
    IFS= read -r line || rc="${?}"
    if [[ "${rc}" -gt 128 ]]; then
      continue
    fi
    if [[ "${rc}" -ne 0 ]]; then
      if [[ -n "${line}" ]]; then
        log_rclone_line "${line}"
      fi
      return 0
    fi
    log_rclone_line "${line}"
  done
}

on_signal() {
  STOP_REQUESTED=1
  if [[ -z "${RCLONE_PID}" ]]; then
    dnb_log warn "Stopped before the sync started"
    exit 143
  fi
  # rclone can have ended already; then there is nothing to stop.
  kill -TERM "${RCLONE_PID}" 2>/dev/null || :
}

on_error() {
  dnb_log error "Unexpected failure at line ${1} (exit ${2}). The next run tries again."
}

cleanup() {
  rm -f -- "${FIFO}"
  if [[ "$(state_value "${PID_FILE}" pid)" == "${$}" ]]; then
    rm -f -- "${PID_FILE}"
  fi
}

# Write the result of a sync to the state files and the shared logfile.
finish_run() {
  local rc="${1}"
  local started="${2}"
  local finished
  local result
  local summary
  local details=''
  local line

  finished="$(date +%s)"
  if [[ "${STOP_REQUESTED}" -eq 1 ]]; then
    result='stopped'
  elif [[ "${rc}" -eq 0 ]]; then
    result='success'
  else
    result='failed'
  fi
  write_state "${LAST_RUN_FILE}" "result=${result}" "exit=${rc}" "started=${started}" \
    "finished=${finished}" "errors=${ERROR_COUNT}" "notices=${NOTICE_COUNT}" "stats=${LAST_STATS}"

  summary="after $(format_duration "$((finished - started))"): ${ERROR_COUNT} error(s), ${NOTICE_COUNT} notice(s)${LAST_STATS:+. ${LAST_STATS}}"
  for line in "${ERROR_LINES[@]}" "${NOTICE_LINES[@]}"; do
    details+=$'\n'"${line}"
  done
  if [[ -n "${details}" ]]; then
    details=$'\n'"First ${SUMMARY_LINES} errors and notices (all lines: ~/.logs/YYYYMMDD-${LOG_SUFFIX}.log):${details}"
  fi

  case "${result}" in
  success)
    write_state "${LAST_SUCCESS_FILE}" "finished=${finished}"
    dnb_ui_success "Google Drive sync finished ${summary}${details}"
    ;;
  stopped)
    dnb_ui_warning "Google Drive sync stopped ${summary}${details}"
    ;;
  *)
    dnb_ui_error "Google Drive sync failed (rclone exit ${rc}) ${summary}. The next run tries again.${details}"
    ;;
  esac
}

run_sync() {
  local started
  local rc=0
  local level_opts=()
  local level_note=''

  ensure_state_dir
  exec 9>"${LOCK_FILE}"
  if ! flock -n 9; then
    report_running "$(state_value "${PID_FILE}" pid)"
    return 0
  fi
  started="$(date +%s)"
  write_state "${PID_FILE}" "pid=${$}" "started=${started}" "verbose=0"
  trap cleanup EXIT
  trap on_signal TERM INT HUP
  trap 'on_error "${LINENO}" "${?}"' ERR

  rc=0
  preflight || rc="${?}"
  if [[ "${rc}" -eq 2 ]]; then
    return 0
  elif [[ "${rc}" -ne 0 ]]; then
    return "${rc}"
  fi
  prepare_target

  # The first sync logs every file, so that it can be checked afterwards.
  if [[ "${VERBOSE}" -eq 1 || ! -f "${LAST_SUCCESS_FILE}" ]]; then
    VERBOSE_RCLONE=1
    level_opts=(-v)
    level_note=' (every file is logged)'
  fi
  write_state "${PID_FILE}" "pid=${$}" "started=${started}" "verbose=${VERBOSE_RCLONE}"
  rm -f -- "${PROGRESS_FILE}"

  dnb_ui_info "Google Drive sync started: ${REMOTE} to ${TARGET_DIR}${level_note}. rclone output: $(DNB_LOG_SUFFIX="${LOG_SUFFIX}" dnb_log_file)"

  rm -f -- "${FIFO}"
  mkfifo -m 0600 -- "${FIFO}"
  rclone sync "${level_opts[@]}" "${RCLONE_OPTS[@]}" -- "${REMOTE}" "${TARGET_DIR}" >"${FIFO}" 2>&1 9>&- &
  RCLONE_PID="${!}"
  stream_rclone_log <"${FIFO}"
  rc=0
  wait "${RCLONE_PID}" || rc="${?}"
  finish_run "${rc}" "${started}"
  return "${rc}"
}

start_background() {
  local pid
  local rc=0
  local args=(--run)
  local waited

  ensure_state_dir
  if pid="$(running_pid)"; then
    report_running "${pid}"
    return 0
  fi
  # Check in the foreground, so that problems show here and not only in the log.
  preflight || rc="${?}"
  if [[ "${rc}" -ne 0 ]]; then
    return 1
  fi
  if [[ "${VERBOSE}" -eq 1 ]]; then
    args+=(--verbose)
  fi
  # A new session without a terminal: closing the terminal does not stop it.
  DNB_LOG_CONSOLE=off setsid -f /bin/bash "${SCRIPT_PATH}" "${args[@]}" </dev/null >/dev/null 2>&1
  for ((waited = 0; waited < 30; waited++)); do
    if pid="$(running_pid)" && [[ -n "${pid}" ]]; then
      dnb_ui_success "Google Drive sync started in the background (PID ${pid}). Follow it with gdrive-sync --status, stop it with gdrive-sync --stop."
      return 0
    fi
    sleep 1
  done
  dnb_ui_error "The background sync did not start or ended at once. See gdrive-sync --status and ~/.logs."
  return 1
}

stop_sync() {
  local pid
  local cmdline
  local waited

  if ! pid="$(running_pid)"; then
    dnb_ui_info "No Google Drive sync is running."
    return 0
  fi
  if [[ ! "${pid}" =~ ^[0-9]+$ || ! -r "/proc/${pid}/cmdline" ]]; then
    dnb_ui_error "A sync holds the lock ${LOCK_FILE}, but its PID file is missing or stale. Find it with: pgrep -af gdrive-sync"
    return 1
  fi
  cmdline="$(tr '\0' ' ' <"/proc/${pid}/cmdline")"
  if [[ "${cmdline}" != *"${SCRIPT_PATH##*/}"* ]]; then
    dnb_ui_error "PID ${pid} is not a Google Drive sync (${cmdline}). Not stopped."
    return 1
  fi
  kill -TERM "${pid}"
  verbose "Sent TERM to PID ${pid}; waiting for rclone to stop"
  for ((waited = 0; waited < STOP_TIMEOUT; waited++)); do
    if ! running_pid >/dev/null; then
      dnb_ui_success "Google Drive sync stopped (PID ${pid})."
      return 0
    fi
    sleep 1
  done
  dnb_ui_error "The sync (PID ${pid}) did not stop within ${STOP_TIMEOUT} seconds."
  return 1
}

print_status() {
  local pid
  local value
  local result

  if pid="$(running_pid)"; then
    value="running (PID ${pid:-unknown}"
    if [[ -n "$(state_value "${PID_FILE}" started)" ]]; then
      value+=", since $(format_time "$(state_value "${PID_FILE}" started)")"
    fi
    if [[ "$(state_value "${PID_FILE}" verbose)" == '1' ]]; then
      value+=', every file logged'
    fi
    printf 'State:        %s)\n' "${value}"
    if [[ -f "${PROGRESS_FILE}" ]]; then
      printf 'Progress:     %s (%s)\n' "$(state_value "${PROGRESS_FILE}" stats)" \
        "$(format_time "$(state_value "${PROGRESS_FILE}" time)")"
    else
      printf 'Progress:     none yet (rclone lists Google Drive first; progress is logged every 10 minutes)\n'
    fi
  else
    printf 'State:        not running\n'
  fi

  result="$(state_value "${LAST_RUN_FILE}" result)"
  if [[ -n "${result}" ]]; then
    printf 'Last run:     %s, %s to %s, %s error(s), %s notice(s)\n' "${result}" \
      "$(format_time "$(state_value "${LAST_RUN_FILE}" started)")" \
      "$(format_time "$(state_value "${LAST_RUN_FILE}" finished)")" \
      "$(state_value "${LAST_RUN_FILE}" errors)" "$(state_value "${LAST_RUN_FILE}" notices)"
    value="$(state_value "${LAST_RUN_FILE}" stats)"
    if [[ -n "${value}" ]]; then
      printf 'Last stats:   %s\n' "${value}"
    fi
  else
    printf 'Last run:     none\n'
  fi
  if [[ -f "${LAST_SUCCESS_FILE}" ]]; then
    printf 'Last success: %s\n' "$(format_time "$(state_value "${LAST_SUCCESS_FILE}" finished)")"
  else
    printf 'Last success: never (the next sync logs every file)\n'
  fi
  printf 'Target:       %s\n' "${TARGET_DIR}"
  printf 'rclone log:   %s\n' "$(DNB_LOG_SUFFIX="${LOG_SUFFIX}" dnb_log_file)"
}

# Keep the same comparison settings as the sync. Reports use stdout, while
# rclone diagnostics remain on stderr. pipefail preserves a failed check.
compare_files() {
  local rc=0
  local level_opts=()

  preflight || return 1
  if [[ ! -d "${TARGET_DIR}" ]]; then
    dnb_ui_error "The local folder ${TARGET_DIR} is missing. Connect the expected drive or complete a sync first."
    usage >&2
    return 1
  fi
  check_target_mount || return 1
  if running_pid >/dev/null; then
    dnb_ui_warning "A sync is running. Files can change during this comparison; repeat it after the sync finishes."
  fi
  if [[ "${VERBOSE}" -eq 1 ]]; then
    level_opts=(-v)
  fi
  dnb_ui_subheading "Comparing ${REMOTE} with ${TARGET_DIR}. This can take time."
  rclone check "${level_opts[@]}" "${RCLONE_OPTS[@]}" --combined - -- "${REMOTE}" "${TARGET_DIR}" |
    awk -v show_diff="${ACTION}" '
      substr($0, 2, 1) == " " && substr($0, 1, 1) ~ /^[=+*!-]$/ {
        marker = substr($0, 1, 1)
        counts[marker]++
        if (show_diff == "diff" && marker != "=") print
      }
      END {
        printf "Matching (=):       %d\n", counts["="]
        printf "Only on Drive (+):  %d\n", counts["+"]
        printf "Only locally (-):   %d\n", counts["-"]
        printf "Different (*):      %d\n", counts["*"]
        printf "Check errors (!):   %d\n", counts["!"]
      }
    ' || rc="${?}"
  printf 'Comparison exit:    %s\n' "${rc}"
  if [[ "${rc}" -ne 0 ]]; then
    dnb_ui_warning "Comparison found differences or could not finish. Review the counts and rclone diagnostics; the report can be partial."
  fi
  return "${rc}"
}

# Use the run's time window to support existing state files and runs that
# cross midnight. Read compressed logs too, after normal log pruning.
read_run_diagnostics() {
  local cursor="${1}"
  local finished="${2}"
  local next_day
  local until
  local logfile

  while [[ "${cursor}" -le "${finished}" ]]; do
    next_day="$(date -d "$(date -d "@${cursor}" +%F) +1 day" +%s)"
    until=$((next_day - 1))
    if [[ "${finished}" -lt "${next_day}" ]]; then
      until="${finished}"
    fi
    DNB_LOG_SUFFIX="${LOG_SUFFIX}" __dnb_log_path logfile "${cursor}"
    if [[ ! -r "${logfile}" && -r "${logfile}.gz" ]]; then
      logfile+='.gz'
    fi
    if [[ ! -r "${logfile}" ]]; then
      dnb_ui_error "Cannot read ${logfile}. Diagnostics for the last run are incomplete; check retained logs and backups."
      return 1
    fi
    if ! {
      if [[ "${logfile}" == *.gz ]]; then
        gzip -cd -- "${logfile}"
      else
        cat -- "${logfile}"
      fi
    } | LC_ALL=C awk -v day="$(LC_ALL=C date -d "@${cursor}" +%b%d)" \
      -v first="$(date -d "@${cursor}" +%T)" -v last="$(date -d "@${until}" +%T)" \
      -v stats_pattern="${STATS_PATTERN}" '
        $1 == day && $2 >= first && $2 <= last && $4 == "[gdrive/sync]" {
          sub(/^[^]]*] /, "")
          if ($0 ~ /^(ERROR|CRITICAL|WARNING|WARN|NOTICE)[ :]/ && $0 !~ stats_pattern) print
        }
      '; then
      dnb_ui_error "Could not read diagnostics from ${logfile}. Check the logfile and its compression."
      return 1
    fi
    cursor="${next_day}"
  done
}

last_errors() {
  local record
  local started
  local finished
  local result

  if [[ ! -f "${LAST_RUN_FILE}" ]]; then
    printf 'Last run: none\n'
    return 0
  fi
  # Take one snapshot so that a completing sync cannot mix two runs.
  record="$(cat -- "${LAST_RUN_FILE}")"
  started="$(sed -n 's/^started=//p' <<<"${record}")"
  finished="$(sed -n 's/^finished=//p' <<<"${record}")"
  result="$(sed -n 's/^result=//p' <<<"${record}")"
  if [[ ! "${started}" =~ ^[0-9]+$ || ! "${finished}" =~ ^[0-9]+$ ]] || ((finished < started)); then
    dnb_ui_error "Invalid run times in ${LAST_RUN_FILE}. Restore the state file or check the daily logs directly."
    return 1
  fi
  printf 'Last run: %s, %s to %s\n' "${result}" "$(format_time "${started}")" "$(format_time "${finished}")"
  printf 'Count  Diagnostic message (including repeated attempts)\n'
  read_run_diagnostics "${started}" "${finished}" | LC_ALL=C sort | uniq -c |
    awk '{ print; seen = 1 } END { if (!seen) print "No diagnostic messages found in the available logs." }'
}

# The countdown is an estimate of rclone's next report, not a sync ETA.
# Poll each second, but print only changed snapshots and countdown minutes.
follow_status() {
  local previous_status=''
  local previous_countdown=''
  local status
  local countdown
  local started
  local reported
  local remaining

  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
  dnb_ui_subheading "Watching Google Drive sync. Press Ctrl+C to stop watching."
  while :; do
    status="$(print_status)"
    if [[ "${status}" != "${previous_status}" ]]; then
      printf '%s\n' "${status}"
      previous_status="${status}"
      previous_countdown=''
    fi

    countdown=''
    if running_pid >/dev/null && [[ "${STATS_INTERVAL}" -gt 60 ]]; then
      started="$(state_value "${PID_FILE}" started)"
      reported="$(state_value "${PROGRESS_FILE}" time)"
      # Ignore progress left by an earlier run, including during preflight.
      if [[ "${started}" =~ ^[0-9]+$ ]]; then
        if [[ ! "${reported}" =~ ^[0-9]+$ ]] || ((reported < started)); then
          reported="${started}"
        fi
        remaining=$((reported + STATS_INTERVAL - $(date +%s)))
        if [[ "${remaining}" -gt 0 ]]; then
          countdown="Next progress report expected in $(((remaining + 59) / 60)) minute(s)."
        else
          countdown='Waiting for the next progress report from rclone.'
        fi
      fi
    fi
    if [[ -n "${countdown}" && "${countdown}" != "${previous_countdown}" ]]; then
      dnb_ui_subheading "${countdown}"
    fi
    previous_countdown="${countdown}"
    sleep 1
  done
}

main() {
  parse_args "$@"
  case "${ACTION}" in
  run) run_sync ;;
  start) start_background ;;
  restart)
    stop_sync
    start_background
    ;;
  stop) stop_sync ;;
  check | diff) compare_files ;;
  last-errors) last_errors ;;
  status)
    if [[ "${FOLLOW}" -eq 1 ]]; then
      follow_status
    else
      print_status
    fi
    ;;
  *)
    dnb_ui_error "Unknown action: ${ACTION}"
    return 2
    ;;
  esac
}

main "$@"
