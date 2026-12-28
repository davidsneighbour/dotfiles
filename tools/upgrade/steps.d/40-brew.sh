# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Homebrew packages'
STEP_ABOUT='update Homebrew itself, then upgrade its packages. Pinned packages stay as they are.'

step_available() {
  command -v brew >/dev/null
}

step_refresh() {
  upgrade_run brew update
}

step_outdated() {
  local report=''

  report="$(HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --json=v2)" || return 1
  jq -r '
    (.formulae + .casks)[]
    | select(.pinned != true)
    | [.name, (.installed_versions | if type == "array" then join(", ") else . end), .current_version]
    | @tsv' <<<"${report}"
}

step_upgrade() {
  local arguments=(upgrade)

  [[ "${UPGRADE_YES}" == '1' ]] && arguments+=(--yes)
  HOMEBREW_NO_AUTO_UPDATE=1 upgrade_run brew "${arguments[@]}"
}
