# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Firmware'
STEP_ABOUT='install firmware updates for the devices of this computer with fwupd. It always asks first, also with --yes.'

step_available() {
  command -v fwupdmgr >/dev/null
}

step_refresh() {
  local status=0

  upgrade_run fwupdmgr refresh || status="$?"
  # 2 means "nothing to do": the metadata is recent.
  ((status == 0 || status == 2))
}

step_outdated() {
  local report='' status=0

  report="$(fwupdmgr get-updates --json 2>/dev/null)" || status="$?"
  ((status == 0 || status == 2)) || return 1
  jq -r '.Devices[]? | [.Name, .Version // "?", .Releases[0].Version // "?"] | @tsv' <<<"${report:-null}"
}

step_upgrade() {
  dnb_ui_info 'fwupd can open a system dialog for the login password, because it writes to device firmware.'
  upgrade_run fwupdmgr update || return 1
  upgrade_notice 'Some firmware updates are completed only by a restart.'
}
