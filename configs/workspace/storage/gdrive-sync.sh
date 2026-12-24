#!/bin/bash
#
# gdrive-sync.sh - mirror Google Drive down to the Storage drive.
#
# Runs `rclone sync` from the read-only rclone remote `gdrive:` into the local
# mirror folder that dotfiles.storage.googleDriveMirror in configs/dotfiles.json
# names. The sync goes down only: files that are not on Google Drive are
# deleted from the local copy, and local changes are overwritten. See
# README.md in this folder.
#
# The cronjob (cron.yaml in this folder) runs `--run`. A lock makes sure that
# only one sync runs: every other start reports the running sync and exits 0.
#
# `--pull` (command gdrive-pull) syncs one folder or file of the mirror in the
# foreground, with its own lock. It does not change the state of the full sync.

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

# The GDRIVE_SYNC_* overrides exist for tests. Tests point DOTFILES_CONFIG
# (the same variable as scripts/dotfiles-config.sh) to their own configuration.
REMOTE="${GDRIVE_SYNC_REMOTE:-gdrive:}"
MOUNT_FSTYPE="${GDRIVE_SYNC_FSTYPE-ext4}"
STATE_DIR="${GDRIVE_SYNC_STATE_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}/gdrive-sync}"
CONFIG_FILE="${DOTFILES_CONFIG:-${REPO_ROOT}/configs/dotfiles.json}"
CONFIG_KEY='dotfiles.storage.googleDriveMirror'
# Set by load_config from CONFIG_KEY.mountPoint and CONFIG_KEY.localRoot.
MOUNT_POINT=''
TARGET_DIR=''

# rclone output goes to ~/.logs/YYYYMMDD-gdrive-sync.log; start, end, and
# summary go to the shared daily logfile.
LOG_SUFFIX='gdrive-sync'

LOCK_FILE="${STATE_DIR}/lock"
PID_FILE="${STATE_DIR}/pid"
PROGRESS_FILE="${STATE_DIR}/progress"
LAST_RUN_FILE="${STATE_DIR}/last-run"
LAST_SUCCESS_FILE="${STATE_DIR}/last-success"
FIFO="${STATE_DIR}/rclone.fifo"
# A pull has its own lock, so that it can run while the full sync runs.
PULL_LOCK_FILE="${STATE_DIR}/pull.lock"
PULL_STATE_FILE="${STATE_DIR}/pull"

# --log-format '' removes the rclone timestamp; dnb_log adds its own.
# Progress is logged every 10 minutes, also without --verbose.
STATS_INTERVAL=600
FOLLOW_INTERVAL=5
RCLONE_BASE_OPTS=(
  --fast-list
  --log-format ''
  --contimeout 60s --timeout 5m
  --retries 3 --low-level-retries 10
)
RCLONE_OPTS=(
  "${RCLONE_BASE_OPTS[@]}"
  --stats "${STATS_INTERVAL}s" --stats-one-line --stats-log-level NOTICE
)
# A pull shows its progress every second on a terminal status line, and
# logs it every minute.
PULL_STATUS_INTERVAL=1
PULL_STATS_INTERVAL=60
# Seconds for the reachability probe of the remote, and for --stop.
PROBE_TIMEOUT=120
STOP_TIMEOUT=120
# Number of error and notice lines that the summary repeats.
SUMMARY_LINES=20

STATS_PATTERN='^NOTICE: +[0-9.]+ [A-Za-z]+ / [0-9.]+ [A-Za-z]+, (-|[0-9]+%),'

ACTION=''
VERBOSE=0
FOLLOW=0
ACKNOWLEDGE_ABUSE=0
ABUSE_DETECTED=0
ACTIVE_ABUSE_ACKNOWLEDGEMENT=0
ABUSE_OPTS=()
ACKNOWLEDGED_ABUSE_FILES=()
# 1 when rclone logs every file: with --verbose, and until the first success.
VERBOSE_RCLONE=0
RCLONE_PID=''
STOP_REQUESTED=0
ERROR_COUNT=0
NOTICE_COUNT=0
ERROR_LINES=()
NOTICE_LINES=()
LAST_STATS=''
# --pull only.
PULL_PATH=''
PULL_PATH_SET=0
PULL_RELATIVE=''
PULL_LOGGED_AT=0
DRY_RUN=0
COPIED_COUNT=0
DELETED_COUNT=0

