#!/bin/bash
# Offline regression checks. No Drive access or real downloads.
# Each scenario intentionally isolates globals in its own subshell.
# shellcheck disable=SC2030,SC2031
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "${TEMP}"' EXIT
export DNB_LOG_DIR="${TEMP}/logs" DNB_LOG_CONSOLE=off
export GDRIVE_SYNC_STATE_DIR="${TEMP}/state"
# shellcheck source=configs/workspace/storage/gdrive-sync.sh
source "${ROOT}/configs/workspace/storage/gdrive-sync.sh"
mkdir -p -- "${TEMP}/bin" "${TEMP}/mirror"
export TEST_CAPTURE="${TEMP}/args" TEST_NOTIFY="${TEMP}/notifications"
cat >"${TEMP}/bin/notify-send" <<'MOCK'
#!/bin/bash
printf 'notification\n' >>"${TEST_NOTIFY}"
# A failed notification must not stop the stream or change the sync result.
exit 1
MOCK
chmod +x "${TEMP}/bin/notify-send"
export PATH="${TEMP}/bin:${PATH}"

preflight() { return 0; }
prepare_target() { mkdir -p -- "${TARGET_DIR}"; }
remote_type() { printf 'file\n'; }
# Probes are stubbed above; only the direct sync call reaches this mock.
# shellcheck disable=SC2032
rclone() {
  printf '%s\n' "$@" >"${TEST_CAPTURE}"
  printf '%s\n' \
    'ERROR : blocked.zip: Failed to copy: cannotDownloadAbusiveFile' \
    'ERROR : Attempt 2/3: cannotDownloadAbusiveFile' \
    'NOTICE: Failed to sync: cannotDownloadAbusiveFile'
  return 7
}
TARGET_DIR="${TEMP}/mirror"

# Real run lifecycle, stream, state, and failure result, with mocked transport.
(
  parse_args --run
  rc=0
  run_sync || rc="${?}"
  [[ "${rc}" -eq 7 ]]
  [[ "$(state_value "${LAST_RUN_FILE}" result)" == failed ]]
  [[ "$(state_value "${LAST_RUN_FILE}" abuse_blocked)" == 1 ]]
  [[ ! -f "${LAST_SUCCESS_FILE}" ]]
  if grep -qx -- '--drive-acknowledge-abuse' "${TEST_CAPTURE}"; then
    exit 1
  fi
  [[ "$(wc -l <"${TEST_NOTIFY}")" -eq 1 ]]
  grep -q '^Blocked:' <<<"$(print_status)"
)

# Pull passes the opt-in, reports a persistent refusal, and preserves full state.
cp -- "${LAST_RUN_FILE}" "${TEMP}/saved-run"
(
  parse_args --pull --path blocked.zip --drive-acknowledge-abuse
  rc=0
  run_pull || rc="${?}"
  [[ "${rc}" -eq 7 ]]
  grep -qx -- '--drive-acknowledge-abuse' "${TEST_CAPTURE}"
  [[ "$(wc -l <"${TEST_NOTIFY}")" -eq 2 ]]
  cmp -- "${LAST_RUN_FILE}" "${TEMP}/saved-run"
)

# Acknowledged full runs pass the same option to rclone.
(
  parse_args --run --drive-acknowledge-abuse
  rc=0
  run_sync || rc="${?}"
  [[ "${rc}" -eq 7 ]]
  grep -qx -- '--drive-acknowledge-abuse' "${TEST_CAPTURE}"
)

# Capture the detached launch and simulate its lock becoming available.
(
  parse_args --start --drive-acknowledge-abuse
  running_pid() {
    [[ -f "${TEMP}/launched" ]] || return 1
    printf '12345\n'
  }
  setsid() {
    printf '%s\n' "$@" >"${TEST_CAPTURE}"
    touch -- "${TEMP}/launched"
  }
  start_background
  grep -qx -- '--drive-acknowledge-abuse' "${TEST_CAPTURE}"
)

# A later successful invocation clears the saved block and records success.
(
  rclone() { return 0; }
  parse_args --run --drive-acknowledge-abuse
  run_sync
  [[ "$(state_value "${LAST_RUN_FILE}" result)" == success ]]
  [[ "$(state_value "${LAST_RUN_FILE}" abuse_blocked)" == 0 ]]
  [[ -f "${LAST_SUCCESS_FILE}" ]]
)

