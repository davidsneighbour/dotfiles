# shellcheck shell=bash
# Interactive stage (9xx prompt, always last): Starship prompt.
# The prompt wraps PROMPT_COMMAND, so it runs after all other integrations.
# See https://starship.rs/config
export STARSHIP_CACHE="${HOME}/.cache/starship"
export STARSHIP_CONFIG="${HOME}/.config/starship.toml"

# Initialise once per shell, even when a parent exported the old marker.
if [[ "${BASHRC_LOADED_PID:-}" != "${BASHPID}" ]]; then
  BASHRC_LOADED_PID="${BASHPID}"
  export -n BASHRC_LOADED_PID
  if dnb_optional --command starship --purpose 'prompt'; then
    eval "$(starship init bash)"
  elif [[ -n "${DNB_VERBOSE}" ]]; then
    dnb_log info "Starship is not installed. Skipping prompt setup."
  fi
else
  if [[ -n "${DNB_VERBOSE}" ]]; then
    dnb_log info "Skipping Starship initialization on sourced .bashrc"
  fi
fi
