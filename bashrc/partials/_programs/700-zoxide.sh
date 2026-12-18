# shellcheck shell=bash
# Interactive stage (7xx integrations): zoxide (`z` to jump to folders).
if dnb_optional --command zoxide --purpose 'z to jump to folders'; then
  eval "$(zoxide init bash)"
elif [[ -n "${DNB_VERBOSE}" ]]; then
  dnb_log info "zoxide is not installed. Skipping zoxide initialization."
fi