usage() {
  cat <<EOF
Usage: ${SCRIPT_PATH##*/} <action> [--follow] [--verbose]

Description:
  Mirror the read-only rclone remote ${REMOTE} into the local mirror folder
  (${CONFIG_KEY}.localRoot in configs/dotfiles.json).
  Configured acknowledgedAbuseFiles get separate acknowledged download
  attempts before the normal sync. Other flagged files remain blocked.
  The sync goes down only: it deletes local files that are not on Google
  Drive and overwrites local changes. Only one sync runs at a time; a start
  while a sync runs reports that sync and exits without an error.

Options:
  --pull         Sync one folder or file only (gdrive-pull). See --pull --help.
  --path <path>  With --pull, the folder or file to sync.
  --dry-run      With --pull, show what would change and change nothing.
  --run          Run the sync in this terminal and wait for its end (cronjob).
  --start        Start the sync in the background and return.
  --restart      Stop the running sync, then start it in the background.
  --stop         Stop the running sync.
  --status       Show the running sync, its progress, and the last result.
  --check        Compare Google Drive with the local folder and show counts.
  --diff         Compare and also list different, missing, or unreadable files.
  --last-errors  Show errors, warnings, and notices from the last completed run,
                 with a count for each repeated message.
  --follow       With --status, refresh every ${FOLLOW_INTERVAL} seconds until Ctrl+C,
                 including while idle. Show the next expected progress countdown.
  --drive-acknowledge-abuse  Allow downloads flagged by Google as malware or spam
                            for this run only. Use only for files you trust.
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

pull_usage() {
  cat <<EOF
Usage: gdrive-pull [<path>] [options]
       ${SCRIPT_PATH##*/} --pull [--path <path>] [options]

Description:
  Sync one folder or file from Google Drive down into the local mirror
  folder (${CONFIG_KEY}.localRoot in configs/dotfiles.json).
  Afterwards the local folder matches Google Drive: new and changed files
  are downloaded, and local files that are not on Google Drive are deleted.
  Nothing is uploaded.

  Without a path, the current folder is synced. It must be in the mirror.
  When the current folder is in the mirror, a relative path starts there.
  Anywhere else, a relative path starts at the mirror root. An absolute
  path must be in the mirror. The mirror root itself is refused: use
  gdrive-sync --start for the whole drive. A path that is not on Google
  Drive is refused, and nothing is deleted.

Options:
      --path <path>  Folder or file to sync (same as the <path> argument).
      --dry-run      Show what would change and change nothing.
      --drive-acknowledge-abuse  Allow flagged downloads for this pull only.
                                Use only for files you trust.
      --verbose      Show every rclone line here instead of the progress display.
  -h, --help         Show this help.

Examples:
  gdrive-pull                       (in <mirror>/Clients/APS: sync Clients/APS)
  gdrive-pull Projects              (in <mirror>/Clients/APS: sync Clients/APS/Projects)
  gdrive-pull Clients/APS           (outside the mirror: sync Clients/APS)
  gdrive-pull --dry-run --path Clients/APS/offer.pdf

Progress:
  In a terminal, a status line shows the transferred data, the speed, the
  time left, and the downloaded and deleted files. It is updated every
  second. The progress is also logged every ${PULL_STATS_INTERVAL} seconds.
  One pull runs at a time. A pull can run while the full sync runs.

Logs:
  rclone output    ~/.logs/YYYYMMDD-${LOG_SUFFIX}.log (every file)
  start and result ~/.logs/YYYYMMDD.log (slug ${DNB_LOG_SLUG})
EOF
}

set_pull_path() {
  if [[ "${PULL_PATH_SET}" -eq 1 ]]; then
    dnb_ui_error "Give only one path: ${PULL_PATH} and ${1}."
    pull_usage >&2
    exit 2
  fi
  PULL_PATH="${1}"
  PULL_PATH_SET=1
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
  local help=0
  local pull=0
  for arg in "$@"; do
    case "${arg}" in
    --help | -h) help=1 ;;
    --pull) pull=1 ;;
    *) ;; # The loop below checks all other arguments.
    esac
  done
  if [[ "${help}" -eq 1 ]]; then
    if [[ "${pull}" -eq 1 ]]; then
      pull_usage
    else
      usage
    fi
    exit 0
  fi
  if [[ "${#}" -eq 0 ]]; then
    usage
    exit 0
  fi
  while [[ "${#}" -gt 0 ]]; do
    case "${1}" in
    --run | --start | --restart | --stop | --status | --check | --diff | --last-errors | --pull) set_action "${1#--}" ;;
    --drive-acknowledge-abuse) ACKNOWLEDGE_ABUSE=1 ;;
    --verbose) VERBOSE=1 ;;
    --follow) FOLLOW=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --path)
      if [[ "${#}" -lt 2 || -z "${2}" ]]; then
        dnb_ui_error "--path needs a folder or file."
        pull_usage >&2
        exit 2
      fi
      set_pull_path "${2}"
      shift
      ;;
    -*)
      dnb_ui_error "Unknown option: ${1}"
      usage >&2
      exit 2
      ;;
    *) set_pull_path "${1}" ;;
    esac
    shift
  done
  if [[ "${ACTION}" != pull && ("${PULL_PATH_SET}" -eq 1 || "${DRY_RUN}" -eq 1) ]]; then
    dnb_ui_error "A path and --dry-run work only with --pull."
    usage >&2
    exit 2
  fi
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
  if [[ "${ACKNOWLEDGE_ABUSE}" -eq 1 ]]; then
    case "${ACTION}" in
    run | start | restart | pull)
      ABUSE_OPTS=(--drive-acknowledge-abuse)
      ;;
    *)
      dnb_ui_error "Use --drive-acknowledge-abuse with --run, --start, --restart, or --pull."
      usage >&2
      exit 2
      ;;
    esac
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