# Persistent acknowledgement is exact and limited to the selected pull scope.
(
  ACKNOWLEDGED_ABUSE_FILES=('approved.zip' 'folder/literal[*]?.zip')
  rclone() {
    printf '%s\n' "${*}" >>"${TEMP}/transfers"
    printf 'NOTICE: literal[*]?.zip: Skipped copy as --dry-run is set\n'
    return 0
  }
  parse_args --pull --path folder --dry-run
  run_pull
  [[ "${COPIED_COUNT}" -eq 1 ]]
  [[ "$(grep -c '^copyto ' "${TEMP}/transfers")" -eq 1 ]]
  grep -F -- '--drive-acknowledge-abuse -- gdrive:folder/literal[*]?.zip' "${TEMP}/transfers"
  grep -F -- '--dry-run' "${TEMP}/transfers"
  if grep '^sync ' "${TEMP}/transfers" | grep -F -- '--drive-acknowledge-abuse'; then
    exit 1
  fi
)

# A failed acknowledged copy keeps the full run failed even if sync succeeds.
(
  ACKNOWLEDGED_ABUSE_FILES=('approved.zip')
  rclone() {
    if [[ "${1}" == copyto ]]; then
      return 9
    fi
    return 0
  }
  parse_args --run
  rc=0
  run_sync || rc="${?}"
  [[ "${rc}" -eq 9 ]]
  [[ "$(state_value "${LAST_RUN_FILE}" result)" == failed ]]
)

# A configured directory must never get an acknowledged transfer.
(
  ACKNOWLEDGED_ABUSE_FILES=('folder')
  remote_type() { printf 'dir\n'; }
  rclone() {
    [[ "${1}" != copyto ]]
  }
  parse_args --run
  rc=0
  run_sync || rc="${?}"
  [[ "${rc}" -eq 1 ]]
)

# A local symbolic link must not redirect an acknowledged copy outside.
(
  mkdir -p -- "${TEMP}/outside"
  ln -s -- "${TEMP}/outside" "${TARGET_DIR}/outside-link"
  ACKNOWLEDGED_ABUSE_FILES=('outside-link/archive.zip')
  rclone() { [[ "${1}" != copyto ]]; }
  parse_args --run
  rc=0
  run_sync || rc="${?}"
  [[ "${rc}" -eq 1 ]]
)

# Runtime validation rejects bad entries even without the Node schema CLI.
(
  CONFIG_FILE="${TEMP}/config.json"
  for value in 'null' 'false' '["../outside.zip"]' '["folder/"]' '["a//b"]' '["a\nb"]' '["same","same"]'; do
    jq --argjson paths "${value}" '.dotfiles.storage.googleDriveMirror.acknowledgedAbuseFiles = $paths' \
      "${ROOT}/configs/dotfiles.json" >"${CONFIG_FILE}"
    if load_config; then
      exit 1
    fi
  done
  jq 'del(.dotfiles.storage.googleDriveMirror.acknowledgedAbuseFiles)' \
    "${ROOT}/configs/dotfiles.json" >"${CONFIG_FILE}"
  load_config
  [[ "${#ACKNOWLEDGED_ABUSE_FILES[@]}" -eq 0 ]]
  CONFIG_FILE="${ROOT}/configs/dotfiles.json"
  load_config
  [[ "${ACKNOWLEDGED_ABUSE_FILES[*]}" == '_CLEANUP/Backup/Glacier/kevinchoosri.tar.gz' ]]
)

# Safe help needs no config, and unrelated actions reject the download option.
grep -q -- '--drive-acknowledge-abuse' <<<"$(DOTFILES_CONFIG="${TEMP}/missing.json" bash "${SCRIPT_PATH}" --help)"
rc=0
bash "${SCRIPT_PATH}" --status --drive-acknowledge-abuse >/dev/null 2>&1 || rc="${?}"
[[ "${rc}" -eq 2 ]]
dnb_ui_success 'Google Drive blocked-download regression checks passed.'
