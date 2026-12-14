#!/bin/bash
#
# Keep the Google Drive accounts connected. gdrive-monitor.timer runs this
# every five minutes.
#
# Each account runs in gdrive-mount@<label>.service, and systemd restarts
# google-drive-ocamlfuse when it exits. This script covers what systemd cannot
# see: a unit that is stopped, and a mount that is still in the mount table but
# hangs or reports "Transport endpoint is not connected". It then restarts the
# unit. It notifies once when an account becomes unavailable and once when it
# is available again. A healthy check writes no log entry.

set -u -o pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." >/dev/null && pwd)"
# shellcheck source=../../../bashrc/lib/00-core/dnb-core-log.bash
source "${ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=../../../tools/system-checkup/lib.sh
source "${ROOT}/tools/system-checkup/lib.sh"
export DNB_LOG_SLUG='gdrive/monitor'

LABELS=(pkollitsch davidsneighbour)
MOUNT_SCRIPT="${ROOT}/configs/workspace/storage/gdrive-mounts.sh"
# Holds <label>.down while an account is unavailable, so that notifications
# and log entries happen only when the state changes.
STATE_DIR="${XDG_STATE_HOME:-${HOME}/.local/state}/gdrive-monitor"
# Wait before the second probe: Drive API calls can be slow for a moment.
RETRY_DELAY=10

notify_user() {
  local urgency="${1}"
  local summary="${2}"
  local body="${3}"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send --app-name='Google Drive' --urgency="${urgency}" "${summary}" "${body}" ||
      dnb_log warn "notify-send failed for: ${summary}"
  fi
}

has_signin() {
  local label="${1}"
  local state="${HOME}/.gdfuse/${label}/state"
  if [[ -f "${XDG_CONFIG_HOME:-${HOME}/.config}/gdfuse/${label}/config" ]]; then
    state="${XDG_DATA_HOME:-${HOME}/.local/share}/gdfuse/${label}/state"
  fi
  grep -qs '^refresh_token=.' "${state}"
}

probe() {
  check_mount_responds "${HOME}/GoogleDrive/${1}" 'fuse.google-drive-ocamlfuse'
}

# Stop a hanging mount and mount the account again through its unit.
reconnect() {
  local label="${1}"
  local mountpoint="${HOME}/GoogleDrive/${label}"
  local unit="gdrive-mount@${label}.service"

  if findmnt -n --mountpoint "${mountpoint}" >/dev/null 2>&1; then
    # ExecStopPost of the unit unmounts the mountpoint lazily.
    systemctl --user stop "${unit}" || dnb_log warn "${label}: cannot stop ${unit}"
    if findmnt -n --mountpoint "${mountpoint}" >/dev/null 2>&1; then
      # The mount did not come from the unit.
      fusermount -u -z "${mountpoint}" || dnb_log warn "${label}: cannot unmount ${mountpoint}"
    fi
  fi
  "${MOUNT_SCRIPT}" --label "${label}" --no-notify --quiet
}

check_label() {
  local label="${1}"
  local marker="${STATE_DIR}/${label}.down"
  local result
  local first=1

  [[ -f "${marker}" ]] && first=0

  if ! result="$(probe "${label}")"; then
    sleep "${RETRY_DELAY}"
    if ! result="$(probe "${label}")"; then
      if ! has_signin "${label}"; then
        if ((first)); then
          dnb_log error "${label}: ${result}; no Google sign-in. Run: gdrive-mount --reauth --label ${label}"
          notify_user critical "Google Drive: ${label} needs sign-in" "Run: gdrive-mount --reauth --label ${label}"
          : >"${marker}"
        fi
        return 1
      fi
      ((first)) && dnb_log warn "${label}: ${result}; reconnecting"
      reconnect "${label}"
      if ! result="$(probe "${label}")"; then
        if ((first)); then
          dnb_log error "${label}: reconnect failed: ${result}. Details: journalctl --user -u gdrive-mount@${label}.service"
          notify_user critical "Google Drive: ${label} not connected" \
            "Reconnect failed. The monitor tries again every five minutes. Details: journalctl --user -u gdrive-mount@${label}.service"
          : >"${marker}"
        fi
        return 1
      fi
      dnb_log success "${label}: reconnected"
    fi
  fi

  if ((!first)); then
    rm -f -- "${marker}"
    dnb_log success "${label}: connected again"
    notify_user normal "Google Drive: ${label} connected again" "${HOME}/GoogleDrive/${label}"
  fi
  return 0
}

if ! mkdir -p "${STATE_DIR}"; then
  dnb_log error "cannot create ${STATE_DIR}"
  exit 1
fi

status=0
for label in "${LABELS[@]}"; do
  check_label "${label}" || status=1
done
exit "${status}"
