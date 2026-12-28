# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Claude Code'
STEP_ABOUT='run the built-in updater.'

step_available() {
  command -v claude >/dev/null
}

step_upgrade() {
  upgrade_run claude update
}
