#!/bin/bash
# shellcheck shell=bash

if [[ -f "${HOME}/.profile" ]]; then
  # shellcheck disable=SC1091  # ignore, this is checked for existence before sourcing
  source "${HOME}/.profile"
fi

if [[ -f "${HOME}/.bashrc" ]]; then
  # shellcheck disable=SC1091  # ignore, this is checked for existence before sourcing
  source "${HOME}/.bashrc"
fi

# Do not add PATH changes here: ~/.profile and ~/.bashrc run
# partials/_programs/130-user-paths.sh for installer PATH lines.
