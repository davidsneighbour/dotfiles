#!/bin/bash
#
# Mount Google Drive accounts with google-drive-ocamlfuse and report failures.
#
# Can be started manually or by the workstation's mount monitor.
# google-drive-ocamlfuse runs in the background and writes its errors only to
# its own output, so a failed mount was silent. This script now waits for each
# mount, and shows a desktop notification when a mount fails. When Google
# rejects the stored refresh token, the notification offers a "Re-authorise"
# action that runs `--reauth`.
#
# Supervision: each label runs in the systemd user unit
# gdrive-mount@<label>.service, which calls `--service` and restarts
# google-drive-ocamlfuse when it exits. A plain mount starts that unit when it
# is installed. A google-drive-ocamlfuse process that a oneshot unit starts is
# stopped together with that unit, so the mount must live in its own unit.
#
# Re-authorisation: google-drive-ocamlfuse starts the OAuth flow only when the
# stored refresh token is empty, and exits after setup when it gets no
# mountpoint. `--reauth` therefore moves the state file aside, runs
# `google-drive-ocamlfuse -label <label>` without a mountpoint (this opens the
# browser), and then mounts the drive again.
#
# google-drive-ocamlfuse waits for its browser command to exit before it reads
# the sign-in code from its local server. When Chrome is not already running,
# `xdg-open` stays in the foreground until the last Chrome window closes, so
# the sign-in looked stuck after the browser part. `--reauth` therefore starts
# the browser detached (see AUTH_BROWSER).

set -u -o pipefail

SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
SCRIPT_NAME="$(basename "${SCRIPT_PATH}")"
for library in dnb-core-colors dnb-core-log; do
  # shellcheck disable=SC1090
  source "${SCRIPT_PATH%/*}/../../../bashrc/lib/00-core/${library}.bash"
done
# Entries go to the shared daily logfile (~/.logs/YYYYMMDD.log).
export DNB_LOG_SLUG='gdrive'
LABELS=("pkollitsch" "davidsneighbour")
MOUNT_BASE="${HOME}/GoogleDrive"
MOUNT_TIMEOUT=20
# google-drive-ocamlfuse receives the OAuth code on a local server at this port.
AUTH_PORT=8080
# Browser command for the sign-in. google-drive-ocamlfuse runs it as
# `<command> "<url>"` and waits for it to exit; `setsid -f` returns at once.
# shellcheck disable=SC2016 # $1 must expand in the inner shell, not here.
AUTH_BROWSER='sh -c '\''setsid -f xdg-open "$1" >/dev/null 2>&1'\'' gdrive-browser'
VERBOSE="${DNB_VERBOSE:-0}"
# Exit status of `--service` when the label has no valid Google sign-in.
# gdrive-mount@.service does not restart on it (RestartPreventExitStatus).
EXIT_NEEDS_SIGNIN=78

