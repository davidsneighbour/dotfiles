#!/bin/bash
# Review and apply a bounded local-to-Drive manifest through gdrive-push: only.
set -Eeuo pipefail
PUSH_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Reuse configuration, path resolution, mount checks, and the terminal facade.
# shellcheck source=configs/workspace/storage/gdrive-sync.sh
source "${PUSH_SCRIPT_DIR}/gdrive-sync.sh"
PUSH_HELPER="${PUSH_SCRIPT_DIR}/lib/gdrive-push.mjs"
PUSH_TEMP=''
PUSH_PID=''
DUPLICATES_CHANGED=0

push_usage() {
  cat <<'HELP'
Usage: gdrive-push [<path>] [options]

Description:
  Mirror one local folder or file to the separate gdrive-push: connection.
  Show every remote file and folder to create, update, or delete, then ask
  for confirmation (default: no). No changes start before confirmation.
  With no path, use the current folder inside the Google Drive mirror.
  Relative and absolute paths work as with gdrive-pull. The mirror root,
  missing local sources, symbolic links, and shortcuts are refused.
  Duplicate files are listed with size, MD5, dates, and Drive IDs. Choose
  which copy to keep, then confirm the other copies going to Trash before
  a fresh push preview. No automatic duplicate selection is made.
  Duplicate folders require manual review. The remote parent must exist.
  Native Google documents are
  preserved; their matched local exports and .desktop links are skipped.
  The preview lists preserved documents and skipped local files too.
  Both sides are checked again after confirmation. A changed plan stops.
  Downloads and other pushes cannot run during preview or application.

Options:
      --path <path>  Folder or file to push (same as the path argument).
      --dry-run      Print the full plan without asking or changing files.
      --verbose      Show transport diagnostics after each stage.
      --quiet        Disable verbose diagnostics (overrides --verbose).
  -h, --help         Show this help without accessing Drive or configuration.

Examples:
  gdrive-push                         (current folder inside the mirror)
  gdrive-push Clients/APS             (from outside the mirror)
  gdrive-push --dry-run --path Clients/APS/offer.pdf

Notes:
  Files absent locally are deleted remotely within the selected folder.
  An empty local folder therefore proposes deleting its remote contents.
  A file selection changes only that file. Deletions use the Drive trash.
  There is no --yes flag. Applying requires an interactive terminal.
  Changes are not atomic. Avoid editing either side during a push; a
  failure can leave a partially applied plan. Run again to review the rest.
  Later scheduled downloads can overwrite local edits before you push them.
  No native Google document import or conversion is performed.

Logs:
  Preview, operations, and result: ~/.logs/YYYYMMDD.log (gdrive/push).
HELP
}

pull_usage() { push_usage; }

push_cleanup() {
  if [[ "$(state_value "${STATE_DIR}/push" pid)" == "${$}" ]]; then
    rm -f -- "${STATE_DIR}/push"
  fi
  if [[ -n "${PUSH_TEMP}" ]]; then
    rm -rf -- "${PUSH_TEMP}"
  fi
}

push_stop() {
  trap '' INT TERM HUP
  if [[ -n "${PUSH_PID}" ]]; then
    # setsid gives the helper and its current rclone their own process group.
    kill -TERM -- "-${PUSH_PID}" 2>/dev/null || : # The helper may have just ended.
    wait "${PUSH_PID}" || :                       # Reap before releasing locks and removing the plan.
  fi
  dnb_ui_warning 'Push stopped. Earlier operations may have finished; run again to review the remaining changes.'
  exit 143
}

push_helper() {
  local rc=0
  : >"${PUSH_TEMP}/diagnostics"
  setsid node "${PUSH_HELPER}" "$@" 2>"${PUSH_TEMP}/diagnostics" &
  PUSH_PID="${!}"
  wait "${PUSH_PID}" || rc="${?}"
  PUSH_PID=''
  if [[ -s "${PUSH_TEMP}/diagnostics" ]]; then
    DNB_LOG_CONSOLE=off dnb_log_stdin info <"${PUSH_TEMP}/diagnostics"
    if [[ "${rc}" -ne 0 ]]; then
      dnb_ui_error "$(cat -- "${PUSH_TEMP}/diagnostics")"
    elif [[ "${VERBOSE}" -eq 1 ]]; then
      dnb_ui_info "$(cat -- "${PUSH_TEMP}/diagnostics")"
    fi
  fi
  return "${rc}"
}