# Read one absolute path from CONFIG_KEY, without trailing slashes.
# jq, not scripts/dotfiles-config.sh: cron has no Node on its PATH.
config_path() {
  local key="${1}"
  local value
  if ! value="$(jq -er --arg key "${key}" '.dotfiles.storage.googleDriveMirror[$key] | strings' -- "${CONFIG_FILE}" 2>/dev/null)"; then
    dnb_ui_error "Set ${CONFIG_KEY}.${key} in ${CONFIG_FILE} (see docs/dotfiles-configuration.md)."
    return 1
  fi
  if [[ "${value}" != /* ]]; then
    dnb_ui_error "${CONFIG_KEY}.${key} in ${CONFIG_FILE} must be an absolute path: ${value}"
    return 1
  fi
  while [[ "${value}" == */ && "${value}" != / ]]; do
    value="${value%/}"
  done
  printf '%s\n' "${value}"
}

# Set MOUNT_POINT and TARGET_DIR from the central configuration.
load_config() {
  if ! command -v jq >/dev/null 2>&1; then
    dnb_ui_error "jq is not installed; it reads ${CONFIG_FILE}. Install it with: sudo apt install jq"
    return 1
  fi
  if [[ ! -r "${CONFIG_FILE}" ]]; then
    dnb_ui_error "Cannot read the configuration ${CONFIG_FILE}."
    return 1
  fi
  MOUNT_POINT="$(config_path mountPoint)" || return 1
  TARGET_DIR="$(config_path localRoot)" || return 1
  local paths
  local path
  if ! paths="$(jq -er '
    .dotfiles.storage.googleDriveMirror |
    (if has("acknowledgedAbuseFiles") then .acknowledgedAbuseFiles else [] end) |
    if type == "array" and all(.[]; type == "string") and (unique | length) == length
    then . else error("expected unique file paths") end | @json
  ' -- "${CONFIG_FILE}" 2>/dev/null)"; then
    dnb_ui_error "${CONFIG_KEY}.acknowledgedAbuseFiles must be an array of unique file paths."
    return 1
  fi
  ACKNOWLEDGED_ABUSE_FILES=()
  # Reject line breaks before reading the newline-separated paths.
  if ! jq -e 'all(.[]; test("[\u0000-\u001f\u007f]") | not)' <<<"${paths}" >/dev/null; then
    dnb_ui_error "Acknowledged file paths must not contain control characters."
    return 1
  fi
  while IFS= read -r path; do
    if [[ -z "${path}" || "${path}" == /* || "${path}" == */ || "${path}" == *//* || "/${path}/" == */./* || "/${path}/" == */../* ]]; then
      dnb_ui_error "Acknowledged file paths must be exact, non-empty paths below the mirror root, without . or .. components."
      return 1
    fi
    ACKNOWLEDGED_ABUSE_FILES+=("${path}")
  done < <(jq -r '.[]' <<<"${paths}")
  if [[ "${TARGET_DIR}" != "${MOUNT_POINT%/}/"?* ]]; then
    dnb_ui_error "${CONFIG_KEY}.localRoot (${TARGET_DIR}) must be below mountPoint (${MOUNT_POINT}) in ${CONFIG_FILE}."
    return 1
  fi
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

# Ignore stale push state after a crash; the lock and live command must agree.
push_running() {
  local pid
  local cmdline
  running_pid >/dev/null || return 1
  pid="$(state_value "${STATE_DIR}/push" pid)"
  [[ "${pid}" =~ ^[0-9]+$ && -r "/proc/${pid}/cmdline" ]] || return 1
  cmdline="$(tr '\0' ' ' <"/proc/${pid}/cmdline")"
  [[ "${cmdline}" == *gdrive-push.sh* ]]
}

report_running() {
  local pid="${1}"
  local started
  started="$(state_value "${PID_FILE}" started)"
  if push_running; then
    dnb_ui_info "A Google Drive push holds the sync lock. Wait for it to finish."
    return 0
  fi
  dnb_ui_info "A Google Drive sync is already running (PID ${pid:-unknown}${started:+, started $(format_time "${started}")}). Nothing started. See gdrive-sync --status, or use --restart."
}

# Checks before a sync. Returns 0 to sync, 1 on an error, and 2 to skip
# (rclone or the remote is missing, or the remote cannot be reached).
# With --no-probe, the caller checks that the remote answers.
preflight() {
  local result
  local remote_name="${REMOTE%%:*}"
  local probe=1
  if [[ "${1:-}" == --no-probe ]]; then
    probe=0
  fi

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
  if [[ "${probe}" -eq 0 ]]; then
    verbose "${MOUNT_POINT} is mounted"
    return 0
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

# Count a file line of a pull (rclone -v). A dry run prints the planned
# change to stdout as a result. Returns 1 for every other line.
count_pull_line() {
  local line="${1}"
  local path
  case "${line}" in
  *': Copied ('*)
    COPIED_COUNT=$((COPIED_COUNT + 1))
    ;;
  *': Deleted')
    DELETED_COUNT=$((DELETED_COUNT + 1))
    ;;
  'NOTICE: '*': Skipped copy as --dry-run is set'*)
    # The normal dry-run sync reports this same unchanged plan afterwards.
    if [[ "${ACTIVE_ABUSE_ACKNOWLEDGEMENT}" -eq 1 ]]; then
      return 0
    fi
    COPIED_COUNT=$((COPIED_COUNT + 1))
    path="${line#NOTICE: }"
    printf 'download  %s\n' "${path%: Skipped copy as --dry-run is set*}"
    ;;
  'NOTICE: '*': Skipped delete as --dry-run is set'*)
    DELETED_COUNT=$((DELETED_COUNT + 1))
    path="${line#NOTICE: }"
    printf 'delete    %s\n' "${path%: Skipped delete as --dry-run is set*}"
    ;;
  'NOTICE: '*': Skipped '*' as --dry-run is set'* | 'NOTICE: ')
    # Other planned changes (folder times) and the start of the final stats.
    ;;
  *) return 1 ;;
  esac
}

