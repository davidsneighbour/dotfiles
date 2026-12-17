#!/bin/bash
# shellcheck shell=bash

# Bash completion for the codex CLI.
#
# This file is in _programs and not in partials/completions on purpose: codex
# is a global npm package, so it is on PATH only after 110-nvm.sh selects the
# Node version. partials/completions loads before that, and a fresh login shell
# then fails with "codex: command not found". The 130- prefix makes this file
# run after 110-nvm.sh.
if dnb_is_interactive; then
  if command -v codex >/dev/null 2>&1; then
    eval "$(codex completion bash)"
  elif [[ -n "${DNB_VERBOSE}" ]]; then
    dnb_log info "codex is not installed. Skipping codex completion."
  fi
fi