list_profiles() {
  local base dir profile
  local -A profiles=()

  for base in "${XDG_CONFIG_HOME:-${HOME}/.config}/gdfuse" "${HOME}/.gdfuse"; do
    for dir in "${base}"/*; do
      [[ -d "${dir}" && -f "${dir}/config" ]] || continue
      profile="${dir##*/}"
      profiles["${profile}"]=1
    done
  done

  if [[ ${#profiles[@]} -eq 0 ]]; then
    printf 'No configured profiles found.\n'
  else
    printf '%s\n' "${!profiles[@]}" | LC_ALL=C sort
  fi
}

print_help() {
  cat <<EOF
Usage: ${SCRIPT_NAME} [--reauth | --service] [--label <label>] [--list-profiles] [--no-notify] [--verbose] [--quiet] [--help]

Mount Google Drive accounts with google-drive-ocamlfuse at ${MOUNT_BASE}/<label>.
Without options, all configured labels are mounted (${LABELS[*]}).
When the systemd user unit gdrive-mount@<label>.service is installed, the
mount starts that unit, which keeps the drive connected.

Options:
  --list-profiles  List profiles found in configuration directories and exit.
  --label <label>  Work on this label only (default: all configured labels).
  --reauth         Discard the stored refresh token of the label(s), start the
                   browser-based Google authorisation, then mount again.
  --service        Run google-drive-ocamlfuse for one label (--label) in the
                   foreground. Used by gdrive-mount@<label>.service.
  --no-notify      Do not show desktop notifications.
  --verbose        Print progress to the terminal.
  --quiet          Print errors only (overrides --verbose and DNB_VERBOSE).
  --help           Show this help and exit.

Log:
  ~/.logs/YYYYMMDD.log (slug gdrive), with the google-drive-ocamlfuse output
  of each mount or sign-in as one entry.

Examples:
  ${SCRIPT_NAME}
  ${SCRIPT_NAME} --reauth --label pkollitsch
EOF
  printf '\nAvailable profiles (use with --label):\n'
  list_profiles
}

log() {
  local level="${1}"
  local message="${2}"
  DNB_LOG_CONSOLE='off' dnb_log "${level}" "${message}"
  if [[ "${level}" == "error" ]]; then
    printf '%s: %s\n' "${SCRIPT_NAME}" "${message}" >&2
  elif [[ "${VERBOSE}" == "1" ]]; then
    printf '%s\n' "${message}"
  fi
}

# Write the google-drive-ocamlfuse output in FILE to the logfile as one entry,
# then remove FILE.
log_output() {
  local level="${1}"
  local title="${2}"
  local file="${3}"
  dnb_log_stdin "${level}" "${title}" <"${file}" || :
  rm -f -- "${file}"
}

# Directory that holds the `state` file (with the refresh token) of a label.
# Mirrors AppDir.create in google-drive-ocamlfuse: the XDG layout is used when
# an XDG config file exists for the label, else the legacy ~/.gdfuse layout.
state_dir() {
  local label="${1}"
  if [[ -f "${XDG_CONFIG_HOME:-${HOME}/.config}/gdfuse/${label}/config" ]]; then
    printf '%s\n' "${XDG_DATA_HOME:-${HOME}/.local/share}/gdfuse/${label}"
  else
    printf '%s\n' "${HOME}/.gdfuse/${label}"
  fi
}

# Show a notification. With an action, wait in the background for the click
# and run the matching command, so the caller is never blocked.
notify() {
  local urgency="${1}"
  local summary="${2}"
  local body="${3}"
  local action_label="${4:-}"
  shift "$((${#} < 4 ? ${#} : 4))"

  if [[ "${NOTIFY}" != "1" ]]; then
    return 0
  fi
  if ! command -v notify-send >/dev/null 2>&1; then
    log "warn" "notify-send not found; notification not shown: ${summary}"
    return 0
  fi

  if [[ -z "${action_label}" ]]; then
    notify-send --app-name="gdrive-mounts" --urgency="${urgency}" "${summary}" "${body}" ||
      log "warn" "notify-send failed for: ${summary}"
    return 0
  fi

  (
    local choice
    choice="$(notify-send --app-name="gdrive-mounts" --urgency="${urgency}" \
      --action="run=${action_label}" --wait "${summary}" "${body}")" ||
      log "warn" "notify-send failed for: ${summary}"
    if [[ "${choice}" == "run" ]]; then
      "${@}"
    fi
  ) &
  disown
}

# Remove a stale FUSE mount left by a crashed google-drive-ocamlfuse process
# ("Transport endpoint is not connected"), which would block a new mount.
clear_stale_mount() {
  local mountpoint="${1}"
  local output
  if grep -qs " ${mountpoint} fuse" /proc/mounts && ! mountpoint -q "${mountpoint}" 2>/dev/null; then
    log "warn" "Removing stale FUSE mount at ${mountpoint}"
    if ! output="$(fusermount -u -z "${mountpoint}" 2>&1)"; then
      log "error" "Could not remove stale mount at ${mountpoint}${output:+: ${output}}"
    fi
  fi
}

# Stop the desktop trash on the mount. GNOME (GIO) trashes files on a mount
# into the folder .Trash-<uid> at the top of the mount, and google-drive-ocamlfuse
# uploads that folder and the trashed files to Google Drive. An empty file with
# that name blocks the folder: trashing then fails and GNOME Files offers to
# delete at once, which google-drive-ocamlfuse turns into a move to the Google
# Drive trash. The GIO mount option x-gvfs-notrash does not work here, because
# fusermount drops x-* options. An existing trash folder is removed only when
# it holds no files.
block_desktop_trash() {
  local label="${1}"
  local trash="${MOUNT_BASE}/${label}/.Trash-${UID}"
  local output

  if [[ -f "${trash}" && ! -L "${trash}" ]]; then
    return 0
  fi
  if [[ -d "${trash}" && ! -L "${trash}" ]]; then
    if ! output="$(find "${trash}" -depth -type d -empty -delete 2>&1)"; then
      log "warn" "${label}: cannot remove the empty folders in ${trash}${output:+: ${output}}"
      return 1
    fi
    if [[ -e "${trash}" ]]; then
      log "warn" "${label}: ${trash} holds trashed files. Move or delete them, then run: ${SCRIPT_NAME} --label ${label}"
      return 1
    fi
    log "info" "${label}: removed the empty desktop trash folder ${trash}"
  elif [[ -e "${trash}" || -L "${trash}" ]]; then
    log "warn" "${label}: ${trash} is not a file or folder; the desktop trash is not blocked"
    return 1
  fi
  if ! output="$( (: >"${trash}") 2>&1)"; then
    log "warn" "${label}: cannot create ${trash}; the desktop trash is not blocked${output:+: ${output}}"
    return 1
  fi
  log "info" "${label}: created ${trash} to block the desktop trash"
}

# Wait in the background until the label is mounted, then block the desktop
# trash. For run_service, where google-drive-ocamlfuse stays in the foreground.
block_desktop_trash_when_mounted() {
  local label="${1}"
  (
    local waited=0
    while ((waited < MOUNT_TIMEOUT)); do
      if mountpoint -q "${MOUNT_BASE}/${label}" 2>/dev/null; then
        block_desktop_trash "${label}"
        exit "${?}"
      fi
      sleep 1
      waited=$((waited + 1))
    done
    log "warn" "${label}: not mounted after ${MOUNT_TIMEOUT}s; the desktop trash is not blocked"
  ) &
}

has_signin() {
  local label="${1}"
  grep -qs '^refresh_token=.' "$(state_dir "${label}")/state"
}

unit_name() {
  printf 'gdrive-mount@%s.service\n' "${1}"
}

# True when the systemd user unit for the label can be started.
service_installed() {
  command -v systemctl >/dev/null 2>&1 &&
    systemctl --user cat "$(unit_name "${1}")" >/dev/null 2>&1
}

# Start the label's systemd unit and wait for the mount.
start_service() {
  local label="${1}"
  local mountpoint="${MOUNT_BASE}/${label}"
  local unit
  local output
  local waited=0
  local main_status

  unit="$(unit_name "${label}")"
  # A unit that stopped on EXIT_NEEDS_SIGNIN stays "failed" and would show the
  # old result; clear it. It fails only when the unit is not failed.
  systemctl --user reset-failed "${unit}" >/dev/null 2>&1 || :
  log "info" "${label}: starting ${unit}"
  if ! output="$(systemctl --user start "${unit}" 2>&1)"; then
    log "error" "${label}: cannot start ${unit}${output:+: ${output}}"
    notify "critical" "Google Drive: ${label} not mounted" "Cannot start ${unit}."
    return 1
  fi

  while ((waited < MOUNT_TIMEOUT)); do
    if mountpoint -q "${mountpoint}" 2>/dev/null; then
      log "info" "${label}: mounted by ${unit}"
      return 0
    fi
    if ! systemctl --user is-active --quiet "${unit}"; then
      break
    fi
    sleep 1
    waited=$((waited + 1))
  done

  main_status="$(systemctl --user show --property=ExecMainStatus --value "${unit}" 2>/dev/null)"
  if [[ "${main_status}" == "${EXIT_NEEDS_SIGNIN}" ]]; then
    log "error" "${label}: Google sign-in needed. Run: ${SCRIPT_NAME} --reauth --label ${label}"
    notify "critical" "Google Drive: ${label} needs sign-in" \
      "The refresh token is missing or no longer valid. Re-authorise in the browser, or run: ${SCRIPT_NAME} --reauth --label ${label}" \
      "Re-authorise" "${SCRIPT_PATH}" --reauth --label "${label}"
  else
    log "error" "${label}: not mounted after ${MOUNT_TIMEOUT}s; systemd retries. Details: journalctl --user -u ${unit}"
    notify "critical" "Google Drive: ${label} not mounted" "systemd retries. Details: journalctl --user -u ${unit}"
  fi
  return 1
}

# Run google-drive-ocamlfuse in the foreground for gdrive-mount@<label>.service.
# Without a stored sign-in, google-drive-ocamlfuse would start the browser
# sign-in and hold the auth port, so this exits with EXIT_NEEDS_SIGNIN instead.
run_service() {
  local label="${1}"
  local mountpoint="${MOUNT_BASE}/${label}"
  local output_file
  local google_status

  if ! has_signin "${label}"; then
    log "error" "${label}: no stored Google sign-in. Run: ${SCRIPT_NAME} --reauth --label ${label}"
    notify "critical" "Google Drive: ${label} needs sign-in" "Run: gdrive-mount --reauth --label ${label}"
    return "${EXIT_NEEDS_SIGNIN}"
  fi

  clear_stale_mount "${mountpoint}"
  if mountpoint -q "${mountpoint}" 2>/dev/null; then
    log "error" "${label}: ${mountpoint} is mounted outside $(unit_name "${label}"). Unmount it: fusermount -u ${mountpoint}"
    return 1
  fi
  if ! mkdir -p "${mountpoint}"; then
    log "error" "${label}: cannot create mountpoint ${mountpoint}"
    return 1
  fi
  if ! output_file="$(mktemp "${TMPDIR:-/tmp}/gdrive-mounts.XXXXXX")"; then
    log "error" "${label}: cannot create a temporary file for the mount output"
    return 1
  fi
  # systemd stops the unit with SIGTERM to all its processes.
  # shellcheck disable=SC2064 # Expand the path now.
  trap "rm -f -- '${output_file}'; exit 143" TERM

  log "info" "${label}: service mounts at ${mountpoint}"
  block_desktop_trash_when_mounted "${label}"
  # tee keeps the output in the journal and in a file for the checks below.
  google-drive-ocamlfuse -label "${label}" "${mountpoint}" 2>&1 | tee "${output_file}"
  google_status="${PIPESTATUS[0]}"

  if grep -qs "Invalid refresh token" "${output_file}"; then
    log_output "error" "${label}: google-drive-ocamlfuse output (exit ${google_status})" "${output_file}"
    log "error" "${label}: Google rejected the refresh token. Run: ${SCRIPT_NAME} --reauth --label ${label}"
    notify "critical" "Google Drive: ${label} needs sign-in" \
      "The refresh token is no longer valid. Run: gdrive-mount --reauth --label ${label}"
    return "${EXIT_NEEDS_SIGNIN}"
  fi

  # Exit 0 means a normal unmount, for example by ExecStop of the unit.
  if [[ "${google_status}" == "0" ]]; then
    log_output "info" "${label}: google-drive-ocamlfuse unmounted" "${output_file}"
    return 0
  fi

  log_output "warn" "${label}: google-drive-ocamlfuse stopped (exit ${google_status}); systemd restarts it" "${output_file}"
  return 1
}

mount_google_drive() {
  local label="${1}"
  local mountpoint="${MOUNT_BASE}/${label}"
  local pid
  local waited=0
  local output_file

  clear_stale_mount "${mountpoint}"

  if mountpoint -q "${mountpoint}" 2>/dev/null; then
    log "info" "${label}: already mounted at ${mountpoint}"
    block_desktop_trash "${label}"
    return 0
  fi

  if service_installed "${label}"; then
    start_service "${label}"
    return "${?}"
  fi

  if ! mkdir -p "${mountpoint}"; then
    log "error" "${label}: cannot create mountpoint ${mountpoint}"
    notify "critical" "Google Drive: ${label} not mounted" "Cannot create ${mountpoint}."
    return 1
  fi

  if ! output_file="$(mktemp "${TMPDIR:-/tmp}/gdrive-mounts.XXXXXX")"; then
    log "error" "${label}: cannot create a temporary file for the mount output"
    return 1
  fi

  log "info" "${label}: mounting at ${mountpoint}"
  google-drive-ocamlfuse -label "${label}" "${mountpoint}" >"${output_file}" 2>&1 &
  pid="${!}"

  # google-drive-ocamlfuse stays in the foreground until it is mounted and
  # then daemonises, or it exits on an error. Wait for either result.
  while ((waited < MOUNT_TIMEOUT)); do
    if mountpoint -q "${mountpoint}" 2>/dev/null; then
      log "info" "${label}: mounted"
      log_output "info" "${label}: google-drive-ocamlfuse output" "${output_file}"
      block_desktop_trash "${label}"
      return 0
    fi
    if ! kill -0 "${pid}" 2>/dev/null; then
      break
    fi
    sleep 1
    waited=$((waited + 1))
  done

  # The foreground process exits once it has daemonised; give the mount a
  # moment to become visible before calling it a failure.
  for _ in 1 2 3; do
    if mountpoint -q "${mountpoint}" 2>/dev/null; then
      log "info" "${label}: mounted"
      log_output "info" "${label}: google-drive-ocamlfuse output" "${output_file}"
      block_desktop_trash "${label}"
      return 0
    fi
    sleep 1
  done

  # A process that is still running here is not mounted. It usually waits in
  # the browser OAuth flow and holds the local auth port, which makes every
  # later --reauth fail. Stop it.
  if kill -0 "${pid}" 2>/dev/null; then
    log "warn" "${label}: stopping google-drive-ocamlfuse (PID ${pid}) that did not mount"
    kill "${pid}" 2>/dev/null
  fi

  if grep -qs "Invalid refresh token" "${output_file}"; then
    log_output "error" "${label}: google-drive-ocamlfuse output" "${output_file}"
    log "error" "${label}: Google rejected the refresh token. Run: ${SCRIPT_NAME} --reauth --label ${label}"
    notify "critical" "Google Drive: ${label} needs sign-in" \
      "The refresh token is no longer valid. Re-authorise in the browser, or run: ${SCRIPT_NAME} --reauth --label ${label}" \
      "Re-authorise" "${SCRIPT_PATH}" --reauth --label "${label}"
  else
    log_output "error" "${label}: google-drive-ocamlfuse output" "${output_file}"
    log "error" "${label}: mount failed, see $(dnb_log_file)"
    notify "critical" "Google Drive: ${label} not mounted" "Mount failed. Log: $(dnb_log_file)"
  fi
  return 1
}

reauth_google_drive() {
  local label="${1}"
  local mountpoint="${MOUNT_BASE}/${label}"
  local dir
  local state
  local backup
  local output_file
  local google_status
  local -a browser_args

  dir="$(state_dir "${label}")"
  state="${dir}/state"

  if mountpoint -q "${mountpoint}" 2>/dev/null; then
    if service_installed "${label}"; then
      log "error" "${label}: mounted at ${mountpoint}, so the token works. Stop it first (systemctl --user stop $(unit_name "${label}")) to force re-authorisation."
    else
      log "error" "${label}: mounted at ${mountpoint}, so the token works. Unmount it first (fusermount -u ${mountpoint}) to force re-authorisation."
    fi
    return 1
  fi

  # The unit is not mounted, but a restart during the sign-in would compete
  # for the auth port. Stop it; the mount at the end starts it again.
  if service_installed "${label}" && systemctl --user is-active --quiet "$(unit_name "${label}")"; then
    log "info" "${label}: stopping $(unit_name "${label}") for the sign-in"
    systemctl --user stop "$(unit_name "${label}")" ||
      log "warn" "${label}: cannot stop $(unit_name "${label}")"
  fi

  if pgrep -u "${UID}" -f -- "google-drive-ocamlfuse -label ${label}( |$)" >/dev/null 2>&1; then
    log "error" "${label}: a google-drive-ocamlfuse process for this label is still running. Stop it first."
    return 1
  fi

  if ss -Hltn "sport = :${AUTH_PORT}" 2>/dev/null | grep -q .; then
    log "error" "${label}: port ${AUTH_PORT} is in use, so Google cannot return the sign-in code. Find the process with: ss -ltnp 'sport = :${AUTH_PORT}'"
    notify "critical" "Google Drive: ${label} sign-in blocked" "Port ${AUTH_PORT} is in use by another process."
    return 1
  fi

  if [[ -f "${state}" ]]; then
    backup="${state}.bak-$(date +%Y%m%d-%H%M%S)"
    if ! mv -- "${state}" "${backup}"; then
      log "error" "${label}: cannot move ${state} aside"
      return 1
    fi
    chmod 600 "${backup}"
    log "info" "${label}: old state moved to ${backup}"
  fi

  browser_args=()
  if command -v setsid >/dev/null 2>&1 && command -v xdg-open >/dev/null 2>&1; then
    browser_args=(-browser "${AUTH_BROWSER}")
  else
    log "warn" "${label}: setsid or xdg-open not found; close the browser after the sign-in so that the code arrives"
  fi

  log "info" "${label}: starting Google authorisation in the browser"
  log "info" "${label}: after the browser shows \"Success!\", the sign-in continues here within 5 seconds"
  if ! output_file="$(mktemp "${TMPDIR:-/tmp}/gdrive-mounts.XXXXXX")"; then
    log "error" "${label}: cannot create a temporary file for the sign-in output"
    return 1
  fi
  notify "normal" "Google Drive: ${label}" "Complete the Google sign-in in the browser window."

  google_status=0
  google-drive-ocamlfuse -label "${label}" "${browser_args[@]}" >"${output_file}" 2>&1 || google_status="${?}"
  log_output "info" "${label}: google-drive-ocamlfuse sign-in output (exit ${google_status})" "${output_file}"
  if [[ "${google_status}" -ne 0 || ! -f "${state}" ]] || ! grep -qs '^refresh_token=.' "${state}"; then
    log "error" "${label}: authorisation failed, see $(dnb_log_file)"
    if [[ -n "${backup:-}" && -f "${backup}" ]]; then
      mv -f -- "${backup}" "${state}" && log "info" "${label}: old state restored"
    fi
    notify "critical" "Google Drive: ${label} sign-in failed" "Log: $(dnb_log_file)"
    return 1
  fi

  # The state file holds the refresh token; keep it private.
  chmod 600 "${state}"
  log "info" "${label}: authorisation complete"

  mount_google_drive "${label}" || return 1
  notify "normal" "Google Drive: ${label} mounted" "${mountpoint}"
}

REAUTH=0
SERVICE=0
NOTIFY=1
SELECTED_LABEL=""
QUIET=0
LIST_PROFILES=0

while [[ "${#}" -gt 0 ]]; do
  case "${1}" in
  --help)
    print_help
    exit 0
    ;;
  --reauth)
    REAUTH=1
    ;;
  --service)
    SERVICE=1
    ;;
  --list-profiles)
    LIST_PROFILES=1
    ;;
  --label)
    if [[ -z "${2:-}" ]]; then
      printf '%s: --label needs a value\n\n' "${SCRIPT_NAME}" >&2
      print_help >&2
      exit 2
    fi
    SELECTED_LABEL="${2}"
    shift
    ;;
  --no-notify)
    NOTIFY=0
    ;;
  --verbose)
    VERBOSE=1
    ;;
  --quiet)
    QUIET=1
    ;;
  *)
    printf '%s: unknown argument: %s\n\n' "${SCRIPT_NAME}" "${1}" >&2
    print_help >&2
    exit 2
    ;;
  esac
  shift
