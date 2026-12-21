#!/bin/bash
# Exercise confirmation and locks without credentials or remote operations.
# shellcheck disable=SC2030,SC2031
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "${TEMP}"' EXIT
export DNB_LOG_DIR="${TEMP}/logs" DNB_LOG_CONSOLE=off
export GDRIVE_SYNC_STATE_DIR="${TEMP}/state"
# shellcheck source=configs/workspace/storage/gdrive-push.sh
source "${ROOT}/configs/workspace/storage/gdrive-push.sh"
mkdir -p -- "${TEMP}/mirror/folder" "${STATE_DIR}"
load_config() { TARGET_DIR="${TEMP}/mirror"; }
preflight() { return 0; }
check_target_mount() { return 0; }
push_helper() {
  if [[ "${1}" == plan ]]; then
    printf '{"operations":[{"action":"delete","path":"old"}]}' >"${2}"
    printf 'delete file "folder/old"\nChanges: 1\n'
  else
    touch -- "${TEMP}/applied"
  fi
}

# The preview must precede the question. Only an explicit yes applies it.
(
  dnb_ui_confirm() {
    grep -q '^delete file' "${TEMP}/preview"
    (
      exec 6>"${LOCK_FILE}"
      exec 5>"${PULL_LOCK_FILE}"
      if flock -n 6; then exit 1; fi
      if flock -n 5; then exit 1; fi
    )
    return 0
  }
  push_main --path folder >"${TEMP}/preview"
  [[ -f "${TEMP}/applied" ]]
  push_cleanup
)
rm -- "${TEMP}/applied"
(
  dnb_ui_confirm() { return 1; }
  push_main --path folder >/dev/null
  [[ ! -f "${TEMP}/applied" ]]
  push_cleanup
)
(
  dnb_ui_confirm() { return 3; }
  rc=0
  push_main --path folder >/dev/null || rc="${?}"
  [[ "${rc}" -eq 1 && ! -f "${TEMP}/applied" ]]
  push_cleanup
)
(
  dnb_ui_confirm() {
    touch -- "${TEMP}/asked"; return 0
  }
  push_main --dry-run --path folder >/dev/null
  [[ ! -f "${TEMP}/asked" && ! -f "${TEMP}/applied" ]]
  push_cleanup
)
(
  push_helper() { return 1; }
  dnb_ui_confirm() {
    touch -- "${TEMP}/asked"; return 0
  }
  rc=0
  push_main --path folder >/dev/null || rc="${?}"
  [[ "${rc}" -eq 1 && ! -f "${TEMP}/asked" && ! -f "${TEMP}/applied" ]]
  push_cleanup
)

# Each existing download lock independently prevents even the preview.
for lock in "${LOCK_FILE}" "${PULL_LOCK_FILE}"; do
  (
    exec 7>"${lock}"
    flock -n 7
    push_helper() { touch -- "${TEMP}/planned"; }
    rc=0
    push_main --dry-run --path folder >/dev/null || rc="${?}"
    [[ "${rc}" -eq 1 && ! -f "${TEMP}/planned" ]]
  )
done

# A symlink selection cannot silently redirect the remote path.
ln -s -- "${TEMP}/mirror/folder" "${TEMP}/mirror/alias"
(
  rc=0
  push_main --dry-run --path alias >/dev/null || rc="${?}"
  [[ "${rc}" -eq 1 ]]
)

# Root and missing-source refusals precede planning; help needs no config.
for path in "${TEMP}/mirror" "${TEMP}/mirror/missing" "${TEMP}/outside"; do
  (
    rc=0
    push_main --path "${path}" >/dev/null || rc="${?}"
    [[ "${rc}" -ne 0 ]]
  )
done
DOTFILES_CONFIG="${TEMP}/missing.json" "${ROOT}/bin/gdrive-push" --invalid --help >"${TEMP}/help"
grep -q '^Usage: gdrive-push' "${TEMP}/help"
(
  rc=0
  push_main --yes >/dev/null || rc="${?}"
  [[ "${rc}" -eq 2 ]]
)
# Duplicate choices require a second, explicit confirmation. Neither a matching
# checksum nor selection alone authorises removal.
(
  PUSH_TEMP="$(mktemp -d "${STATE_DIR}/duplicate-test.XXXXXXXX")"
  printf '[{"path":"folder/file.pdf","copies":[{"id":"older","size":3,"md5":"same","modified":"2020-01-01","dir":false},{"id":"newer","size":3,"md5":"same","modified":"2020-02-01","dir":false}]}]' >"${PUSH_TEMP}/groups.json"
  dnb_ui_select() { printf 'Keep older\n'; }
  dnb_ui_confirm() { return 1; }
  push_helper() { touch -- "${TEMP}/duplicate-write"; }
  rc=0
  push_resolve_duplicates "${PUSH_TEMP}/groups.json" >/dev/null || rc="${?}"
  [[ "${rc}" -eq 1 && ! -f "${TEMP}/duplicate-write" ]]
  dnb_ui_confirm() { return 0; }
  push_helper() {
    [[ "${1}" == resolve-duplicate ]]
    [[ "$(jq -r .keepId "${2}")" == older ]]
    touch -- "${TEMP}/duplicate-write"
  }
  push_resolve_duplicates "${PUSH_TEMP}/groups.json" >/dev/null
  [[ -f "${TEMP}/duplicate-write" && "${DUPLICATES_CHANGED}" -eq 1 ]]
  rm -- "${TEMP}/duplicate-write"
  # shellcheck disable=SC2329 # Called indirectly by push_resolve_duplicates.
  dnb_ui_select() { printf 'Stop and keep all copies\n'; }
  rc=0
  push_resolve_duplicates "${PUSH_TEMP}/groups.json" >/dev/null || rc="${?}"
  [[ "${rc}" -eq 1 && ! -f "${TEMP}/duplicate-write" ]]
  push_cleanup
)
(
  DRY_RUN=1
  PUSH_TEMP="$(mktemp -d "${STATE_DIR}/duplicate-dry-run.XXXXXXXX")"
  push_helper() {
    printf '[{"path":"duplicate"}]' >"${2}.duplicates.json"
    printf 'Duplicate path with metadata\n'
    return 1
  }
  push_resolve_duplicates() { touch -- "${TEMP}/duplicate-asked"; }
  rc=0
  push_prepare_plan "${TEMP}/mirror/folder" folder >/dev/null || rc="${?}"
  [[ "${rc}" -eq 1 && ! -f "${TEMP}/duplicate-asked" ]]
  push_cleanup
)
dnb_ui_success 'Google Drive push CLI checks passed.'
