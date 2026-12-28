# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Flatpak applications and runtimes'
STEP_ABOUT='check and update user and default system Flatpak applications and runtimes. System updates may request desktop authorisation.'

step_available() {
  command -v flatpak >/dev/null
}

# Query installed and available refs separately for each installation. Use
# commit IDs when versions are unavailable or unchanged (runtime rebuilds).
step_outdated() {
  local scope='' installed='' pending=''

  for scope in user system; do
    installed="$(LC_ALL=C flatpak list "--${scope}" --all --columns=ref,version,active)" || return 1
    [[ -n "${installed}" ]] || continue
    pending="$(LC_ALL=C flatpak remote-ls "--${scope}" --all --updates --columns=ref,version,commit)" || return 1
    awk -F '\t' -v scope="${scope}" '
      NR == FNR { version[$1] = $2; commit[$1] = $3; next }
      $1 in version {
        old = version[$1]; new = $2
        if (old == "" || new == "" || old == new) {
          old = commit[$1]; new = $3
        }
        printf "%s (%s)\t%s\t%s\n", $1, scope, (old == "" ? "?" : old), (new == "" ? "?" : new)
      }' <(printf '%s\n' "${installed}") <(printf '%s\n' "${pending}") || return 1
  done
}

step_upgrade() {
  local arguments=(update)

  [[ "${UPGRADE_YES}" == '1' ]] && arguments+=(--assumeyes)
  upgrade_run flatpak "${arguments[@]}"
}
