#!/bin/bash
#
# copy-licensed-fonts.sh - copy the licensed fonts from protected/fonts/ into
# configs/fonts/ (~/.fonts), so that they load at login, before the vault is
# unlocked.
#
# The licences of these fonts do not permit redistribution, and this
# repository is public. A folder is copied only when Git ignores its target
# path; see .gitignore. The protected Dotbot profile runs this script. See
# READ_ABOUT_LICENSES.md in this folder.

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." >/dev/null && pwd)"
SOURCE_DIR="${REPO_ROOT}/protected/fonts"
TARGET_DIR="${SCRIPT_DIR}"
NOTICE_FILE='README-LICENSE.md'

# shellcheck source=bashrc/lib/00-core/dnb-core-colors.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-colors.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-ui.bash"
export DNB_LOG_SLUG='fonts/licensed'

VERBOSE=0

usage() {
  cat >&2 <<EOF
Usage: ${BASH_SOURCE[0]##*/} [--verbose] [--help]

Copy every folder in protected/fonts/ to configs/fonts/ (~/.fonts) and
refresh the font cache. A folder that Git does not ignore in configs/fonts/
is not copied. A missing protected/fonts/ (for example a locked vault) is
skipped with a warning.

Options:
  --verbose  Show each copied folder and the rsync changes.
  --help     Show this help.
EOF
}

parse_args() {
  while [[ "${#}" -gt 0 ]]; do
    case "${1}" in
      --verbose) VERBOSE=1 ;;
      --help | -h)
        usage
        exit 0
        ;;
      *)
        dnb_ui_error "Unknown option: ${1}"
        usage
        exit 2
        ;;
    esac
    shift
  done
}

# Copy one font folder. Returns 1 when the folder is not copied.
copy_folder() {
  local name="${1}"
  local source="${SOURCE_DIR}/${name}"
  local target="${TARGET_DIR}/${name}"
  local rsync_args=(-a --delete)

  if ! git -C "${REPO_ROOT}" check-ignore -q -- "configs/fonts/${name}"; then
    dnb_ui_error "${name}: configs/fonts/${name} is not ignored by Git; add it to .gitignore. Not copied."
    return 1
  fi
  if [[ ! -f "${source}/${NOTICE_FILE}" ]]; then
    dnb_ui_warning "${name}: ${NOTICE_FILE} is missing in protected/fonts/${name}."
  fi

  # Earlier setups linked each folder into protected/; replace the link.
  if [[ -L "${target}" ]]; then
    rm -- "${target}"
  fi

  [[ "${VERBOSE}" -eq 1 ]] && rsync_args+=(--itemize-changes)
  if ! rsync "${rsync_args[@]}" -- "${source}/" "${target}/"; then
    dnb_ui_error "${name}: rsync failed."
    return 1
  fi
  [[ "${VERBOSE}" -eq 1 ]] && dnb_ui_info "${name}: copied to configs/fonts/${name}"
  return 0
}

main() {
  local source
  local name
  local copied=0
  local failed=0

  parse_args "$@"

  if [[ ! -d "${SOURCE_DIR}" || ! -r "${SOURCE_DIR}" ]]; then
    dnb_ui_warning "protected/fonts/ is not available (is the vault unlocked?). Licensed fonts not copied."
    return 0
  fi

  for source in "${SOURCE_DIR}"/*/; do
    [[ -d "${source}" ]] || continue
    name="$(basename -- "${source}")"
    if copy_folder "${name}"; then
      copied=$((copied + 1))
    else
      failed=$((failed + 1))
    fi
  done

  if [[ "${copied}" -gt 0 ]]; then
    if ! fc-cache -f -- "${TARGET_DIR}" >/dev/null; then
      dnb_ui_warning "fc-cache failed; run: fc-cache -f ~/.fonts"
    fi
  fi

  if [[ "${failed}" -gt 0 ]]; then
    dnb_ui_error "Licensed fonts: ${copied} folder(s) copied, ${failed} not copied."
    return 1
  fi
  dnb_ui_success "Licensed fonts: ${copied} folder(s) copied to configs/fonts/."
}

main "$@"
