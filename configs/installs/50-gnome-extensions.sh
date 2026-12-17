#!/bin/bash
set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
REPO_ROOT="$(builtin cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/../.." && pwd)"
LIST_FILE="${REPO_ROOT}/configs/workspace/gnome-extensions/extensions.txt"
EGO_URL='https://extensions.gnome.org'
DRY_RUN=false
UPDATE=false
QUIET=false

# shellcheck source=bashrc/lib/00-core/dnb-core-colors.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-colors.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui-theme.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-ui-theme.bash"
# shellcheck source=bashrc/lib/00-core/dnb-core-ui.bash
source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-ui.bash"
DNB_LOG_SLUG='install/gnome-extensions'

print_help() {
  cat <<EOF
Usage: ${SCRIPT_NAME} [--list PATH] [--update] [--dry-run] [--verbose | --quiet] [--help]

Install and enable the GNOME Shell extensions in a list from extensions.gnome.org.
The script gets the release for the running GNOME Shell version. It does not
change extensions that are already installed, unless you use --update.

Options:
  --list PATH   Read the extension UUIDs from PATH.
                Default: configs/workspace/gnome-extensions/extensions.txt
  --update      Install the newest release also for installed extensions.
  --dry-run     Show what would change without changing anything.
  --verbose     Show more detail; also enabled by DNB_VERBOSE=1.
  --quiet       Show only warnings and errors.
  --help        Show this help.

Example:
  bash configs/installs/${SCRIPT_NAME} --dry-run
EOF
}

fail_usage() {
  dnb_ui_error "${1}"
  print_help >&2
  exit 1
}

while [[ "$#" -gt 0 ]]; do
  case "${1}" in
  --list)
    [[ "$#" -ge 2 && -n "${2}" ]] || fail_usage '--list needs a path.'
    LIST_FILE="${2}"
    shift 2
    ;;
  --update)
    UPDATE=true
    shift
    ;;
  --dry-run)
    DRY_RUN=true
    shift
    ;;
  --verbose)
    export DNB_VERBOSE=1
    shift
    ;;
  --quiet)
    QUIET=true
    shift
    ;;
  --help)
    print_help
    exit 0
    ;;
  *)
    fail_usage "Unknown argument: ${1}"
    ;;
  esac
done

if [[ "${QUIET}" == true ]]; then
  unset DNB_VERBOSE
  export DNB_UI_QUIET=1
fi

verbose() {
  if [[ "${DNB_VERBOSE:-}" == '1' ]]; then
    dnb_ui_info "$*"
  fi
}

[[ -f "${LIST_FILE}" ]] || fail_usage "Extension list not found: ${LIST_FILE}"

for required in curl jq gnome-extensions gnome-shell; do
  if ! command -v "${required}" >/dev/null 2>&1; then
    dnb_ui_error "Required command not found: ${required}"
    exit 1
  fi
done

shell_version="$(gnome-shell --version | grep -oE '[0-9]+' | head -n 1)" || true
if [[ -z "${shell_version}" ]]; then
  dnb_ui_error 'Cannot find the GNOME Shell version.'
  exit 1
fi
verbose "GNOME Shell ${shell_version}, list ${LIST_FILE}"

uuids=()
while IFS= read -r line || [[ -n "${line}" ]]; do
  line="${line%%#*}"
  line="${line//[[:space:]]/}"
  [[ -n "${line}" ]] || continue
  if [[ ! "${line}" =~ ^[A-Za-z0-9._-]+@[A-Za-z0-9._-]+$ ]]; then
    dnb_ui_error "Not a valid extension UUID in ${LIST_FILE}: ${line}"
    exit 1
  fi
  uuids+=("${line}")
done <"${LIST_FILE}"

if [[ "${#uuids[@]}" -eq 0 ]]; then
  dnb_ui_warning "No extensions listed in ${LIST_FILE}."
  exit 0
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf -- "${TMP_DIR}"' EXIT

failed=0
needs_login=0

# install_extension UUID
# Download the release for the running shell and install it. Returns 1 on failure.
install_extension() {
  local uuid="${1}" info download_path version archive
  if ! info="$(curl -fsL --get "${EGO_URL}/extension-info/" \
    --data-urlencode "uuid=${uuid}" --data-urlencode "shell_version=${shell_version}")"; then
    dnb_ui_error "${uuid}: no release for GNOME Shell ${shell_version} on extensions.gnome.org."
    return 1
  fi
  download_path="$(jq -r '.download_url // empty' <<<"${info}")"
  version="$(jq -r '.version // "unknown"' <<<"${info}")"
  if [[ "${download_path}" != /download-extension/* ]]; then
    dnb_ui_error "${uuid}: unexpected download URL from extensions.gnome.org."
    return 1
  fi
  if [[ "${DRY_RUN}" == true ]]; then
    dnb_ui_info "${uuid}: would install version ${version} from ${EGO_URL}${download_path}"
    return 0
  fi
  archive="${TMP_DIR}/${uuid}.zip"
  verbose "${uuid}: downloading version ${version}"
  if ! curl -fsSL --output "${archive}" "${EGO_URL}${download_path}"; then
    dnb_ui_error "${uuid}: download failed."
    return 1
  fi
  if ! gnome-extensions install --force "${archive}"; then
    dnb_ui_error "${uuid}: gnome-extensions install failed."
    return 1
  fi
  dnb_ui_success "${uuid}: installed version ${version}."
}

# enable_extension UUID
# Enable an installed extension. GNOME Shell on Wayland finds new extensions only after the next login.
enable_extension() {
  local uuid="${1}"
  if [[ "${DRY_RUN}" == true ]]; then
    dnb_ui_info "${uuid}: would enable"
    return 0
  fi
  if gnome-extensions enable "${uuid}" 2>/dev/null; then
    verbose "${uuid}: enabled."
  else
    dnb_ui_warning "${uuid}: GNOME Shell does not see it yet. Log out and in, then run: gnome-extensions enable ${uuid}"
    needs_login=1
  fi
}

for uuid in "${uuids[@]}"; do
  if gnome-extensions info "${uuid}" >/dev/null 2>&1 && [[ "${UPDATE}" != true ]]; then
    verbose "${uuid}: already installed."
  elif ! install_extension "${uuid}"; then
    failed=$((failed + 1))
    continue
  fi
  enable_extension "${uuid}"
done

if [[ "${failed}" -gt 0 ]]; then
  dnb_ui_error "${failed} of ${#uuids[@]} extensions failed."
  exit 1
fi
if [[ "${needs_login}" -eq 1 ]]; then
  dnb_ui_warning 'Log out and in again to finish.'
fi
dnb_ui_success "GNOME Shell extensions checked: ${#uuids[@]}."
