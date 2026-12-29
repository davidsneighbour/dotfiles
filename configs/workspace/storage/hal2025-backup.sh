#!/bin/bash
#
# hal2025-backup.sh - copy the service data of hal2025 to the Storage drive.
#
# Runs on Anansi and pulls over SSH, so hal2025 needs no access to Anansi. One
# dated folder per day contains:
#   services.tar.gz   Uptime Kuma and OwnTracks, copied while they are stopped
#   paperless-*.zip   the newest recovery bundle that Paperless made itself
# See README.md in this folder.
#
# hal2025-backup.timer runs this script. A run that finds today's backup does
# nothing, so the timer can retry often.

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." >/dev/null && pwd)"

# shellcheck source=bashrc/lib/00-core/dnb-core-colors.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-colors.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-ui.bash"
# check_mount_responds
# shellcheck source=tools/system-checkup/lib.sh
source "${REPO_ROOT}/tools/system-checkup/lib.sh"
export DNB_LOG_SLUG='hal2025/backup'

# The HAL2025_BACKUP_* overrides exist for tests.
MOUNT="${HAL2025_BACKUP_MOUNT:-/mnt/storage}"
DEST="${HAL2025_BACKUP_DEST:-${MOUNT}/Backup/Docker/HAL2025/daily}"
TODAY="${HAL2025_BACKUP_TODAY:-$(date +%F)}"
REMOTE='hal2025'
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

KEEP_DAYS=14
KEEP_MONTHS=6
# Paperless makes a bundle every two hours. An older one shows a problem there.
PAPERLESS_MAX_AGE_HOURS=24

VERBOSE=0
FORCE=0
SHOW_STATUS=0

usage() {
  cat >&2 <<EOF
Usage: ${BASH_SOURCE[0]##*/} [--force] [--status] [--verbose] [--help]

Copy the data of Uptime Kuma, OwnTracks, and Paperless from ${REMOTE} to
${DEST}, one dated folder per day.

Options:
  --force    Make today's backup again, even when it exists.
  --status   Print the date of the newest complete backup and exit.
  --verbose  Show each step.
  --help     Show this help.
EOF
}

parse_args() {
  while [[ "${#}" -gt 0 ]]; do
    case "${1}" in
      --force) FORCE=1 ;;
      --status) SHOW_STATUS=1 ;;
      --verbose) VERBOSE=1 ;;
      --help | -h)
        usage
        exit 0
        ;;
      *)
        dnb_ui_error "Unknown option: ${1}"
        usage
        exit 2
        ;;
    esac
    shift
  done
}

verbose() {
  if [[ "${VERBOSE}" -eq 1 ]]; then
    dnb_ui_info "$*"
  fi
}

