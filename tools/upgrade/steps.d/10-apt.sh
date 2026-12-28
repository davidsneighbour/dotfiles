# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='APT packages'
STEP_ABOUT='refresh the package lists, then run "apt upgrade" when there are upgrades. It never removes packages.'
STEP_SUDO='yes'

step_available() {
  command -v apt >/dev/null
}

step_refresh() {
  if [[ "${UPGRADE_CHECK_ONLY}" == '1' ]]; then
    dnb_ui_info 'Using the package lists of the last "apt update", because a refresh needs sudo.'
    return 0
  fi
  upgrade_sudo 'APT writes the new package lists to /var/lib/apt, which belongs to root.' \
    apt -o DPkg::Lock::Timeout=120 update
}

# The simulation needs no root and leaves out held packages and packages that
# Ubuntu rolls out in phases, so it lists only what "apt upgrade" installs.
step_outdated() {
  local plan=''

  plan="$(LC_ALL=C apt-get --simulate --with-new-pkgs upgrade)" || return 1
  awk '
    $1 == "Inst" {
      old = "(new)"; new = $3
      if ($3 ~ /^\[/) { old = substr($3, 2, length($3) - 2); new = $4 }
      sub(/^\(/, "", new)
      print $2 "\t" old "\t" new
    }' <<<"${plan}"
}

step_upgrade() {
  local arguments=(-o DPkg::Lock::Timeout=120 upgrade)
  local orphans=''

  [[ "${UPGRADE_YES}" == '1' ]] && arguments+=(--yes)
  upgrade_sudo 'APT installs system packages, which belong to root.' apt "${arguments[@]}" || return 1

  if [[ -e /run/reboot-required ]]; then
    upgrade_notice 'Restart the computer to finish the system upgrade.'
  fi
  orphans="$(LC_ALL=C apt-get --simulate autoremove | grep -c '^Remv ')"
  if ((orphans > 0)); then
    upgrade_notice "${orphans} APT packages are no longer needed. Review and remove them: sudo apt autoremove"
  fi
  return 0
}
