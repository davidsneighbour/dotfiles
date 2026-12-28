#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd -P)"
APP_ID='be.alexandervanhee.gradia'
FLATHUB_URL='https://flathub.org/repo/flathub.flatpakrepo'
VERBOSE=false
DRY_RUN=false

print_help() {
  cat <<'HELP'
Usage: 50-gradia.sh [--verbose] [--dry-run] [--help]

Install Flatpak through APT if needed, install Gradia from Flathub for the
current user, and register Ctrl+Print in GNOME. Run from the GNOME session.

Options:
  --verbose   Trace commands.
  --dry-run   Print the installation plan without changing anything.
  --help      Show this help.
HELP
}

while (($#)); do
  case "${1}" in
  --verbose) VERBOSE=true ;;
  --dry-run) DRY_RUN=true ;;
  --help)
    print_help
    exit 0
    ;;
  *)
    printf 'Unknown option: %s\n' "${1}" >&2
    print_help >&2
    exit 2
    ;;
  esac
  shift
done

if [[ "${DRY_RUN}" == true ]]; then
  cat <<PLAN
Install Flatpak with sudo apt install flatpak if missing.
Add the Flathub user remote if missing: ${FLATHUB_URL}
Install the user Flatpak: ${APP_ID}
Register Ctrl+Print in GNOME.
PLAN
  exit 0
fi

for library in dnb-core-colors dnb-core-log dnb-core-ui-theme dnb-core-ui; do
  # shellcheck disable=SC1090
  source "${REPO_ROOT}/bashrc/lib/00-core/${library}.bash"
done
export DNB_LOG_SLUG='install/gradia'

if ((EUID == 0)); then
  dnb_ui_error 'Run this installer as your desktop user, not as root.'
  exit 1
fi
[[ "${VERBOSE}" != true ]] || set -x

if ! command -v flatpak >/dev/null; then
  dnb_ui_info 'Administrator rights are needed to install Flatpak through APT.'
  sudo apt install flatpak || {
    dnb_ui_error 'Could not install Flatpak through APT.'
    exit 1
  }
fi

remotes="$(flatpak remotes --user --columns=name)" || {
  dnb_ui_error 'Could not list Flatpak remotes.'
  exit 1
}
if ! grep -Fxq flathub <<<"${remotes}"; then
  flatpak remote-add --user --if-not-exists flathub "${FLATHUB_URL}" || {
    dnb_ui_error 'Could not add Flathub.'
    exit 1
  }
fi
apps="$(flatpak list --user --app --columns=application)" || {
  dnb_ui_error 'Could not list installed Flatpaks.'
  exit 1
}
if ! grep -Fxq "${APP_ID}" <<<"${apps}"; then
  flatpak install --user flathub "${APP_ID}" || {
    dnb_ui_error 'Could not install Gradia.'
    exit 1
  }
fi
flatpak info --user "${APP_ID}" || {
  dnb_ui_error 'Could not verify the Gradia installation.'
  exit 1
}
/usr/bin/python3 "${REPO_ROOT}/configs/workspace/gradia/install_shortcut.py" || {
  dnb_ui_error 'Gradia is installed but the GNOME shortcut could not be registered.'
  exit 1
}
dnb_ui_success 'Gradia is installed. Press Ctrl+Print to capture a screenshot.'
