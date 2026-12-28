# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='uv and Python tools'
STEP_ABOUT='upgrade uv itself and all tools that were installed with "uv tool".'

# Only the standalone installation in ~/.local/bin can upgrade itself.
step_available() {
  [[ "$(command -v uv)" == "${HOME}/.local/bin/uv" ]]
}

step_upgrade() {
  upgrade_run uv self update || return 1
  upgrade_run uv tool upgrade --all
}
