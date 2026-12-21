#!/bin/bash
#
# vault-backup.sh - back up the encrypted Cryptomator vault.
#
# Takes a consistent copy of the encrypted vault folder (never the decrypted
# mount), archives it as one dated tar file per day, and copies that file to
# every destination: the Storage drive and Google Drive (mounted folders) and
# Dropbox (rclone remote). Each copy is verified before it counts, and old archives are
# then pruned per destination. See README.md in this folder.
#
# vault-backup.timer runs this script. A run that finds today's archive
# verified at every destination does nothing, so the timer can retry often.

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
export DNB_LOG_SLUG='vault/backup'

# The VAULT_BACKUP_* overrides exist for tests.
SOURCE_DIR="${VAULT_BACKUP_SOURCE:-${HOME}/.protected/protected}"
STATE_DIR="${VAULT_BACKUP_STATE_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}/vault-backup}"
# Mounted file destinations, one per line:
#   name|mount point|file system type|folder below the mount point
# A copy happens only when the mount point is mounted with that type and
# answers a listing, so a missing mount never fills the folder below it.
FILE_DESTINATIONS="${VAULT_BACKUP_FILE_DESTS:-storage|/mnt/storage|ext4|Backup/Vault
gdrive|${HOME}/GoogleDrive/pkollitsch|fuse.google-drive-ocamlfuse|Backup/Vault}"
# rclone destinations: name=remote:path, separated by spaces.
REMOTES="${VAULT_BACKUP_REMOTES-dropbox=vault-dropbox:Backup/Vault}"
TODAY="${VAULT_BACKUP_TODAY:-$(date +%F)}"

# Retention windows include today and the current calendar month.
KEEP_DAYS=7
KEEP_WEEKS=4
KEEP_MONTHS=6

# Bounds for one rclone transfer, for one destination in total, and for one
# small file operation on a mounted folder (a hung FUSE mount blocks forever).
RCLONE_OPTS=(--quiet --contimeout 30s --timeout 2m --retries 3 --low-level-retries 10 --stats 0)
DESTINATION_TIMEOUT='3h'
FILE_OP_TIMEOUT='5m'

ARCHIVE_PATTERN='^vault-[0-9]{4}-[0-9]{2}-[0-9]{2}(_keep)?\.tar$'
STAGING_DIR="${STATE_DIR}/staging"
WORK_DIR="${STATE_DIR}/work"
STATUS_DIR="${STATE_DIR}/status"

VERBOSE=0
FORCE=0
SHOW_STATUS=0

