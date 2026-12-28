# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='VS Code extensions'
STEP_ABOUT='upgrade the installed extensions. APT upgrades VS Code itself.'

step_available() {
  command -v code >/dev/null
}

step_upgrade() {
  upgrade_run code --update-extensions
}