# Show a progress line of a pull (rclone --stats-one-line) on the terminal
# status line. Log it every PULL_STATS_INTERVAL seconds, so that the log has
# a record also without a terminal.
show_pull_progress() {
  local line="${1}"
  local now
  LAST_STATS="${line#NOTICE: }"
  LAST_STATS="${LAST_STATS#"${LAST_STATS%%[![:space:]]*}"}"
  # The path comes last: the facade cuts the line to the terminal width.
  dnb_ui_status "${LAST_STATS} | ${COPIED_COUNT} downloaded, ${DELETED_COUNT} deleted | ${PULL_RELATIVE//[[:cntrl:]]/?}"
  printf -v now '%(%s)T' -1
  if ((now - PULL_LOGGED_AT >= PULL_STATS_INTERVAL)); then
    PULL_LOGGED_AT="${now}"
    DNB_LOG_SUFFIX="${LOG_SUFFIX}" DNB_LOG_CONSOLE=off dnb_log info "${line}"
  fi
}

# Warn once per invocation, including when rclone repeats the same error.
report_abuse_block() {
  local message
  if [[ "${ABUSE_DETECTED}" -eq 1 ]]; then
    return 0
  fi
  ABUSE_DETECTED=1
  if [[ "${ACKNOWLEDGE_ABUSE}" -eq 1 || "${ACTIVE_ABUSE_ACKNOWLEDGEMENT}" -eq 1 ]]; then
    message='Google still refuses a flagged file despite --drive-acknowledge-abuse. Check file ownership and download permissions in Google Drive; acknowledgement cannot override every restriction.'
  else
    message='Google blocked a file as malware or spam. Review the file before downloading it. For a trusted file, use gdrive-pull --path <mirror-relative-path> --drive-acknowledge-abuse; for the whole mirror, use gdrive-sync --restart --drive-acknowledge-abuse. This option applies to that run only.'
  fi
  dnb_ui_status --clear
  dnb_ui_warning "${message} See the rclone log for the affected paths; gdrive-sync --last-errors shows the last completed full run."
  if command -v notify-send >/dev/null 2>&1; then
    timeout 5s notify-send --app-name='Google Drive sync' --urgency=critical \
      'Google Drive blocked a download' "${message}" ||
      dnb_log warn 'Could not send the blocked-download desktop notification; see the sync log.'
  fi
}

