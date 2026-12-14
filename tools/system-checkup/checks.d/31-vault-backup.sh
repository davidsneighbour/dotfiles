#!/bin/bash
#
# Every destination of the encrypted vault backup (Storage drive, Google Drive
# mount, and Dropbox) has a verified archive that is at most two days old.

# Checks run through system-checkup, which exports SYSTEM_CHECKUP_DIR.
: "${SYSTEM_CHECKUP_DIR:?run this check with: system-checkup --check <name>}"

backup="${SYSTEM_CHECKUP_DIR}/../../configs/workspace/storage/vault-backup.sh"
status_dir="${XDG_STATE_HOME:-${HOME}/.local/state}/vault-backup/status"
max_age=$((2 * 24 * 3600))
now="$(date +%s)"
failed=0

if ! destinations="$("${backup}" --status | awk '{print $1}')"; then
  printf 'Cannot read the destinations from %s\n' "${backup}"
  exit 1
fi

# A missing status file means that the destination has no verified backup yet.
for name in ${destinations}; do
  verified="$(sed -n 's/^verified=//p' "${status_dir}/${name}" 2>/dev/null)"
  archive="$(sed -n 's/^archive=//p' "${status_dir}/${name}" 2>/dev/null)"
  if [[ -z "${verified}" ]]; then
    printf '%s: no verified backup yet\n' "${name}"
    failed=1
  elif ((now - verified > max_age)); then
    printf '%s: last verified backup %s is from %s\n' "${name}" "${archive}" "$(date -d "@${verified}" '+%F %R')"
    failed=1
  else
    printf '%s: %s verified %s\n' "${name}" "${archive}" "$(date -d "@${verified}" '+%F %R')"
  fi
done

if [[ "${failed}" -ne 0 ]]; then
  printf 'Fix: run configs/workspace/storage/vault-backup.sh --verbose and read its messages (rclone remotes: see configs/workspace/storage/README.md)\n'
  exit 1
fi
