#!/bin/bash
# Restore the managed launcher after Discord rewrites its startup command.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: fix-discord-launcher.sh --apply [options]

Restore Discord's minimised startup command in the managed autostart file.

Options:
  --apply    Repair the launcher
  --verbose  Show details when the launcher is already correct
  --quiet    Disable verbose output
  --help     Show this help
HELP
}

for arg in "$@"; do
  if [[ "${arg}" == '--help' ]]; then
    usage
    exit 0
  fi
done
if (($# == 0)); then
  usage
  exit 0
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=bashrc/lib/00-core/dnb-core-colors.bash
source "${ROOT}/bashrc/lib/00-core/dnb-core-colors.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
source "${ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui-theme.bash
source "${ROOT}/bashrc/lib/00-core/dnb-core-ui-theme.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui.bash
source "${ROOT}/bashrc/lib/00-core/dnb-core-ui.bash"
export DNB_LOG_SLUG='autostart/discord'

apply=0
quiet=0
for arg in "$@"; do
  case "${arg}" in
    --apply) apply=1 ;;
    --verbose) export DNB_VERBOSE=1 ;;
    --quiet) quiet=1 ;;
    *)
      dnb_ui_error "Unknown option: ${arg}"
      usage >&2
      exit 1
      ;;
  esac
done
if ((quiet)); then
  unset DNB_VERBOSE
fi
if ((! apply)); then
  dnb_ui_error 'Use --apply to repair the launcher.'
  usage >&2
  exit 1
fi
if [[ "${DNB_VERBOSE:-}" == '1' ]]; then
  dnb_log_init >/dev/null
fi

launcher="${ROOT}/configs/workspace/autostart/discord.desktop"
if [[ ! -f "${launcher}" ]] || ! grep -q '^Exec=' "${launcher}"; then
  dnb_ui_error "Missing launcher or Exec line: ${launcher}. Restore the file from Git, then run dotfiles."
  usage >&2
  exit 1
fi
if grep -Fxq 'Exec=/usr/bin/discord --start-minimized' "${launcher}"; then
  if [[ "${DNB_VERBOSE:-}" == '1' ]]; then
    dnb_ui_info 'Discord already starts minimised.'
  fi
  exit 0
fi
if ! sed -i 's|^Exec=.*|Exec=/usr/bin/discord --start-minimized|' "${launcher}"; then
  dnb_ui_error "Cannot repair ${launcher}. Check file and directory permissions."
  exit 1
fi
dnb_ui_success 'Restored Discord startup minimised to the tray.'
