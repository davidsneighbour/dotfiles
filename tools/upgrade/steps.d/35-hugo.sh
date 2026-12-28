# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Hugo'
STEP_ABOUT='download the latest Hugo with hugov and link it as "hugo".'
# No STEP_SUDO, although the step can use sudo: the hugo binary is writable
# without root, so sudo must forget the password before hugo runs.

# Print the hugov script that manages the active hugo binary: hugov links
# hugo to <hugov folder>/executables/hugo-<version>.
hugov_path() {
  local binary=''

  binary="$(readlink -f -- "$(command -v hugo)")" || return 1
  [[ "${binary}" == */executables/hugo-* ]] || return 1
  printf '%s\n' "${binary%/executables/*}/hugov"
}

step_available() {
  local script=''

  script="$(hugov_path)" && [[ -x "${script}" ]]
}

step_outdated() {
  local current='' latest=''

  current="$(hugo version | upgrade_first_version)" || return 1
  latest="$(upgrade_github_latest gohugoio/hugo)" || return 1
  upgrade_row_if_newer hugo "${current}" "${latest}"
}

step_upgrade() {
  local bin_dir='' current='' script='' status=0

  script="$(hugov_path)" || return 1
  bin_dir="$(dirname -- "$(command -v hugo)")"
  current="$(hugo version | upgrade_first_version)" || return 1
  if [[ ! -w "${bin_dir}" ]]; then
    upgrade_sudo_unlock "hugov changes the link ${bin_dir}/hugo, which belongs to root." || return 1
  fi
  # Do not look for missing versions that are older than the active one.
  HUGOV_STOP_VERSION="v${current}" upgrade_run "${script}" --update --bindir "${bin_dir}" || status="$?"
  # The check after the upgrade runs the downloaded binary.
  upgrade_sudo_forget
  return "${status}"
}
