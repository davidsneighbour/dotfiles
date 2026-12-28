# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Obsidian'
STEP_ABOUT='install the latest .deb file from GitHub. Obsidian has no APT repository.'

step_available() {
  dpkg-query --show obsidian >/dev/null 2>&1
}

step_outdated() {
  local current='' latest=''

  current="$(dpkg-query --show --showformat='${Version}' obsidian)" || return 1
  latest="$(upgrade_github_latest obsidianmd/obsidian-releases)" || return 1
  upgrade_row_if_newer obsidian "${current}" "${latest}"
}

step_upgrade() {
  upgrade_sudo_unlock 'dpkg installs the downloaded Obsidian package for the whole system.' || return 1
  upgrade_run bash "${UPGRADE_ROOT}/configs/installs/50-obsidian.sh"
}
