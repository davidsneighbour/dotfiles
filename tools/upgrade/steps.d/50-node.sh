# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Node.js and nvm'
STEP_ABOUT='upgrade nvm, install the latest released Node.js (no alpha or other pre-release), make it the default, and move the global packages to it.'

NVM_REPOSITORY='https://github.com/nvm-sh/nvm.git'

step_available() {
  [[ -s "${NVM_DIR:-${HOME}/.nvm}/nvm.sh" ]]
}

latest_nvm_tag() {
  local tags=''

  tags="$(git ls-remote --tags --refs "${NVM_REPOSITORY}")" || return 1
  awk -F/ '$NF ~ /^v[0-9]+\.[0-9]+\.[0-9]+$/ { print $NF }' <<<"${tags}" | sort -V | tail -n 1
}

# Print the latest remote version for the given nvm selector; fail when it is
# not a plain release version.
latest_node() {
  local version=''

  version="$(nvm version-remote "$@")" || return 1
  [[ "${version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
  printf '%s\n' "${version}"
}

step_outdated() {
  local latest='' runtime="${HOME}/.local/bin/node-cron"

  upgrade_load_nvm || return 1
  latest="$(latest_nvm_tag)" || return 1
  upgrade_row_if_newer nvm "$(nvm --version)" "${latest}"
  latest="$(latest_node node)" || return 1
  upgrade_row_if_newer 'node (default)' "$(nvm version default)" "${latest}"
  # The LTS runtime for cron jobs exists only on some machines.
  if [[ -x "${runtime}" ]]; then
    latest="$(latest_node --lts)" || return 1
    upgrade_row_if_newer 'node (LTS for cron)' "$("${runtime}" --version)" "${latest}"
  fi
  return 0
}

step_upgrade() {
  local pending='' tag='' updater="${UPGRADE_ROOT}/configs/workspace/npm/cron-node-update.sh"

  upgrade_load_nvm || return 1
  pending="$(step_outdated)" || return 1

  if grep -q $'^nvm\t' <<<"${pending}"; then
    tag="$(latest_nvm_tag)" || return 1
    upgrade_run git -C "${NVM_DIR}" fetch --quiet "${NVM_REPOSITORY}" "refs/tags/${tag}:refs/tags/${tag}" || return 1
    upgrade_run git -C "${NVM_DIR}" -c advice.detachedHead=false checkout --quiet "${tag}" || return 1
  fi
  if grep -q '^node (default)' <<<"${pending}"; then
    upgrade_run bash "${updater}" || return 1
    upgrade_notice 'Open terminals still use the old Node.js. Run "nvm use default" there, or open a new terminal.'
  fi
  if grep -q '^node (LTS' <<<"${pending}"; then
    upgrade_run bash "${updater}" --lts || return 1
  fi
  return 0
}
