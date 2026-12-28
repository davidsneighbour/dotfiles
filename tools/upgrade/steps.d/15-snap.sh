# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Snap packages'
STEP_ABOUT='refresh all snaps. APT does not upgrade snaps.'
STEP_SUDO='yes'

step_available() {
  command -v snap >/dev/null
}

step_outdated() {
  local installed='' pending=''

  installed="$(snap list 2>/dev/null)" || return 1
  pending="$(snap refresh --list 2>/dev/null)" || return 1
  awk '
    NR == FNR { current[$1] = $2; next }
    FNR > 1 && NF { print $1 "\t" current[$1] "\t" $2 }
  ' <(printf '%s\n' "${installed}") <(printf '%s\n' "${pending}")
}

step_upgrade() {
  upgrade_sudo 'snapd installs snaps for all users of this computer.' snap refresh
}
