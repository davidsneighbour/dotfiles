#!/bin/bash
#
# The AI tool config files that live in the protected folder (the vault) are still
# symlinks: ~/.claude/settings.json and ~/.codex/config.toml. Claude Code and
# Codex can replace a symlink with a regular file when they save settings;
# after that, changes no longer reach the repository.
#
# Exit status:
#   0  all links point into the protected folder
#   1  a link is missing, points elsewhere (running "dotfiles ai" fixes it),
#      or its target does not exist (for example while the vault is locked)
#   3  a regular file replaced a link; it holds changes that are not in the
#      repository, so the "dotfiles" helper refuses to run until it is merged
#      by hand (Dotbot itself would also stop there, because of force: false)

# Checks run through system-checkup, which exports SYSTEM_CHECKUP_DIR.
: "${SYSTEM_CHECKUP_DIR:?run this check with: system-checkup --check <name>}"

REPO_ROOT="$(cd -- "${SYSTEM_CHECKUP_DIR}/../.." && pwd -P)"
PROTECTED_ROOT="${REPO_ROOT}/protected/ai-configs"

# Link, then the path below protected/ai-configs it must resolve to. The links
# come from configs/dotbot/config.ai.yaml.
EXPECTED_LINKS=(
  "${HOME}/.claude/settings.json:claude/settings.json"
  "${HOME}/.codex/config.toml:codex/config.toml"
)

rc=0
missing_target=0
for entry in "${EXPECTED_LINKS[@]}"; do
  link="${entry%%:*}"
  target="${PROTECTED_ROOT}/${entry#*:}"
  display="${link/#"${HOME}"/\~}"
  if [[ -e "${link}" && ! -L "${link}" ]]; then
    printf '%s is a regular file, expected a link to %s\n' "${display}" "${target}"
    rc=3
  elif [[ ! -L "${link}" ]]; then
    printf '%s does not exist\n' "${display}"
    [[ "${rc}" -eq 0 ]] && rc=1
  elif [[ ! -e "${link}" ]]; then
    # readlink -f prints nothing for a missing target, so compare only
    # targets that exist.
    printf '%s points to %s, which does not exist (is the vault unlocked?)\n' "${display}" "$(readlink -- "${link}")"
    missing_target=1
    [[ "${rc}" -eq 0 ]] && rc=1
  elif [[ "$(readlink -f -- "${link}")" != "$(readlink -f -- "${target}")" ]]; then
    printf '%s points to %s, expected %s\n' "${display}" "$(readlink -- "${link}")" "${target}"
    [[ "${rc}" -eq 0 ]] && rc=1
  fi
done

if [[ "${rc}" -eq 3 ]]; then
  printf 'Fix: merge the regular file into the repository copy (diff <file> <repository file>), then delete it and run "dotfiles ai"\n'
elif [[ "${missing_target}" -eq 1 ]]; then
  printf 'Fix: unlock the vault "protected" in Cryptomator; if it is unlocked, run "dotfiles ai"\n'
elif [[ "${rc}" -ne 0 ]]; then
  printf 'Fix: run "dotfiles ai" to restore the links\n'
else
  resolved="$(readlink -f -- "${PROTECTED_ROOT}")"
  printf 'All %s AI config links point into %s (%s)\n' "${#EXPECTED_LINKS[@]}" "${PROTECTED_ROOT/#"${HOME}"/\~}" "${resolved/#"${HOME}"/\~}"
fi
exit "${rc}"
