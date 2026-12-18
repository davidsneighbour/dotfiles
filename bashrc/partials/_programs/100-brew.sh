# shellcheck shell=bash
# Environment stage (1xx): put Homebrew on PATH and export its variables.
if dnb_optional --name homebrew --executable /home/linuxbrew/.linuxbrew/bin/brew \
  --purpose 'Homebrew on PATH (fzf, gum, gh, and more)'; then
  # shellcheck disable=SC2154 # set by dnb_optional
  eval "$("${DNB_OPTIONAL_PATH}" shellenv bash)"
fi