# Copy only configured, acknowledged files before the ordinary sync. Never
# apply acknowledgement to a directory or expand paths as filter patterns.
# A pull limits the list to the selected file or folder.
sync_acknowledged_files() {
  local scope="${1:-}"
  local root
  local destination
  local stats_interval="${2:-${STATS_INTERVAL}}"
  local path
  local remote
  local type
  local rc=0
  local result=0
  local options=("${RCLONE_BASE_OPTS[@]}"
    --stats "${stats_interval}s" --stats-one-line --stats-log-level NOTICE)

  if [[ "${ACKNOWLEDGE_ABUSE}" -eq 1 ]]; then
    return 0
  fi
  if [[ "${VERBOSE_RCLONE}" -eq 1 || "${ACTION}" == pull ]]; then
    options+=(-v)
  fi
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    options+=(--dry-run)
  fi
  root="$(realpath -m -- "${TARGET_DIR}")"
  for path in "${ACKNOWLEDGED_ABUSE_FILES[@]}"; do
    if [[ -n "${scope}" && "${path}" != "${scope}" && "${path}" != "${scope}/"* ]]; then
      continue
    fi
    destination="$(realpath -m -- "${TARGET_DIR}/${path}")"
    if [[ "${destination}" != "${root}/"?* ]]; then
      dnb_ui_error "Cannot acknowledge ${path}: its local path resolves outside the mirror."
      result=1
      continue
    fi
    remote="$(remote_path "${path}")"
    type=''
    if ! type="$(remote_type "${remote}")" || [[ "${type}" != file ]]; then
      dnb_ui_error "Cannot acknowledge ${path}: the remote path must be an accessible file. Update ${CONFIG_KEY}.acknowledgedAbuseFiles if it was moved or removed."
      result=1
      continue
    fi
    dnb_ui_info "Attempting configured acknowledged file: ${path}"
    ACTIVE_ABUSE_ACKNOWLEDGEMENT=1
    rclone copyto "${options[@]}" --drive-acknowledge-abuse -- "${remote}" "${TARGET_DIR}/${path}" >"${FIFO}" 2>&1 8>&- 9>&- &
    RCLONE_PID="${!}"
    stream_rclone_log <"${FIFO}"
    rc=0
    wait "${RCLONE_PID}" || rc="${?}"
    ACTIVE_ABUSE_ACKNOWLEDGEMENT=0
    if [[ "${rc}" -ne 0 ]]; then
      result="${rc}"
    fi
    if [[ "${STOP_REQUESTED}" -eq 1 ]]; then
      return 143
    fi
  done
  return "${result}"
}

