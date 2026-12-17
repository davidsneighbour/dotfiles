#!/bin/bash
# shellcheck shell=bash

# https://github.com/junegunn/fzf#setting-up-shell-integration
# fzf key bindings (Ctrl+T, Ctrl+R, Alt+C) and fuzzy completion (**<TAB>).
#
# This file is in _programs and not in _topical on purpose: bashrc/bashrc
# sources the _topical partials before _programs/100-brew.sh adds Homebrew to
# PATH. fzf comes from Homebrew, so in a fresh login shell `command -v fzf`
# fails in _topical and the integration is skipped. The 120- prefix makes this
# file run after 100-brew.sh.
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --bash)"
elif [[ -n "${DNB_VERBOSE}" ]]; then
  dnb_log info "fzf is not installed. Skipping fzf shell integration."
fi
