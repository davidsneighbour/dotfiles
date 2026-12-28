# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Starship prompt'
STEP_ABOUT='run the official installer when there is a new release.'
STEP_SUDO='yes'

step_available() {
  [[ "$(command -v starship)" == /usr/local/bin/starship ]]
}

step_outdated() {
  local current='' latest=''

  current="$(starship --version | upgrade_first_version)" || return 1
  latest="$(upgrade_github_latest starship/starship)" || return 1
  upgrade_row_if_newer starship "${current}" "${latest}"
}

step_upgrade() {
  upgrade_sudo_unlock 'the Starship installer replaces /usr/local/bin/starship, which belongs to root.' || return 1
  # FORCE answers the installer question; fetch-and-run.sh passes no arguments.
  FORCE=1 BIN_DIR=/usr/local/bin upgrade_run \
    "${UPGRADE_ROOT}/bashrc/helpers/fetch-and-run.sh" --url https://starship.rs/install.sh
}
