# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Global npm packages'
STEP_ABOUT='upgrade npm and the global packages of the default Node.js version. Linked local packages stay as they are.'

step_available() {
  [[ -s "${NVM_DIR:-${HOME}/.nvm}/nvm.sh" ]]
}

step_outdated() {
  local report='' rows='' name='' current='' latest=''

  upgrade_load_nvm || return 1
  # npm exits with 1 when packages are outdated, so look at the report instead.
  report="$(npm outdated --global --json)" || :
  rows="$(jq -r '
    if has("error") then error(.error.summary // "npm outdated failed") else . end
    | to_entries[]
    | .key as $name
    | (.value | if type == "array" then .[] else . end)
    | [$name, .current // "0", .latest] | @tsv' <<<"${report:-null}")" || return 1
  while IFS=$'\t' read -r name current latest; do
    [[ -n "${name}" ]] && upgrade_row_if_newer "${name}" "${current}" "${latest}"
  done <<<"${rows}"
  return 0
}

step_upgrade() {
  local pending='' name='' latest='' packages=()

  upgrade_load_nvm || return 1
  pending="$(step_outdated)" || return 1
  # npm first and alone, so that the new version installs the other packages.
  while IFS=$'\t' read -r name _ latest; do
    if [[ "${name}" == 'npm' ]]; then
      upgrade_run npm install --global "npm@${latest}" || return 1
    else
      packages+=("${name}@${latest}")
    fi
  done <<<"${pending}"
  if [[ "${#packages[@]}" -gt 0 ]]; then
    upgrade_run npm install --global "${packages[@]}" || return 1
  fi
  return 0
}