# Write one rclone line to the rclone logfile. Errors are also shown here;
# with --verbose, all lines are.
log_rclone_line() {
  local line="${1}"
  local level='info'
  local console='off'

  # File names on Google Drive can hold control characters. Replace them
  # (but not tabs, which the rclone stats use), so that no line can send
  # escape sequences to the terminal or the logfile.
  line="${line//[$'\x01'-$'\x08'$'\x0b'-$'\x1f'$'\x7f']/?}"

  if [[ "${line}" == *cannotDownloadAbusiveFile* ]]; then
    report_abuse_block
  fi

  if [[ "${VERBOSE}" -eq 1 ]]; then
    console='on'
  fi
  if [[ "${ACTION}" == pull ]]; then
    if [[ "${line}" =~ ${STATS_PATTERN} ]]; then
      show_pull_progress "${line}"
      return 0
    fi
    # Remove the status line before a line that goes to the terminal.
    if [[ "${console}" == on || "${line}" == ERROR* || "${line}" == CRITICAL* ]]; then
      dnb_ui_status --clear
    fi
    if count_pull_line "${line}"; then
      DNB_LOG_SUFFIX="${LOG_SUFFIX}" DNB_LOG_CONSOLE="${console}" dnb_log "${level}" "${line}"
      return 0
    fi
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
  if [[ "$(state_value "${PULL_STATE_FILE}" pid)" == "${$}" ]]; then
    rm -f -- "${PULL_STATE_FILE}"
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
    "finished=${finished}" "errors=${ERROR_COUNT}" "notices=${NOTICE_COUNT}" "stats=${LAST_STATS}" "abuse_blocked=${ABUSE_DETECTED}"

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
  sync_acknowledged_files || rc="${?}"
  if [[ "${STOP_REQUESTED}" -eq 0 ]]; then
    rclone sync "${level_opts[@]}" "${RCLONE_OPTS[@]}" "${ABUSE_OPTS[@]}" -- "${REMOTE}" "${TARGET_DIR}" >"${FIFO}" 2>&1 9>&- &
    RCLONE_PID="${!}"
    stream_rclone_log <"${FIFO}"
    wait "${RCLONE_PID}" || rc="${?}"
  fi
  finish_run "${rc}" "${started}"
  return "${rc}"
}

