#!/bin/bash
#
# The Storage drive has a complete backup of the hal2025 services that is at
# most two days old.

# Checks run through system-checkup, which exports SYSTEM_CHECKUP_DIR.
: "${SYSTEM_CHECKUP_DIR:?run this check with: system-checkup --check <name>}"

backup="${SYSTEM_CHECKUP_DIR}/../../configs/workspace/storage/hal2025-backup.sh"
oldest_allowed="$(date -d '2 days ago' +%F)"

if ! newest="$("${backup}" --status)"; then
  printf 'Cannot read the backup status from %s\n' "${backup}"
  exit 1
fi
if [[ -z "${newest}" || "${newest}" < "${oldest_allowed}" ]]; then
  printf 'Newest backup of hal2025: %s\n' "${newest:-none}"
  printf 'Fix: run configs/workspace/storage/hal2025-backup.sh --verbose and read its messages\n'
  exit 1
fi
printf 'Newest backup of hal2025: %s\n' "${newest}"
