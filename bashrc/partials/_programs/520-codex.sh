#!/bin/bash
# shellcheck shell=bash
# Interactive stage (5xx completions): Bash completion for the codex CLI.
#
# codex is a global npm package, so it is on PATH only after 110-nvm.sh in the
# environment stage. This is why it is here and not in partials/completions.
if dnb_optional --command codex --purpose 'codex completion'; then
  eval "$(codex completion bash)"
elif [[ -n "${DNB_VERBOSE}" ]]; then
  dnb_log info "codex is not installed. Skipping codex completion."
fi
