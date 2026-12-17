# shellcheck shell=bash
eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv bash)"

# Load the Bash completions that Homebrew packages install (gh, gum, glow, ...).
# Homebrew links them into etc/bash_completion.d, but nothing else sources
# that folder. Keep them there instead of copying them into
# partials/_completions: they link to versioned package files and change with
# each `brew upgrade`. dnb_auto_source skips the folder when it is missing.
if dnb_is_interactive; then
  dnb_auto_source "${HOMEBREW_PREFIX:-/home/linuxbrew/.linuxbrew}/etc/bash_completion.d"
fi
