# shellcheck shell=bash disable=SC2154 # the runner sets the UPGRADE_ variables
#
# Shared helpers for the step files in steps.d/. The runner loads this file
# together with the terminal UI library; steps do not source it themselves.
#
# Variables for steps:
#   UPGRADE_ROOT        repository root
#   UPGRADE_CHECK_ONLY  1 with --check: install nothing, do not use sudo
#   UPGRADE_YES         1 with --yes: package managers must not ask questions
#   UPGRADE_SUDO_USED   file that exists when a step has used sudo
#   UPGRADE_NOTICES     file that collects the notices for the end of the run

# upgrade_run COMMAND [ARG ...]
#
# Show a command, then run it. Its stdout goes to stderr, because stdout of
# `upgrade` carries only the summary.
upgrade_run() {
  local muted='' reset=''

  dnb_ui_style_code muted muted --fd 2
  dnb_ui_style_code reset reset --fd 2
  printf '%s$ %s%s\n' "${muted}" "${*}" "${reset}" >&2
  "$@" >&2
}

# upgrade_sudo_unlock REASON
#
# Say why administrator rights are needed, then let sudo ask for the password
# when it does not remember it. Call it directly only before a program that
# runs sudo itself; otherwise use upgrade_sudo. The reason is also printed
# with --quiet: a password prompt must never come without an explanation.
upgrade_sudo_unlock() {
  local reason="${1:?reason required}"
  local accent='' reset='' user=''

  user="$(id -un)"
  : >"${UPGRADE_SUDO_USED}"
  dnb_ui_style_code accent warning --fd 2
  dnb_ui_style_code reset reset --fd 2
  printf '%sAdministrator rights (sudo) are needed:%s %s\n' "${accent}" "${reset}" "${reason}" >&2

  if sudo -n -v 2>/dev/null; then
    printf '  sudo does not need the password again at the moment.\n' >&2
    return 0
  fi
  if ! { : </dev/tty; } 2>/dev/null; then
    dnb_ui_error 'sudo needs a password, but there is no terminal to ask for it.'
    return 1
  fi
  printf '  Enter the login password of "%s", not a separate root password. Only sudo reads it.\n' "${user}" >&2
  sudo -v
}

# upgrade_sudo REASON COMMAND [ARG ...]
#
# Explain, unlock sudo, and run COMMAND as root.
upgrade_sudo() {
  local reason="${1:?reason required}"

  shift
  upgrade_sudo_unlock "${reason}" || return
  upgrade_run sudo "$@"
}

# upgrade_sudo_forget
#
# Make sudo forget the password, also when it was entered before this run. The
# runner calls this before steps without STEP_SUDO, and at the end when a step
# used sudo, so that install scripts of third-party packages cannot become root
# without a prompt. With --check nothing is installed, so sudo stays untouched.
upgrade_sudo_forget() {
  rm -f -- "${UPGRADE_SUDO_USED}"
  [[ "${UPGRADE_CHECK_ONLY}" != '1' ]] || return 0
  command -v sudo >/dev/null || return 0
  sudo -k
}

# upgrade_verbose TEXT
#
# Print a detail with --verbose only.
upgrade_verbose() {
  [[ "${DNB_VERBOSE:-}" == '1' ]] || return 0
  dnb_ui_info "${1}"
}

# upgrade_notice TEXT
#
# Remember something the user must do. The runner shows it after the summary.
upgrade_notice() {
  printf '%s\n' "${1}" >>"${UPGRADE_NOTICES}"
}

# upgrade_row NAME CURRENT NEW
#
# Print one line for step_outdated.
upgrade_row() {
  printf '%s\t%s\t%s\n' "${1}" "${2:-?}" "${3:-?}"
}

# upgrade_row_if_newer NAME CURRENT NEW
#
# Print the line only when NEW is a higher version than CURRENT.
upgrade_row_if_newer() {
  if dpkg --compare-versions "${3#v}" gt "${2#v}"; then
    upgrade_row "${1}" "${2#v}" "${3#v}"
  fi
}

# upgrade_first_version
#
# Print the first X.Y.Z version found on stdin. Fails when there is none.
upgrade_first_version() {
  local text=''

  text="$(cat)"
  [[ "${text}" =~ [0-9]+\.[0-9]+\.[0-9]+ ]] || return 1
  printf '%s\n' "${BASH_REMATCH[0]}"
}

# upgrade_github_latest OWNER/REPOSITORY
#
# Print the version of the latest full release (never a pre-release). It
# follows the web redirect, so it does not use the GitHub API rate limit.
upgrade_github_latest() {
  local url=''

  url="$(curl -fsSLI --max-time 30 -o /dev/null -w '%{url_effective}' \
    "https://github.com/${1}/releases/latest")" || return 1
  if [[ ! "${url##*/}" =~ ^v?[0-9]+(\.[0-9]+)+$ ]]; then
    dnb_ui_error "No release version found for ${1}."
    return 1
  fi
  printf '%s\n' "${url##*/}"
}

# upgrade_load_nvm
#
# Load nvm and activate the default Node version, whatever version the
# calling shell uses. nvm does not support `set -u`, so this turns it off for
# the step (each step runs in its own subshell).
upgrade_load_nvm() {
  set +u
  export NVM_DIR="${NVM_DIR:-${HOME}/.nvm}"
  # shellcheck source=/dev/null
  source "${NVM_DIR}/nvm.sh" --no-use || return 1
  nvm use default >/dev/null
}
