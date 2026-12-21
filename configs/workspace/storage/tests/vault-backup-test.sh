#!/bin/bash
# Offline retention and deletion checks with disposable archives.
# Subshell changes are intentional. Remote mocks are used only by prune.
# shellcheck disable=SC2030,SC2031,SC2032
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "${TEMP}"' EXIT
export DNB_LOG_DIR="${TEMP}/logs" DNB_LOG_CONSOLE=off
export VAULT_BACKUP_STATE_DIR="${TEMP}/state"
export VAULT_BACKUP_FILE_DESTS="test|${TEMP}|ext4|backups"
export VAULT_BACKUP_REMOTES='remote=test:backups'
export VAULT_BACKUP_TODAY=2026-12-22
# shellcheck source=configs/workspace/storage/vault-backup.sh
source "${ROOT}/configs/workspace/storage/vault-backup.sh"
mkdir -p -- "${TEMP}/backups" "${WORK_DIR}" "${STATUS_DIR}"

# Exercise every daily date across the monthly boundary, plus protected,
# invalid, future, and unrelated names.
for offset in {0..190}; do
  printf 'vault-%s.tar\n' "$(date -d "${TODAY} -${offset} days" +%F)"
done >"${TEMP}/archives"
printf '%s\n' vault-2025-01-02_keep.tar vault-2026-12-14_keep.tar \
  vault-2026-02-30.tar vault-2027-01-01.tar notes.txt >>"${TEMP}/archives"
retention_drop_list <"${TEMP}/archives" | sort >"${TEMP}/drop"
comm -23 <(sort "${TEMP}/archives") "${TEMP}/drop" >"${TEMP}/kept"
printf '%s\n' notes.txt vault-2025-01-02_keep.tar vault-2026-02-30.tar \
  vault-2026-07-01.tar vault-2026-08-01.tar vault-2026-09-01.tar \
  vault-2026-10-01.tar vault-2026-11-01.tar vault-2026-11-29.tar \
  vault-2026-12-01.tar vault-2026-12-06.tar vault-2026-12-13.tar \
  vault-2026-12-14_keep.tar vault-2026-12-{16..22}.tar \
  vault-2027-01-01.tar | sort >"${TEMP}/expected"
diff -u "${TEMP}/expected" "${TEMP}/kept"

# Protected and future copies must not consume the newest-archive safeguard.
[[ "$(printf '%s\n' vault-2025-02-02.tar vault-2025-02-03.tar \
  vault-2025-02-04_keep.tar vault-2027-01-01.tar | retention_drop_list)" == vault-2025-02-02.tar ]]

# Month arithmetic is anchored to the first even when today is the 31st.
(
  TODAY=2026-08-31
  [[ "$(printf '%s\n' vault-2026-02-01.tar vault-2026-03-01.tar \
    vault-2026-08-31.tar | retention_drop_list)" == vault-2026-02-01.tar ]]
)

# Use the normal upload and verification path, then delete only expired files.
while IFS= read -r archive; do
  touch -- "${TEMP}/backups/${archive}"
done <"${TEMP}/archives"
printf 'archive content\n' >"${WORK_DIR}/vault-${TODAY}.tar"
check_mount_responds() { return 0; }
backup_to test "vault-${TODAY}.tar"
cmp -- "${WORK_DIR}/vault-${TODAY}.tar" "${TEMP}/backups/vault-${TODAY}.tar"
[[ "$(verified_archive test)" == "vault-${TODAY}.tar" ]]
find "${TEMP}/backups" -maxdepth 1 -type f -printf '%f\n' | sort >"${TEMP}/remaining"
diff -u "${TEMP}/expected" "${TEMP}/remaining"

# Remote pruning shares the rules and touches only the selected archive paths.
rclone() {
  case "${1}" in
    lsf) cat "${TEMP}/archives" ;;
    deletefile) printf '%s\n' "${*: -1}" >>"${TEMP}/remote-deleted" ;;
    *) return 1 ;;
  esac
}
prune remote
sed 's|^|test:backups/|' "${TEMP}/drop" | sort >"${TEMP}/expected-deleted"
sort "${TEMP}/remote-deleted" >"${TEMP}/actual-deleted"
diff -u "${TEMP}/expected-deleted" "${TEMP}/actual-deleted"

# A failed listing must not produce any deletion, even with partial output.
rclone() {
  printf 'vault-2025-01-01.tar\nvault-2025-01-02.tar\n'
  return 1
}
prune remote
sort "${TEMP}/remote-deleted" >"${TEMP}/actual-deleted"
diff -u "${TEMP}/expected-deleted" "${TEMP}/actual-deleted"

# Deletion errors must reach the caller.
rclone() {
  if [[ "${1}" == lsf ]]; then
    printf 'vault-2025-01-01.tar\nvault-2025-01-02.tar\n'
    return 0
  fi
  return 1
}
if prune remote; then
  exit 1
fi
printf 'Vault backup tests passed.\n'