# Duplicate cleanup is a separate, explicitly confirmed action. No ordinary
# push operations start until a fresh plan has also been reviewed and confirmed.
push_resolve_duplicates() {
  local report="${1}"
  local group
  local id
  local choice
  local rc=0
  local options
  while IFS= read -r group; do
    if ! jq -e 'all(.copies[]; .dir == false and (.id | test("^[A-Za-z0-9_-]+$")))' <<<"${group}" >/dev/null; then
      dnb_ui_warning 'Duplicate folders or missing Drive IDs need manual review. No duplicate removed.'
      return 1
    fi
    options=(--prompt 'Which duplicate copy should remain?' --option 'Stop and keep all copies')
    while IFS= read -r id; do
      options+=(--option "Keep ${id}")
    done < <(jq -r '.copies[].id' <<<"${group}")
    rc=0
    choice="$(dnb_ui_select "${options[@]}")" || rc="${?}"
    if [[ "${rc}" -ne 0 || "${choice}" == 'Stop and keep all copies' ]]; then
      dnb_ui_info 'Duplicate review stopped. No further changes applied.'
      return 1
    fi
    id="${choice#Keep }"
    if ! jq -e --arg id "${id}" 'any(.copies[]; .id == $id)' <<<"${group}" >/dev/null; then
      dnb_ui_error 'No valid copy was selected. Nothing removed.'
      return 1
    fi
    jq -n --argjson group "${group}" --arg keepId "${id}" '{group: $group, keepId: $keepId}' >"${PUSH_TEMP}/duplicate-choice.json"
    jq -r --arg keepId "${id}" '.copies[] | "\(if .id == $keepId then "keep " else "trash" end) ID \(.id) | size: \(.size) bytes | MD5: \(.md5 // "unavailable") | modified: \(.modified)"' <<<"${group}" >"${PUSH_TEMP}/duplicate-preview"
    cat -- "${PUSH_TEMP}/duplicate-preview"
    DNB_LOG_CONSOLE=off dnb_log_stdin info <"${PUSH_TEMP}/duplicate-preview"
    if ! dnb_ui_confirm --prompt 'Keep the chosen copy and move the other listed copies to Trash?'; then
      dnb_ui_info 'Duplicate cleanup cancelled. No further changes applied.'
      return 1
    fi
    push_helper resolve-duplicate "${PUSH_TEMP}/duplicate-choice.json" || return 1
    DUPLICATES_CHANGED=1
  done < <(jq -c '.[]' "${report}")
  dnb_ui_info 'Reviewed duplicate cleanup finished. The ordinary push still needs a fresh preview and confirmation.'
}

push_prepare_plan() {
  local local_path="${1}"
  local relative="${2}"
  local report="${PUSH_TEMP}/plan.json.duplicates.json"
  while :; do
    rm -f -- "${report}"
    if push_helper plan "${PUSH_TEMP}/plan.json" "${local_path}" "${relative}" >"${PUSH_TEMP}/preview"; then
      return 0
    fi
    cat -- "${PUSH_TEMP}/preview"
    DNB_LOG_CONSOLE=off dnb_log_stdin info <"${PUSH_TEMP}/preview"
    if [[ ! -s "${report}" || "${DRY_RUN}" -eq 1 ]]; then
      return 1
    fi
    push_resolve_duplicates "${report}" || return 1
  done
}

