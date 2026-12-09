#!/bin/bash
# shellcheck shell=bash

# executed by the command interpreter for non-interactive login shells

# shell environment variables
DNB_IS_INTERACTIVE=0
DOTFILES_PATH="${HOME}/.dotfiles"
BASHRC_PATH="${DOTFILES_PATH}/bashrc"

# set to 0 or 1 to regulate verbosity
export DNB_VERBOSE=1

# load the library functions
for FILE in "${BASHRC_PATH}"/lib/*/*.bash; do
  # shellcheck disable=SC1090
  [[ -f "${FILE}" && -r "${FILE}" ]] && source "${FILE}"
done

# Startup trace: with DNB_VERBOSE above 1, the startup output also goes to the
# shared daily logfile (~/.logs/YYYYMMDD.log) as one entry.
if [[ ${DNB_VERBOSE:-0} -gt 1 ]]; then
  dnb_log_capture_start --slug bash/profile info 'Shell startup output'
fi

# load the bash configuration
# shellcheck disable=SC1091
if [[ "${DNB_IS_INTERACTIVE}" == "1" ]]; then
  source "${BASHRC_PATH}"/bashrc
fi

# load the bash programs configuration
for FILE in "${BASHRC_PATH}"/partials/_programs/*; do
  # shellcheck disable=SC1090
  [[ -f "${FILE}" && -r "${FILE}" ]] && source "${FILE}"
done

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh" # This loads nvm


# Added by Antigravity CLI installer
export PATH="/home/patrick/.local/bin:$PATH"

# End the startup trace (does nothing when it was not started).
dnb_log_capture_stop
