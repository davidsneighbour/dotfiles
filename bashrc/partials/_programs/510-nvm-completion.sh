# shellcheck shell=bash
# Interactive stage (5xx completions): Bash completion for nvm.
if dnb_optional --name nvm --file "${NVM_DIR:-${HOME}/.nvm}/bash_completion" --purpose 'nvm completion'; then
  # shellcheck source=/dev/null disable=SC2154 # set by dnb_optional
  \. "${DNB_OPTIONAL_PATH}"
fi
