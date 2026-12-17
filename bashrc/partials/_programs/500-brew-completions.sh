# shellcheck shell=bash
# Interactive stage (5xx completions): load the Bash completions that Homebrew
# packages install (gh, gum, glow, ...).
#
# Homebrew links them into etc/bash_completion.d, but nothing else sources
# that folder. Keep them there instead of copying them into
# partials/_completions: they link to versioned package files and change with
# each `brew upgrade`. dnb_auto_source skips the folder when it is missing.
dnb_auto_source "${HOMEBREW_PREFIX:-/home/linuxbrew/.linuxbrew}/etc/bash_completion.d"
