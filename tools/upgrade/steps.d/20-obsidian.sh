# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Obsidian'
STEP_ABOUT='install the latest .deb file from GitHub. Obsidian has no APT repository.'
STEP_SUDO='yes'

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
  local download_dir='' status=0

  upgrade_sudo_unlock 'dpkg installs the downloaded Obsidian package for the whole system.' || return 1
  # A private folder: in /tmp itself, another user could replace the file
  # before dpkg installs it as root.
  download_dir="$(mktemp -d "${TMPDIR:-/tmp}/upgrade-obsidian.XXXXXX")" || return 1
  upgrade_run bash "${UPGRADE_ROOT}/configs/installs/50-obsidian.sh" --download-dir="${download_dir}" || status="$?"
  rm -rf -- "${download_dir}"
  return "${status}"
}
