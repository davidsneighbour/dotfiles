#!/bin/bash
set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
VERBOSE=false
DRY_RUN=false

ARGOS_REPO='https://github.com/p-e-w/argos.git'
# Reviewed commit; GNOME Shell 45 to 51. Update after a new review.
ARGOS_COMMIT='b479bdd5858655652897b91debaf927b56df8022'
ARGOS_UUID='argos@pew.worldwidemann.com'
DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
SOURCE_DIR="${DATA_HOME}/argos"
EXTENSION_LINK="${DATA_HOME}/gnome-shell/extensions/${ARGOS_UUID}"

print_help() {
  cat <<EOF
Usage: ${SCRIPT_NAME} [--verbose] [--dry-run] [--help]

Install the Argos GNOME Shell extension at a pinned commit and enable it.
See https://github.com/p-e-w/argos#installation

Options:
  --verbose   Trace each command as it runs.
  --dry-run   Print what would run without changing anything.
  --help      Show this help.
EOF
}

while [[ "$#" -gt 0 ]]; do
  case "${1}" in
  --verbose)
    VERBOSE=true
    shift
    ;;
  --dry-run)
    DRY_RUN=true
    shift
    ;;
  --help)
    print_help
    exit 0
    ;;
  *)
    echo "Unknown argument: ${1}" >&2
    print_help >&2
    exit 1
    ;;
  esac
done

if [[ "${DRY_RUN}" == true ]]; then
  cat <<EOF
Would run:
  1. Clone ${ARGOS_REPO} into ${SOURCE_DIR}, or fetch it there
  2. Check out commit ${ARGOS_COMMIT}
  3. Link ${EXTENSION_LINK} to ${SOURCE_DIR}/${ARGOS_UUID}
  4. gnome-extensions enable ${ARGOS_UUID}
EOF
  exit 0
fi

for required in git gnome-extensions; do
  if ! command -v "${required}" >/dev/null 2>&1; then
    echo "Required command not found: ${required}" >&2
    exit 1
  fi
done

if [[ "${VERBOSE}" == true ]]; then
  set -x
fi

if [[ ! -d "${SOURCE_DIR}/.git" ]]; then
  git clone --quiet "${ARGOS_REPO}" "${SOURCE_DIR}"
fi
git -C "${SOURCE_DIR}" fetch --quiet origin "${ARGOS_COMMIT}"
git -C "${SOURCE_DIR}" -c advice.detachedHead=false checkout --quiet "${ARGOS_COMMIT}"

mkdir -p "$(dirname "${EXTENSION_LINK}")"
if [[ -e "${EXTENSION_LINK}" && ! -L "${EXTENSION_LINK}" ]]; then
  echo "${EXTENSION_LINK} exists and is not a link. Move it away and run again." >&2
  exit 1
fi
ln -sfn "${SOURCE_DIR}/${ARGOS_UUID}" "${EXTENSION_LINK}"

# GNOME Shell on Wayland finds new extensions only after the next login.
if ! gnome-extensions enable "${ARGOS_UUID}" 2>/dev/null; then
  echo "Argos is installed. Log out and in again, then run: gnome-extensions enable ${ARGOS_UUID}" >&2
fi