usage() {
  cat >&2 <<EOF
Usage: ${BASH_SOURCE[0]##*/} [--force] [--status] [--verbose] [--help]

Back up the encrypted Cryptomator vault ${SOURCE_DIR/#"${HOME}"/\~}
as one dated tar file per day to mounted folders and rclone remotes.

Options:
  --force    Build and upload today's archive again, even when it is verified
             at every destination.
  --status   Print the last verified archive of each destination and exit.
  --verbose  Show each step.
  --help     Show this help.

Destinations:
$(for name in $(file_names); do printf '  %-10s %s\n' "${name}" "$(file_dir "${name}")"; done)
$(for entry in ${REMOTES}; do printf '  %-10s %s\n' "${entry%%=*}" "${entry#*=}"; done)

State, staging copy, and status files: ${STATE_DIR/#"${HOME}"/\~}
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

# Print field INDEX (0 to 3) of the file destination NAME.
file_field() {
  local name="${1}"
  local index="${2}"
  local line
  local fields
  while IFS= read -r line; do
    [[ -n "${line}" ]] || continue
    IFS='|' read -r -a fields <<<"${line}"
    if [[ "${fields[0]}" == "${name}" ]]; then
      printf '%s\n' "${fields[${index}]}"
      return 0
    fi
  done <<<"${FILE_DESTINATIONS}"
  return 1
}

file_names() {
  local line
  while IFS= read -r line; do
    if [[ -n "${line}" ]]; then
      printf '%s\n' "${line%%|*}"
    fi
  done <<<"${FILE_DESTINATIONS}"
}

is_file_destination() {
  file_field "${1}" 0 >/dev/null
}

file_dir() {
  printf '%s/%s\n' "$(file_field "${1}" 1)" "$(file_field "${1}" 3)"
}

# All destination names: mounted folders first, then rclone remotes.
destinations() {
  local entry
  file_names
  for entry in ${REMOTES}; do
    printf '%s\n' "${entry%%=*}"
  done
}

remote_path() {
  local name="${1}"
  local entry
  for entry in ${REMOTES}; do
    if [[ "${entry%%=*}" == "${name}" ]]; then
      printf '%s\n' "${entry#*=}"
      return 0
    fi
  done
  return 1
}

# The archive name that DESTINATION last verified, or nothing.
verified_archive() {
  local file="${STATUS_DIR}/${1}"
  if [[ -f "${file}" ]]; then
    sed -n 's/^archive=//p' "${file}"
  fi
}

record_success() {
  local name="${1}"
  local archive="${2}"
  local tmp="${STATUS_DIR}/.${name}.tmp"
  printf 'archive=%s\nverified=%s\n' "${archive}" "$(date +%s)" >"${tmp}"
  mv -f -- "${tmp}" "${STATUS_DIR}/${name}"
}

print_status() {
  local name
  local archive
  local verified
  for name in $(destinations); do
    archive="$(verified_archive "${name}")"
    verified=''
    if [[ -f "${STATUS_DIR}/${name}" ]]; then
      verified="$(sed -n 's/^verified=//p' "${STATUS_DIR}/${name}")"
      verified="$(date -d "@${verified}" '+%F %R')"
    fi
    printf '%-8s %s %s\n' "${name}" "${archive:-never}" "${verified}"
  done
}

# Refuse anything that does not look like the encrypted vault folder.
check_source() {
  local fstype
  local file
  for file in vault.cryptomator masterkey.cryptomator d; do
    if [[ ! -e "${SOURCE_DIR}/${file}" ]]; then
      dnb_ui_error "${SOURCE_DIR} has no ${file}; it is not an encrypted Cryptomator vault."
      return 1
    fi
  done
  fstype="$(findmnt -n -o FSTYPE -T "${SOURCE_DIR}")"
  if [[ "${fstype}" == fuse* ]]; then
    dnb_ui_error "${SOURCE_DIR} is on a FUSE mount (${fstype}); refusing to back up a decrypted mount."
    return 1
  fi
}

# Mirror the vault folder into the staging folder until a second pass finds
# no change. The vault can be unlocked and in use meanwhile.
snapshot() {
  local attempt
  local changes
  for attempt in 1 2 3; do
    rsync -a --delete -- "${SOURCE_DIR}/" "${STAGING_DIR}/"
    changes="$(rsync -a --delete --checksum --dry-run --itemize-changes -- "${SOURCE_DIR}/" "${STAGING_DIR}/")"
    if [[ -z "${changes}" ]]; then
      verbose "Consistent copy after ${attempt} pass(es)"
      return 0
    fi
    verbose "The vault changed during the copy (attempt ${attempt}); trying again in 20 seconds"
    sleep 20
  done
  dnb_ui_error "The vault kept changing during the copy; no consistent copy. Try again later."
  return 1
}

build_archive() {
  local archive="${1}"
  local partial="${WORK_DIR}/${archive}.partial"

  snapshot
  rm -f -- "${partial}"
  tar --create --numeric-owner --file "${partial}" --directory "${STAGING_DIR}" .
  if ! tar --list --file "${partial}" >/dev/null; then
    dnb_ui_error "The new archive ${partial} cannot be read."
    return 1
  fi
  mv -f -- "${partial}" "${WORK_DIR}/${archive}"
  verbose "Built ${archive} ($(du -h -- "${WORK_DIR}/${archive}" | cut -f1))"
}

# List the archive names at a destination, one per line. Fails when the
# destination cannot be listed.
list_archives() {
  local name="${1}"
  local listing
  if is_file_destination "${name}"; then
    listing="$(timeout "${FILE_OP_TIMEOUT}" find "$(file_dir "${name}")" -maxdepth 1 -type f -printf '%f\n')" || return 1
  else
    listing="$(rclone lsf --files-only "${RCLONE_OPTS[@]}" -- "$(remote_path "${name}")")" || return 1
  fi
  # grep exits 1 when no line matches; only a status above 1 is an error.
  grep -E "${ARCHIVE_PATTERN}" <<<"${listing}" || [[ "${?}" -eq 1 ]]
}

# Read archive names on stdin; print the names that the retention rules drop.
retention_drop_list() {
  local cutoff_day
  local cutoff_week
  local cutoff_month
  local archive
  local day
  local weekday
  local newest=1

  cutoff_day="$(date -d "${TODAY} -$((KEEP_DAYS - 1)) days" +%F)" || return 1
  cutoff_week="$(date -d "${TODAY} -$((KEEP_WEEKS * 7 - 1)) days" +%F)" || return 1
  cutoff_month="$(date -d "$(date -d "${TODAY}" +%Y-%m-01) -$((KEEP_MONTHS - 1)) months" +%F)" || return 1

  while IFS= read -r archive; do
    [[ "${archive}" =~ ${ARCHIVE_PATTERN} ]] || continue
    [[ "${archive}" != *_keep.tar ]] || continue
    day="${archive#vault-}"
    day="${day%.tar}"
    # Preserve invalid dates and future archives for manual review.
    if [[ "$(date -d "${day}" +%F 2>/dev/null)" != "${day}" || "${day}" > "${TODAY}" ]]; then
      continue
    fi
    # Retain the newest ordinary archive even after a long backup outage.
    if [[ "${newest}" -eq 1 ]]; then
      newest=0
      continue
    fi
    [[ "${day}" < "${cutoff_day}" ]] || continue
    weekday="$(date -d "${day}" +%u)" || return 1
    if [[ ! "${day}" < "${cutoff_week}" && "${weekday}" == 7 ]]; then
      continue
    fi
    if [[ ! "${day}" < "${cutoff_month}" && "${day}" == *-01 ]]; then
      continue
    fi
    printf '%s\n' "${archive}"
  done < <(sort -r)
}

prune() {
  local name="${1}"
  local archive
  local dropped=0
  local archives
  local drop_list
  if ! archives="$(list_archives "${name}")"; then
    dnb_ui_warning "${name}: cannot list the archives; old archives not removed."
    return 0
  fi
  drop_list="$(retention_drop_list <<<"${archives}")" || return 1
  while IFS= read -r archive; do
    [[ -n "${archive}" ]] || continue
    if is_file_destination "${name}"; then
      timeout "${FILE_OP_TIMEOUT}" rm -f -- "$(file_dir "${name}")/${archive}" || return 1
    else
      rclone deletefile "${RCLONE_OPTS[@]}" -- "$(remote_path "${name}")/${archive}" || return 1
    fi
    dropped=$((dropped + 1))
  done <<<"${drop_list}"
  if [[ "${dropped}" -gt 0 ]]; then
    verbose "${name}: removed ${dropped} old archive(s)"
  fi
}

upload_file() {
  local name="${1}"
  local archive="${2}"
  local mount
  local dir
  local result
  local partial
  mount="$(file_field "${name}" 1)"
  dir="$(file_dir "${name}")"
  partial="${dir}/.${archive}.partial"

  if ! result="$(check_mount_responds "${mount}" "$(file_field "${name}" 2)")"; then
    dnb_ui_warning "${name}: ${result}. Not copied."
    return 1
  fi
  timeout "${FILE_OP_TIMEOUT}" mkdir -p -- "${dir}"
  timeout "${DESTINATION_TIMEOUT}" cp -- "${WORK_DIR}/${archive}" "${partial}"
  # On a FUSE mount with a local cache (google-drive-ocamlfuse), this compares
  # with the cached copy; it does not prove the upload. See README.md.
  if ! timeout "${DESTINATION_TIMEOUT}" cmp -s -- "${WORK_DIR}/${archive}" "${partial}"; then
    timeout "${FILE_OP_TIMEOUT}" rm -f -- "${partial}"
    dnb_ui_error "${name}: the copy of ${archive} differs from the original."
    return 1
  fi
  timeout "${FILE_OP_TIMEOUT}" mv -f -- "${partial}" "${dir}/${archive}"
}

# Returns 2 when the remote is not set up (a skip, not a failure).
upload_remote() {
  local name="${1}"
  local archive="${2}"
  local path
  path="$(remote_path "${name}")"

  if ! command -v rclone >/dev/null 2>&1; then
    dnb_ui_warning "${name}: rclone is not installed. Skipped."
    return 2
  fi
  if ! grep -qx -- "${path%%:*}:" < <(rclone listremotes); then
    dnb_ui_warning "${name}: the rclone remote ${path%%:*} is not configured (see README.md). Skipped."
    return 2
  fi
  timeout "${DESTINATION_TIMEOUT}" rclone copyto "${RCLONE_OPTS[@]}" -- "${WORK_DIR}/${archive}" "${path}/${archive}"
  # Compare hashes of the local and the uploaded file.
  timeout "${DESTINATION_TIMEOUT}" rclone check --one-way --include "/${archive}" "${RCLONE_OPTS[@]}" -- "${WORK_DIR}" "${path}"
}

backup_to() {
  local name="${1}"
  local archive="${2}"
  local rc=0

  if is_file_destination "${name}"; then
    upload_file "${name}" "${archive}" || rc="${?}"
  else
    upload_remote "${name}" "${archive}" || rc="${?}"
  fi
  if [[ "${rc}" -ne 0 ]]; then
    return "${rc}"
  fi
  record_success "${name}" "${archive}"
  verbose "${name}: ${archive} verified"
  prune "${name}"
}

notify_failure() {
  local text="${1}"
  if command -v notify-send >/dev/null 2>&1; then
    if ! notify-send --app-name='Vault backup' 'Vault backup failed' "${text}"; then
      dnb_log warn "notify-send failed"
    fi
  fi
}

main() {
  local archive="vault-${TODAY}.tar"
  local name
  local pending=()
  local failed=()
  local skipped=()
  local rc
  local old

  parse_args "$@"
  if [[ "${SHOW_STATUS}" -eq 1 ]]; then
    print_status
    return 0
  fi

  mkdir -p -- "${STATE_DIR}"
  chmod 0700 -- "${STATE_DIR}"
  mkdir -p -- "${STAGING_DIR}" "${WORK_DIR}" "${STATUS_DIR}"
  exec 9>"${STATE_DIR}/lock"
  if ! flock -n 9; then
    dnb_ui_info "Another vault backup is running. Nothing to do."
    return 0
  fi

  for name in $(destinations); do
    if [[ "${FORCE}" -eq 1 || "$(verified_archive "${name}")" != "${archive}" ]]; then
      pending+=("${name}")
    fi
  done
  if [[ "${#pending[@]}" -eq 0 ]]; then
    verbose "${archive} is verified at every destination. Nothing to do."
    return 0
  fi

  check_source
  # Reuse today's archive from an earlier run, so that every destination gets
  # the same generation.
  if [[ "${FORCE}" -eq 1 || ! -f "${WORK_DIR}/${archive}" ]]; then
    build_archive "${archive}"
  fi

  for name in "${pending[@]}"; do
    rc=0
    backup_to "${name}" "${archive}" || rc="${?}"
    if [[ "${rc}" -eq 2 ]]; then
      skipped+=("${name}")
    elif [[ "${rc}" -ne 0 ]]; then
      failed+=("${name}")
    fi
  done

  # An archive of an earlier day is superseded by today's.
  for old in "${WORK_DIR}"/vault-*.tar; do
    if [[ -f "${old}" && "${old##*/}" != "${archive}" ]]; then
      rm -f -- "${old}"
    fi
  done

  if [[ "${#failed[@]}" -gt 0 ]]; then
    dnb_ui_error "${archive}: not verified at ${failed[*]}. The next run tries again."
    notify_failure "${archive} is not verified at ${failed[*]}. See ~/.logs."
    return 1
  fi
  if [[ "${#skipped[@]}" -gt 0 ]]; then
    dnb_ui_warning "${archive}: skipped ${skipped[*]} (not set up)."
    return 0
  fi
  rm -f -- "${WORK_DIR:?}/${archive}"
  dnb_ui_success "${archive} verified at $(destinations | paste -sd' ')."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
