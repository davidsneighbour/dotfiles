#!/bin/bash
# Maintain the machine-local runtime; only --update uses the network.
# Log: the shared daily logfile ~/.logs/YYYYMMDD.log (slug node-runtime).
set -eo pipefail

script_dir="$(cd -- "$(dirname -- "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
for library in dnb-core-colors dnb-core-log; do
  # shellcheck disable=SC1090
  source "${script_dir}/../bashrc/lib/00-core/${library}.bash"
done
export DNB_LOG_SLUG='node-runtime'

print_help() {
  printf '%s\n' 'Usage: node-cron.sh --refresh|--update [--verbose] [--exec -- NODE_ARGUMENTS...]' \
    'Refresh ~/.local/bin/node-cron without network access or installation.' \
    '--update checks published LTS releases, installs the latest, and refreshes the link.' \
    '--exec runs the refreshed runtime with the arguments after --.'
}
fail() {
  DNB_LOG_CONSOLE='off' dnb_log error "${*}"
  printf 'node-cron: %s\n' "${*}" >&2
  exit 1
}
refresh=false
update=false
execute=false
verbose=false
while (($#)); do
  case "${1}" in
    --help) print_help; exit 0 ;;
    --refresh) refresh=true ;;
    --update) update=true ;;
    --verbose) verbose=true ;;
    --exec) execute=true ;;
    --) shift; break ;;
    *) print_help >&2; fail "Unknown option: ${1}" ;;
  esac
  shift
done
if [[ "${refresh}" == true && "${update}" == true ]]; then
  fail 'Choose either --refresh or --update.'
fi
if [[ "${refresh}" != true && "${update}" != true ]]; then
  print_help
  exit 1
fi
export NVM_DIR="${NVM_DIR:-${HOME}/.nvm}"
[[ -s "${NVM_DIR}/nvm.sh" ]] || fail "Missing ${NVM_DIR}/nvm.sh. Install NVM first."
# NVM is third-party shell code and does not support nounset.
# shellcheck source=/dev/null
source "${NVM_DIR}/nvm.sh" --no-use || fail 'Could not load nvm.sh.'
command -v nvm >/dev/null || fail 'nvm.sh did not define nvm.'
runtime_dir="${HOME}/.local/bin"
[[ ! -e "${runtime_dir}/node-cron" || -L "${runtime_dir}/node-cron" ]] || fail 'Refusing to replace a non-symlink node-cron.'
# nvm is a shell function, so its output is collected in a file and written
# to the logfile as one entry per command.
output_file="$(mktemp "${TMPDIR:-/tmp}/node-cron.XXXXXX")"
trap 'rm -f -- "${output_file}"' EXIT
log_output() {
  local level="${1}" title="${2}"
  if [[ -s "${output_file}" ]]; then
    dnb_log_stdin "${level}" "${title}" <"${output_file}" || :
  fi
  : >"${output_file}"
}
node_binary=''
if [[ "${update}" == true ]]; then
  printf 'Checking the latest published LTS release. Log: %s\n' "$(dnb_log_file)"
  if ! latest_version="$(nvm version-remote --lts 2>"${output_file}")" || [[ ! "${latest_version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    log_output error '$ nvm version-remote --lts'
    fail "Could not resolve the latest published LTS release. See $(dnb_log_file)"
  fi
  log_output info '$ nvm version-remote --lts'
  printf 'Installing LTS %s if needed.\n' "${latest_version}"
  if ! nvm install "${latest_version}" >"${output_file}" 2>&1; then
    log_output error "\$ nvm install ${latest_version}"
    fail "LTS installation failed; the existing link is unchanged. See $(dnb_log_file)"
  fi
  log_output info "\$ nvm install ${latest_version}"
  if ! node_binary="$(nvm which "${latest_version}" 2>"${output_file}")"; then
    log_output error "\$ nvm which ${latest_version}"
    fail "Could not resolve installed ${latest_version}. See $(dnb_log_file)"
  fi
  log_output info "\$ nvm which ${latest_version}"
else
  # The lts/* alias can point to a patch that is not installed. Resolve installed
  # versions of cached LTS majors as well, without consulting the network.
  candidates=()
  if node_binary="$(nvm which 'lts/*' 2>/dev/null)"; then
    candidates+=("${node_binary}")
  fi
  for alias_file in "${NVM_DIR}"/alias/lts/*; do
    [[ -f "${alias_file}" ]] || continue
    IFS= read -r alias_version <"${alias_file}" || continue
    [[ "${alias_version}" =~ ^v([0-9]+)\. ]] || continue
    if node_binary="$(nvm which "${BASH_REMATCH[1]}" 2>/dev/null)"; then
      candidates+=("${node_binary}")
    fi
  done
  ((${#candidates[@]})) || fail 'No installed LTS Node found. Run node-cron.sh --update.'
  node_binary="$(printf '%s\n' "${candidates[@]}" | sort -V | tail -n 1)"
fi
[[ "${node_binary}" == /* && -f "${node_binary}" && -x "${node_binary}" ]] || fail "Invalid Node executable: ${node_binary}"
mkdir -p "${runtime_dir}"
[[ ! -e "${runtime_dir}/node-cron" || -L "${runtime_dir}/node-cron" ]] || fail 'Refusing to replace a non-symlink node-cron.'
temporary_dir="$(mktemp -d "${runtime_dir}/.node-cron.XXXXXX")"
trap 'rm -rf -- "${temporary_dir}" "${output_file}"' EXIT
ln -s -- "${node_binary}" "${temporary_dir}/node-cron"
mv -Tf -- "${temporary_dir}/node-cron" "${runtime_dir}/node-cron"
DNB_LOG_CONSOLE='off' dnb_log info "node-cron -> ${node_binary}"
if [[ "${execute}" != true || "${verbose}" == true ]]; then
  printf 'node-cron -> %s\n' "${node_binary}"
fi
if [[ "${execute}" == true ]]; then
  rmdir -- "${temporary_dir}"
  rm -f -- "${output_file}"
  trap - EXIT
  exec "${runtime_dir}/node-cron" "$@"
fi
