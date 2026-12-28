# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Ollama'
STEP_ABOUT='run the official installer when there is a new release. It restarts the Ollama service. Models are not changed.'
STEP_SUDO='yes'

step_available() {
  [[ "$(command -v ollama)" == /usr/local/bin/ollama ]]
}

step_outdated() {
  local current='' latest=''

  # When server and client differ, the client version is in the last line.
  current="$(ollama --version 2>&1 | tail -n 1 | upgrade_first_version)" || return 1
  latest="$(upgrade_github_latest ollama/ollama)" || return 1
  upgrade_row_if_newer ollama "${current}" "${latest}"
}

step_upgrade() {
  upgrade_sudo_unlock 'the Ollama installer replaces files in /usr/local and restarts the system service.' || return 1
  upgrade_run "${UPGRADE_ROOT}/bashrc/helpers/fetch-and-run.sh" --url https://ollama.com/install.sh
}
