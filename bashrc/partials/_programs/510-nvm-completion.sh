# shellcheck shell=bash
# Interactive stage (5xx completions): Bash completion for nvm.
if [[ -s "${NVM_DIR:-${HOME}/.nvm}/bash_completion" ]]; then
  # shellcheck source=/dev/null
  \. "${NVM_DIR:-${HOME}/.nvm}/bash_completion"
fi
