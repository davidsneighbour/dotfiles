#!/bin/bash

set -euo pipefail
IFS=$'\n\t'

DOTFILES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." >/dev/null && pwd)"
CRON_SCRIPT="${DOTFILES_ROOT}/configs/workspace/npm/cron-node-update.sh"

if [[ ! -x "${CRON_SCRIPT}" ]]; then
  printf '[error] Cron script is not executable: %s\n' "${CRON_SCRIPT}" >&2
  exit 1
fi

exec "${CRON_SCRIPT}" "$@"
