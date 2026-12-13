#!/bin/bash
#
# vault-backup.sh - back up the encrypted Cryptomator vault.
#
# Takes a consistent copy of the encrypted vault folder (never the decrypted
# mount), archives it as one dated tar file per day, and copies that file to
# every destination: the Storage drive and two rclone remotes (Dropbox and
# Google Drive). Each copy is verified before it counts, and old archives are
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
export DNB_LOG_SLUG='vault/backup'

# The VAULT_BACKUP_* overrides exist for tests.
SOURCE_DIR="${VAULT_BACKUP_SOURCE:-${HOME}/.protected/protected}"
STATE_DIR="${VAULT_BACKUP_STATE_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}/vault-backup}"
# The Storage drive keeps backups in /mnt/storage/Backup/<name>. Its Backup
# folder must exist: a missing one means that the drive is not mounted.
STORAGE_DIR="${VAULT_BACKUP_STORAGE_DIR:-/mnt/storage/Backup/Vault}"
# Destination name=rclone path, separated by spaces.
REMOTES="${VAULT_BACKUP_REMOTES:-dropbox=vault-dropbox:Backup/Vault gdrive=vault-gdrive:Backup/Vault}"
TODAY="${VAULT_BACKUP_TODAY:-$(date +%F)}"

# Retention: every archive of the last KEEP_DAYS days, plus the newest archive
# of each of the last KEEP_MONTHS months.
KEEP_DAYS=30
KEEP_MONTHS=12

# Bounds for one rclone transfer, and for one destination in total.
RCLONE_OPTS=(--contimeout 30s --timeout 2m --retries 3 --low-level-retries 10 --stats 0)
DESTINATION_TIMEOUT='3h'

ARCHIVE_PATTERN='^vault-[0-9]{4}-[0-9]{2}-[0-9]{2}\.tar$'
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
as one dated tar file per day to the Storage drive and the rclone remotes.

Options:
  --force    Build and upload today's archive again, even when it is verified
             at every destination.
  --status   Print the last verified archive of each destination and exit.
  --verbose  Show each step.
  --help     Show this help.

Destinations:
  storage    ${STORAGE_DIR}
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

# All destination names, Storage drive first.
destinations() {
  local entry
  printf 'storage\n'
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
  if [[ "${name}" == storage ]]; then
    listing="$(find "${STORAGE_DIR}" -maxdepth 1 -type f -printf '%f\n')"
  else
    listing="$(rclone lsf --files-only "${RCLONE_OPTS[@]}" -- "$(remote_path "${name}")")"
  fi
  # grep exits 1 when no line matches; only a status above 1 is an error.
  grep -E "${ARCHIVE_PATTERN}" <<<"${listing}" || [[ "${?}" -eq 1 ]]
}

# Read archive names on stdin; print the names that the retention rules drop.
retention_drop_list() {
  local cutoff_day
  local cutoff_month
  local archive
  local day
  local month
  local keep
  local newest=1
  local -A month_seen=()

  cutoff_day="$(date -d "${TODAY} -$((KEEP_DAYS - 1)) days" +%F)"
  cutoff_month="$(date -d "$(date -d "${TODAY}" +%Y-%m-01) -$((KEEP_MONTHS - 1)) months" +%Y-%m)"

  while IFS= read -r archive; do
    day="${archive#vault-}"
    day="${day%.tar}"
    month="${day:0:7}"
    keep=0
    if [[ "${newest}" -eq 1 ]]; then
      keep=1
      newest=0
    fi
    if [[ ! "${day}" < "${cutoff_day}" ]]; then
      keep=1
    fi
    if [[ -z "${month_seen[${month}]:-}" ]]; then
      month_seen["${month}"]=1
      if [[ ! "${month}" < "${cutoff_month}" ]]; then
        keep=1
      fi
    fi
    if [[ "${keep}" -eq 0 ]]; then
      printf '%s\n' "${archive}"
    fi
  done < <(sort -r)
}

prune() {
  local name="${1}"
  local archive
  local dropped=0
  local archives
  if ! archives="$(list_archives "${name}")"; then
    dnb_ui_warning "${name}: cannot list the archives; old archives not removed."
    return 0
  fi
  while IFS= read -r archive; do
    [[ -n "${archive}" ]] || continue
    if [[ "${name}" == storage ]]; then
      rm -f -- "${STORAGE_DIR:?}/${archive}"
    else
      rclone deletefile "${RCLONE_OPTS[@]}" -- "$(remote_path "${name}")/${archive}"
    fi
    dropped=$((dropped + 1))
  done < <(retention_drop_list <<<"${archives}")
  if [[ "${dropped}" -gt 0 ]]; then
    verbose "${name}: removed ${dropped} old archive(s)"
  fi
}

upload_storage() {
  local archive="${1}"
  local partial="${STORAGE_DIR}/.${archive}.partial"

  if [[ ! -d "$(dirname -- "${STORAGE_DIR}")" ]]; then
    dnb_ui_warning "storage: $(dirname -- "${STORAGE_DIR}") does not exist (is the drive mounted?). Skipped."
    return 1
  fi
  mkdir -p -- "${STORAGE_DIR}"
  timeout "${DESTINATION_TIMEOUT}" cp -- "${WORK_DIR}/${archive}" "${partial}"
  if ! cmp -s -- "${WORK_DIR}/${archive}" "${partial}"; then
    rm -f -- "${partial}"
    dnb_ui_error "storage: the copy of ${archive} differs from the original."
    return 1
  fi
  mv -f -- "${partial}" "${STORAGE_DIR}/${archive}"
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

  if [[ "${name}" == storage ]]; then
    upload_storage "${archive}" || rc="${?}"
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

main "$@"
