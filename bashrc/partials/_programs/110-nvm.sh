# shellcheck shell=bash
# Environment stage (1xx): load nvm (node and npm).
export NVM_DIR="${HOME}/.nvm"

# A login shell runs this stage twice: from .profile and again from bashrc.
# nvm.sh takes about 0.1 s, so load it only once per shell process. On the
# second run, put the active Node version in front of PATH again, because
# bashrc has prepended Homebrew and its own folders since then.
if declare -F nvm >/dev/null; then
  if [[ -n "${NVM_BIN:-}" && -d "${NVM_BIN}" ]]; then
    PATH="${NVM_BIN}:${PATH}"
    export PATH
  fi
elif [[ -s "${NVM_DIR}/nvm.sh" ]]; then
  # shellcheck source=/dev/null
  \. "${NVM_DIR}/nvm.sh"
fi

# Use the version from a .nvmrc file in the start folder, if there is one.
if dnb_is_interactive && declare -F nvm >/dev/null; then
  nvm use --silent >/dev/null 2>&1
fi