push_main() {
  local arg
  local quiet=0
  local local_path
  local relative
  local rc=0
  local dependency
  for arg in "$@"; do
    if [[ "${arg}" == --help || "${arg}" == -h ]]; then
      push_usage
      return 0
    fi
  done
  VERBOSE="${DNB_VERBOSE:-0}"
  while [[ "${#}" -gt 0 ]]; do
    case "${1}" in
    --path)
      if [[ "${#}" -lt 2 || -z "${2}" ]]; then
        dnb_ui_error '--path needs a folder or file.'
        push_usage >&2
        return 2
      fi
      set_pull_path "${2}"
      shift
      ;;
    --dry-run) DRY_RUN=1 ;;
    --verbose) VERBOSE=1 ;;
    --quiet) quiet=1 ;;
    -*)
      dnb_ui_error "Unknown option: ${1}"
      push_usage >&2
      return 2
      ;;
    *) set_pull_path "${1}" ;;
    esac
    shift
  done
  if [[ "${quiet}" -eq 1 ]]; then
    VERBOSE=0
    unset DNB_VERBOSE
  elif [[ "${VERBOSE}" == 1 ]]; then
    export DNB_VERBOSE=1
  else
    VERBOSE=0
  fi
  export DNB_LOG_SLUG='gdrive/push'
  if [[ "${VERBOSE}" -eq 1 ]]; then
    dnb_log_init
  fi
  for dependency in node rclone setsid flock realpath; do
    if ! command -v "${dependency}" >/dev/null 2>&1; then
      dnb_ui_error "Required command is missing: ${dependency}. Restore the workstation tools and retry."
      return 1
    fi
  done
  load_config || return 1
  # This fixed connection is never used by the download commands.
  REMOTE='gdrive-push:'
  preflight --no-probe || return 1
  check_target_mount || return 1
  local_path="$(resolve_pull_target 'Select a folder or file below the mirror root.' 1)" || return "${?}"
  if [[ ! -e "${local_path}" ]]; then
    dnb_ui_error 'The local source is missing. Push its parent folder to delete an item remotely.'
    return 1
  fi
  relative="${local_path#"$(realpath -m -- "${TARGET_DIR}")/"}"
  ensure_state_dir
  # Take both existing locks: older running downloads also exclude a push.
  exec 9>"${LOCK_FILE}"
  exec 8>"${PULL_LOCK_FILE}"
  if ! flock -n 9 || ! flock -n 8; then
    dnb_ui_error 'A sync, pull, or push is running. Wait for it to finish, or stop the full sync with gdrive-sync --stop.'
    return 1
  fi
  PUSH_TEMP="$(mktemp -d "${STATE_DIR}/push.XXXXXXXX")"
  trap push_cleanup EXIT
  trap push_stop INT TERM HUP
  write_state "${STATE_DIR}/push" "pid=${$}" "path=${relative}" "started=$(date +%s)"
  dnb_ui_info "Preparing the full remote change list for ${relative}. This can take time; file contents are checked."
  push_prepare_plan "${local_path}" "${relative}" || return 1
  cat -- "${PUSH_TEMP}/preview"
  DNB_LOG_CONSOLE=off dnb_log_stdin info <"${PUSH_TEMP}/preview"
  if [[ "$(jq '.operations | length' "${PUSH_TEMP}/plan.json")" -eq 0 ]]; then
    dnb_ui_success 'No remote changes are needed.'
    return 0
  fi
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    dnb_ui_info 'Dry run finished. Nothing changed.'
    return 0
  fi
  dnb_ui_warning "The list above includes all planned remote deletions and overwrites on ${REMOTE}."
  dnb_ui_confirm --prompt 'Apply exactly these remote changes?' || rc="${?}"
  if [[ "${rc}" -ne 0 ]]; then
    if [[ "${rc}" -eq 3 ]]; then
      dnb_ui_error 'Confirmation needs an interactive terminal. Run gdrive-push there; --dry-run works without one.'
      return 1
    fi
    if [[ "${DUPLICATES_CHANGED}" -eq 1 ]]; then
      dnb_ui_info 'Push cancelled. Reviewed duplicate cleanup remains; no ordinary push changes applied.'
    else
      dnb_ui_info 'Push cancelled. Nothing changed.'
    fi
    return 0
  fi
  dnb_ui_info 'Checking the approved plan again, then applying its individual operations.'
  if ! push_helper apply "${PUSH_TEMP}/plan.json"; then
    dnb_ui_error 'Push failed. Earlier operations may have finished; run again to review the remaining changes.'
    return 1
  fi
  dnb_ui_success "Push finished for ${relative}."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  push_main "$@"
fi