# Print the local path that the pull syncs, from PULL_PATH and the current
# folder. Paths outside the mirror, and the mirror root, are refused.
resolve_pull_target() {
  local root_advice="${1:-Use gdrive-sync --start for a full sync.}"
  local reject_links="${2:-0}"
  local root
  local cwd
  local candidate
  local inside=0

  root="$(realpath -m -- "${TARGET_DIR}")"
  cwd="$(pwd -P)"
  if [[ "${cwd}" == "${root}" || "${cwd}" == "${root}/"* ]]; then
    inside=1
  fi
  if [[ "${PULL_PATH_SET}" -eq 0 ]]; then
    if [[ "${inside}" -eq 0 ]]; then
      dnb_ui_error "The current folder ${cwd} is not in the Google Drive mirror ${root}. Change to a folder there, or give a path."
      pull_usage >&2
      return 2
    fi
    candidate="${cwd}"
  elif [[ "${PULL_PATH}" == /* ]]; then
    candidate="${PULL_PATH}"
  elif [[ "${inside}" -eq 1 ]]; then
    candidate="${cwd}/${PULL_PATH}"
  else
    candidate="${root}/${PULL_PATH}"
  fi
  if [[ "${reject_links}" -eq 1 && "$(realpath -ms -- "${candidate}")" != "$(realpath -m -- "${candidate}")" ]]; then
    dnb_ui_error "The selected path contains a symbolic link. Select its real path inside the mirror."
    return 1
  fi
  candidate="$(realpath -m -- "${candidate}")"
  if [[ "${candidate}" == "${root}" ]]; then
    dnb_ui_error "${candidate} is the whole Google Drive mirror. ${root_advice}"
    return 1
  fi
  if [[ "${candidate}" != "${root}/"* ]]; then
    dnb_ui_error "${candidate} is not in the Google Drive mirror ${root}."
    return 1
  fi
  printf '%s\n' "${candidate}"
}

# Print REMOTE joined with a path below the mirror root.
remote_path() {
  if [[ "${REMOTE}" == *: ]]; then
    printf '%s%s\n' "${REMOTE}" "${1}"
  else
    printf '%s/%s\n' "${REMOTE%/}" "${1}"
  fi
}

# Print "dir" or "file" for a path on the remote. Returns 1 when it is not
# there, and 2 when the remote cannot be reached.
remote_type() {
  local remote="${1}"
  local output
  local rc=0
  output="$(timeout "${PROBE_TIMEOUT}" rclone lsjson --stat -- "${remote}" 2>&1)" || rc="${?}"
  case "${rc}" in
  0) ;;
  3 | 4) return 1 ;;
  *)
    dnb_ui_error "Cannot reach ${remote}: ${output##*$'\n'}"
    return 2
    ;;
  esac
  if [[ "${output}" =~ \"IsDir\":[[:space:]]*true ]]; then
    printf 'dir\n'
  else
    printf 'file\n'
  fi
}

# Print the summary of a pull. Does not change the state of the full sync.
finish_pull() {
  local rc="${1}"
  local started="${2}"
  local relative="${3}"
  local summary
  local details=''
  local line

  summary="in $(format_duration "$(($(date +%s) - started))"): ${COPIED_COUNT} file(s) downloaded, ${DELETED_COUNT} deleted, ${ERROR_COUNT} error(s), ${NOTICE_COUNT} notice(s)"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    summary="in $(format_duration "$(($(date +%s) - started))"): ${COPIED_COUNT} file(s) to download, ${DELETED_COUNT} to delete, ${ERROR_COUNT} error(s), ${NOTICE_COUNT} notice(s). Nothing changed"
  fi
  for line in "${ERROR_LINES[@]}" "${NOTICE_LINES[@]}"; do
    details+=$'\n'"${line}"
  done
  if [[ -n "${details}" ]]; then
    details=$'\n'"First ${SUMMARY_LINES} errors and notices (all lines: $(DNB_LOG_SUFFIX="${LOG_SUFFIX}" dnb_log_file)):${details}"
  fi

  if [[ "${STOP_REQUESTED}" -eq 1 ]]; then
    dnb_ui_warning "Pull of ${relative} stopped ${summary}. Run it again to finish.${details}"
  elif [[ "${rc}" -eq 0 ]]; then
    dnb_ui_success "Pull of ${relative} finished ${summary}.${details}"
  else
    dnb_ui_error "Pull of ${relative} failed (rclone exit ${rc}) ${summary}.${details}"
  fi
}

# Sync one folder or file of the mirror in the foreground.
run_pull() {
  local local_path
  local relative
  local remote
  local type
  local destination
  local started
  local pid
  local rc=0
  local rclone_opts=(-v "${RCLONE_BASE_OPTS[@]}")
  local stats_interval="${PULL_STATS_INTERVAL}"
  local mode_note=''

  local_path="$(resolve_pull_target)" || return "${?}"
  relative="${local_path#"$(realpath -m -- "${TARGET_DIR}")/"}"
  PULL_RELATIVE="${relative}"
  remote="$(remote_path "${relative}")"

  ensure_state_dir
  exec 8>"${PULL_LOCK_FILE}"
  if ! flock -n 8; then
    dnb_ui_error "Another pull runs (PID $(state_value "${PULL_STATE_FILE}" pid), $(state_value "${PULL_STATE_FILE}" path)). Wait for its end and try again."
    return 1
  fi
  started="$(date +%s)"
  write_state "${PULL_STATE_FILE}" "pid=${$}" "started=${started}" "path=${relative}"
  # Own FIFO: cleanup removes FIFO, and the full sync can run at the same time.
  FIFO="${STATE_DIR}/pull-${$}.fifo"
  trap cleanup EXIT
  trap on_signal TERM INT HUP

  rc=0
  preflight --no-probe || rc="${?}"
  if [[ "${rc}" -ne 0 ]]; then
    return 1
  fi
  prepare_target
  if pid="$(running_pid)"; then
    dnb_ui_warning "The full Google Drive sync runs too (PID ${pid:-unknown}). Both write into the mirror; the next full sync corrects any file that it changes in between."
  fi

  rc=0
  type="$(remote_type "${remote}")" || rc="${?}"
  if [[ "${rc}" -eq 1 ]]; then
    dnb_ui_error "${relative} is not on Google Drive (${remote}). Nothing changed. To remove it locally, pull its parent folder."
    return 1
  elif [[ "${rc}" -ne 0 ]]; then
    return 1
  fi
  # A file source syncs only that file into its folder; the other files of
  # the folder are not touched.
  destination="${local_path}"
  if [[ "${type}" == file ]]; then
    destination="${local_path%/*}"
  fi

  if [[ "${DRY_RUN}" -eq 1 ]]; then
    rclone_opts+=(--dry-run)
    mode_note=' (dry run: changes nothing)'
  fi
  # On a terminal, a status line shows the progress every second. rclone's
  # own --progress display is not used: with its log in a file, it draws
  # empty lines (rclone 1.69). --verbose and --dry-run print lines instead.
  if [[ "${VERBOSE}" -eq 0 && "${DRY_RUN}" -eq 0 && -t 2 ]] && [[ "$(dnb_ui_mode)" == auto ]]; then
    stats_interval="${PULL_STATUS_INTERVAL}"
  fi
  rclone_opts+=(--stats "${stats_interval}s" --stats-one-line --stats-log-level NOTICE)

  dnb_ui_info "Pull started: ${remote} to ${destination}${mode_note}. rclone output: $(DNB_LOG_SUFFIX="${LOG_SUFFIX}" dnb_log_file)"

  rm -f -- "${FIFO}"
  mkfifo -m 0600 -- "${FIFO}"
  sync_acknowledged_files "${relative}" "${stats_interval}" || rc="${?}"
  if [[ "${STOP_REQUESTED}" -eq 0 ]]; then
    rclone sync "${rclone_opts[@]}" "${ABUSE_OPTS[@]}" -- "${remote}" "${destination}" >"${FIFO}" 2>&1 8>&- 9>&- &
    RCLONE_PID="${!}"
    stream_rclone_log <"${FIFO}"
    wait "${RCLONE_PID}" || rc="${?}"
  fi
  dnb_ui_status --clear
  finish_pull "${rc}" "${started}" "${relative}"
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
  if [[ "${ACKNOWLEDGE_ABUSE}" -eq 1 ]]; then
    args+=(--drive-acknowledge-abuse)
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

  if push_running; then
    dnb_ui_error "A Google Drive push is running. Stop it with Ctrl+C in its terminal."
    return 1
  fi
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

  if push_running; then
    printf 'State:        push running (PID %s, %s)\n' "$(state_value "${STATE_DIR}/push" pid)" "$(state_value "${STATE_DIR}/push" path)"
  elif pid="$(running_pid)"; then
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
    if [[ "$(state_value "${LAST_RUN_FILE}" abuse_blocked)" == 1 ]]; then
      printf 'Blocked:      Google refused flagged files. Review gdrive-sync --last-errors before retrying trusted files with --drive-acknowledge-abuse.\n'
    fi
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
  if [[ -f "${PULL_LOCK_FILE}" ]] && ! flock -n "${PULL_LOCK_FILE}" true && ! push_running; then
    printf 'Pull:         running (PID %s, %s, since %s)\n' "$(state_value "${PULL_STATE_FILE}" pid)" \
      "$(state_value "${PULL_STATE_FILE}" path)" "$(format_time "$(state_value "${PULL_STATE_FILE}" started)")"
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

# Refresh even when the saved state is unchanged or no sync is running.
# The countdown estimates when rclone will write its next progress report.
follow_status() {
  local started
  local reported
  local remaining
  local countdown

  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
  dnb_ui_subheading "Watching Google Drive sync. Press Ctrl+C to stop watching."
  while :; do
    printf '\nUpdated:      %s\n' "$(date '+%F %T')"
    print_status

    if running_pid >/dev/null && ! push_running && [[ "${STATS_INTERVAL}" -gt 60 ]]; then
      started="$(state_value "${PID_FILE}" started)"
      reported="$(state_value "${PROGRESS_FILE}" time)"
      # Ignore progress left by an earlier run, including during preflight.
      if [[ "${started}" =~ ^[0-9]+$ ]]; then
        if [[ ! "${reported}" =~ ^[0-9]+$ ]] || ((reported < started)); then
          reported="${started}"
        fi
        remaining=$((reported + STATS_INTERVAL - $(date +%s)))
        if [[ "${remaining}" -gt 0 ]]; then
          printf -v countdown 'Next progress report expected in %dm %02ds.' \
            "$((remaining / 60))" "$((remaining % 60))"
        else
          countdown='Waiting for the next progress report from rclone.'
        fi
        dnb_ui_subheading "${countdown}"
      fi
    fi
    sleep "${FOLLOW_INTERVAL}"
  done
}

main() {
  parse_args "$@"
  load_config || return 1
  case "${ACTION}" in
  run) run_sync ;;
  pull) run_pull ;;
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

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