done

if [[ "${LIST_PROFILES}" == "1" ]]; then
  list_profiles
  exit 0
fi

if [[ "${QUIET}" == "1" ]]; then
  VERBOSE=0
  unset DNB_VERBOSE
elif [[ "${VERBOSE}" == "1" ]]; then
  export DNB_VERBOSE=1
fi

if ! command -v google-drive-ocamlfuse >/dev/null 2>&1; then
  printf '%s: google-drive-ocamlfuse not found on PATH\n' "${SCRIPT_NAME}" >&2
  exit 1
fi

if [[ -n "${SELECTED_LABEL}" ]]; then
  LABELS=("${SELECTED_LABEL}")
fi

if [[ "${SERVICE}" == "1" ]]; then
  if [[ "${REAUTH}" == "1" || -z "${SELECTED_LABEL}" ]]; then
    printf '%s: --service needs --label and does not work with --reauth\n' "${SCRIPT_NAME}" >&2
    exit 2
  fi
  run_service "${SELECTED_LABEL}"
  exit "${?}"
fi

status=0
for label in "${LABELS[@]}"; do
  if [[ "${REAUTH}" == "1" ]]; then
    reauth_google_drive "${label}" || status=1
  else
    mount_google_drive "${label}" || status=1
  fi
done

exit "${status}"
