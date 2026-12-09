#!/bin/bash
# shellcheck shell=bash

# executed by the command interpreter for interactive non-login shells

# Trust Obsidian Local REST API's self-signed cert for Node/Claude Code MCP.
# Only hosts with the Obsidian plugin certificate get this, because Node warns
# on every run when NODE_EXTRA_CA_CERTS points to a missing file.
if [[ -r "${HOME}/.config/obsidian-local-rest-api/cert.pem" ]]; then
  export NODE_EXTRA_CA_CERTS="${HOME}/.config/obsidian-local-rest-api/cert.pem"
fi

# shell environment variables
DNB_IS_INTERACTIVE=1
DNB_NAMESPACE=davidsneighbour
DOTFILES_PATH="${HOME}/.dotfiles"
BASHRC_PATH="${DOTFILES_PATH}/bashrc"
export DNB_IS_INTERACTIVE DNB_NAMESPACE DOTFILES_PATH BASHRC_PATH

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
  dnb_log_capture_start --slug bash/bashrc info 'Shell startup output'
fi

# load the bash configuration
# shellcheck disable=SC1091
if [[ "${DNB_IS_INTERACTIVE}" == "1" ]]; then
  source "${BASHRC_PATH}"/bashrc
fi

# load the bash programs configuration
for FILE in "${BASHRC_PATH}"/partials/_programs/*; do
  # shellcheck disable=SC1090
  [ -f "${FILE}" ] && source "${FILE}"
done
export PLAYWRIGHT_HOST_PLATFORM_OVERRIDE=ubuntu24.04-x64

# opencode
export PATH="${HOME}/.opencode/bin:${PATH}"


# Added by Antigravity CLI installer
export PATH="${HOME}/.local/bin:${PATH}"

# End the startup trace (does nothing when it was not started).
dnb_log_capture_stop
