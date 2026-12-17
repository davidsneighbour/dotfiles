#!/bin/bash
# shellcheck shell=bash

# executed by the command interpreter for non-interactive login shells

# shell environment variables
# shellcheck disable=SC2034 # read by dnb_is_interactive in the _programs snippets
DNB_IS_INTERACTIVE=0
DOTFILES_PATH="${HOME}/.dotfiles"
BASHRC_PATH="${DOTFILES_PATH}/bashrc"

# set to 0 or 1 to regulate verbosity
export DNB_VERBOSE=1

# load the library functions (the marker stops ~/.bashrc from loading them
# again in the same login shell)
for FILE in "${BASHRC_PATH}"/lib/*/*.bash; do
  # shellcheck disable=SC1090
  [[ -f "${FILE}" && -r "${FILE}" ]] && source "${FILE}"
done
__DNB_LIB_LOADED=1

# Startup trace: with DNB_VERBOSE above 1, the startup output also goes to the
# shared daily logfile (~/.logs/YYYYMMDD.log) as one entry.
if [[ ${DNB_VERBOSE:-0} -gt 1 ]]; then
  dnb_log_capture_start --slug bash/profile info 'Shell startup output'
fi

# Environment stage only: _programs/1* (Homebrew, nvm, cargo, user tool
# folders). The interactive stage _programs/[2-9]* runs from bashrc.
# Installers that append PATH lines to this file belong in
# partials/_programs/130-user-paths.sh.
dnb_auto_source "${BASHRC_PATH}/partials/_programs" "1*"

# End the startup trace (does nothing when it was not started).
dnb_log_capture_stop
