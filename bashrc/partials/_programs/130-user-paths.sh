# shellcheck shell=bash
# Environment stage (1xx): user tool folders that must come first in PATH.
#
# Installers add these lines to .bashrc, .profile, or .bash_profile (opencode,
# Antigravity CLI). Keep them here instead, so that they run once per stage and
# before bashrc cleans up PATH. Later folders in the list come first in PATH.
for _dnb_user_path in "${HOME}/.opencode/bin" "${HOME}/.local/bin"; do
  if [[ -d "${_dnb_user_path}" ]]; then
    PATH="${_dnb_user_path}:${PATH}"
  fi
done
unset _dnb_user_path
export PATH
