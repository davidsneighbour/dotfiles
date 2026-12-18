#!/bin/bash
# shellcheck shell=bash
# Interactive stage (6xx, after all completions): fzf key bindings (Ctrl+T,
# Ctrl+R, Alt+C) and fuzzy completion (**<TAB>).
# https://github.com/junegunn/fzf#setting-up-shell-integration
#
# fzf wraps the completions that already exist for commands such as cd, so it
# must run after partials/completions and the 5xx completion snippets. fzf
# comes from Homebrew, so it also needs 100-brew.sh from the environment stage.
if dnb_optional --command fzf --purpose 'key bindings (Ctrl+T, Ctrl+R, Alt+C) and **<TAB> completion'; then
  eval "$(fzf --bash)"
elif [[ -n "${DNB_VERBOSE}" ]]; then
  dnb_log info "fzf is not installed. Skipping fzf shell integration."
fi
