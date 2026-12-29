#!/bin/bash
# Offline checks of hal2025-backup.sh with disposable folders and a mocked Pi.
# The mocks are called by the sourced script.
# shellcheck disable=SC2317,SC2329
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "${TEMP:?}"' EXIT
export DNB_LOG_DIR="${TEMP}/logs" DNB_LOG_CONSOLE=off
export HAL2025_BACKUP_MOUNT="${TEMP}" HAL2025_BACKUP_DEST="${TEMP}/daily"
export HAL2025_BACKUP_TODAY=2026-12-30
# shellcheck source=configs/workspace/storage/hal2025-backup.sh
source "${ROOT}/configs/workspace/storage/hal2025-backup.sh"

# Retention: 14 newest backups, and the newest 6 from a first of a month.
for offset in {0..300}; do date -d "${TODAY} -${offset} days" +%F; done >"${TEMP}/days"
retention_drop_list <"${TEMP}/days" | sort >"${TEMP}/drop"
comm -23 <(sort "${TEMP}/days") "${TEMP}/drop" >"${TEMP}/kept"
printf '%s\n' 2026-{07,08,09,10,11,12}-01 2026-12-{17..30} >"${TEMP}/expected"
diff -u "${TEMP}/expected" "${TEMP}/kept"

mkdir -p "${TEMP}/pi/uptimekuma/data" "${TEMP}/pi/owntrack/store/rec" "${DEST}"
touch "${TEMP}/pi/uptimekuma/data/kuma.db" "${TEMP}/pi/owntrack/store/rec/one.rec" "${TEMP}/pi/documents.zip"
(cd "${TEMP}/pi" && python3 -m zipfile -c paperless-1.zip documents.zip)
while IFS= read -r day; do mkdir "${DEST}/${day}"; done < <(tail -n +2 "${TEMP}/days")
mkdir "${DEST}/manual-copy"

check_mount_responds() { return 0; }
notify_failure() { return 0; }
ssh() { return 0; }
scp() { cp "${TEMP}/pi/paperless-1.zip" "${*: -1}"; }
newest_paperless() { printf '/backups/paperless-1.zip\n'; }

# An incomplete copy must fail, and must not remove an old backup.
fetch_services() { tar -czf - -C "${TEMP}/pi" owntrack; }
if (main 2>/dev/null); then
  echo 'An incomplete copy was accepted' >&2
  exit 1
fi
[[ ! -e "${DEST}/${TODAY}" && "$(list_backups | wc -l)" -eq 300 ]]

# A missing Paperless bundle must fail too.
fetch_services() { tar -czf - -C "${TEMP}/pi" uptimekuma owntrack; }
if (newest_paperless() { :; }; main 2>/dev/null); then
  echo 'A missing Paperless bundle was accepted' >&2
  exit 1
fi
[[ ! -e "${DEST}/${TODAY}" ]]

# A complete copy is published, and only expired backups are removed.
(main)
[[ -f "${DEST}/${TODAY}/services.tar.gz" && -f "${DEST}/${TODAY}/paperless-1.zip" ]]
list_backups | sort | diff -u "${TEMP}/expected" -
[[ -d "${DEST}/manual-copy" && "$(stat -c %a "${DEST}/${TODAY}")" == 700 ]]
[[ "$(main --status)" == "${TODAY}" ]]

# An unreachable Pi is a skip, not a failure.
(ssh() { return 255; }; main --force 2>/dev/null)
echo 'hal2025 backup tests passed.'