# Print the dates of the complete backups, newest first.
list_backups() {
  [[ -d "${DEST}" ]] || return 0
  find "${DEST}" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' |
    { grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' || [[ "${?}" -eq 1 ]]; } | sort -r
}

# Read dates (newest first) on stdin; print the dates to delete. Keep the
# newest KEEP_DAYS backups, and the newest KEEP_MONTHS from a first of a month.
retention_drop_list() {
  local day
  local days=0
  local months=0
  while IFS= read -r day; do
    if [[ "${day}" == *-01 && "${months}" -lt "${KEEP_MONTHS}" ]]; then
      months=$((months + 1))
      days=$((days + 1))
      continue
    fi
    days=$((days + 1))
    if [[ "${days}" -gt "${KEEP_DAYS}" ]]; then
      printf '%s\n' "${day}"
    fi
  done
}

prune() {
  local day
  local drop_list
  drop_list="$(list_backups | retention_drop_list)"
  while IFS= read -r day; do
    [[ -n "${day}" ]] || continue
    rm -rf -- "${DEST:?}/${day:?}"
    verbose "Removed the old backup ${day}"
  done <<<"${drop_list}"
}

# Write a tar.gz of the service data to stdout. The archive is made in a
# temporary file on hal2025, so the services stop only for the local copy and
# start again even when the connection fails.
fetch_services() {
  ssh "${SSH_OPTS[@]}" "${REMOTE}" 'bash -s' <<'REMOTE_SCRIPT'
set -euo pipefail
umask 077
cd "${HOME}/.dotfiles/containers/hal2025"
archive="$(mktemp)"
stopped=()
start_services() {
  if [[ "${#stopped[@]}" -gt 0 ]]; then
    docker start "${stopped[@]}" >/dev/null
    stopped=()
  fi
}
finish() {
  start_services
  rm -f -- "${archive}"
}
trap finish EXIT
trap 'exit 1' HUP INT TERM PIPE
for name in uptimekuma-uptime-kuma-1 owntracks-recorder; do
  if [[ "$(docker inspect --format '{{.State.Running}}' "${name}")" == true ]]; then
    stopped+=("${name}")
  fi
done
if [[ "${#stopped[@]}" -gt 0 ]]; then
  docker stop "${stopped[@]}" >/dev/null
fi
tar --create --gzip --file "${archive}" uptimekuma owntrack
start_services
cat -- "${archive}"
REMOTE_SCRIPT
}

# Print the path of the newest Paperless bundle that is recent enough.
newest_paperless() {
  # The age limit is a local setting, so it expands here on purpose.
  # shellcheck disable=SC2029
  ssh "${SSH_OPTS[@]}" "${REMOTE}" \
    "find ~/.dotfiles/containers/hal2025/paperless/backups -maxdepth 1 -type f -name 'paperless-*.zip' -mmin -$((PAPERLESS_MAX_AGE_HOURS * 60)) | sort | tail -n 1"
}

verify_services() {
  local listing
  listing="$(tar --list --gzip --file "${1}")" || return 1
  grep -qx 'uptimekuma/data/kuma.db' <<<"${listing}" && grep -q '^owntrack/store/rec/' <<<"${listing}"
}

verify_paperless() {
  local listing
  unzip -tq "${1}" >/dev/null || return 1
  listing="$(unzip -Z1 "${1}")" || return 1
  grep -qx 'documents.zip' <<<"${listing}"
}

make_backup() {
  local partial="${DEST}/.${TODAY}.partial"
  local bundle

  rm -rf -- "${partial:?}"
  mkdir -p -- "${partial}" || return 1

  verbose 'Copying Uptime Kuma and OwnTracks'
  if ! fetch_services >"${partial}/services.tar.gz" || ! verify_services "${partial}/services.tar.gz"; then
    dnb_ui_error 'The copy of Uptime Kuma and OwnTracks failed or is not complete.'
    return 1
  fi

  bundle="$(newest_paperless)" || return 1
  if [[ -z "${bundle}" ]]; then
    dnb_ui_error "Paperless has no bundle from the last ${PAPERLESS_MAX_AGE_HOURS} hours on ${REMOTE}."
    return 1
  fi
  verbose "Copying ${bundle##*/}"
  if ! scp -q "${SSH_OPTS[@]}" "${REMOTE}:${bundle}" "${partial}/" || ! verify_paperless "${partial}/${bundle##*/}"; then
    dnb_ui_error 'The copy of the Paperless bundle failed or is not complete.'
    return 1
  fi

  rm -rf -- "${DEST:?}/${TODAY:?}" || return 1
  mv -- "${partial}" "${DEST}/${TODAY}"
}

notify_failure() {
  if command -v notify-send >/dev/null 2>&1; then
    if ! notify-send --app-name='HAL2025 backup' 'HAL2025 backup failed' "${1}"; then
      dnb_log warn 'notify-send failed'
    fi
  fi
}

main() {
  local result
  parse_args "$@"
  umask 077

  if [[ "${SHOW_STATUS}" -eq 1 ]]; then
    result="$(list_backups)"
    printf '%s\n' "${result%%$'\n'*}"
    return 0
  fi

  if ! result="$(check_mount_responds "${MOUNT}" ext4)"; then
    dnb_ui_error "${result}. No backup made."
    notify_failure "${result}."
    return 1
  fi
  mkdir -p -- "${DEST}"
  exec 9>"${DEST}/.lock"
  if ! flock -n 9; then
    dnb_ui_info 'Another backup is running. Nothing to do.'
    return 0
  fi
  if [[ "${FORCE}" -eq 0 && -d "${DEST}/${TODAY}" ]]; then
    verbose "The backup of ${TODAY} exists. Nothing to do."
    return 0
  fi

  # No network, a stopped Pi, or a locked vault (it holds the SSH key) is not
  # an error of this job. The system checkup reports a backup that is too old.
  if ! ssh "${SSH_OPTS[@]}" "${REMOTE}" true 2>/dev/null; then
    dnb_ui_warning "Cannot sign in to ${REMOTE}. The next run tries again."
    return 0
  fi

  if ! make_backup; then
    notify_failure "No backup for ${TODAY}. See ~/.logs."
    return 1
  fi
  prune
  dnb_ui_success "Backup of ${REMOTE} for ${TODAY} is complete and verified."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
