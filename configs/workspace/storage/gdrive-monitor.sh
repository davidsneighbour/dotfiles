#!/bin/bash

# Mount signed-in accounts and check their responsiveness without unmounting them.
set -u -o pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." >/dev/null && pwd)"
# shellcheck source=../../../bashrc/lib/00-core/dnb-core-log.bash
source "${ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=../../../tools/system-checkup/lib.sh
source "${ROOT}/tools/system-checkup/lib.sh"
export DNB_LOG_SLUG='gdrive/monitor'

status=0
for label in pkollitsch davidsneighbour; do
  mountpoint="${HOME}/GoogleDrive/${label}"
  state="${HOME}/.gdfuse/${label}/state"
  if [[ -f "${XDG_CONFIG_HOME:-${HOME}/.config}/gdfuse/${label}/config" ]]; then
    state="${XDG_DATA_HOME:-${HOME}/.local/share}/gdfuse/${label}/state"
  fi

  if ! findmnt -n --mountpoint "${mountpoint}" >/dev/null 2>&1; then
    if [[ -f "${state}" ]] && grep -qs '^refresh_token=.' "${state}"; then
      "${ROOT}/configs/workspace/storage/gdrive-mounts.sh" --label "${label}" --no-notify --quiet
    else
      dnb_log warn "${label}: no sign-in found; run gdrive-mount --reauth --label ${label}"
    fi
  fi

  if result="$(check_mount_responds "${mountpoint}" 'fuse.google-drive-ocamlfuse')"; then
    dnb_log info "${label}: ${result}"
  else
    status=1
    dnb_log error "${label}: ${result}"
    if command -v notify-send >/dev/null 2>&1; then
      notify-send --app-name='Google Drive' --urgency=critical \
        "Google Drive: ${label}" "Mount unavailable. Run gdrive-mount --label ${label} --verbose."
    fi
  fi
done
exit "${status}"
