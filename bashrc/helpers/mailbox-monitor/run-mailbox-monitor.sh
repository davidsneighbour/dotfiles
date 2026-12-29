#!/bin/bash

set -Eeuo pipefail

show_help() {
  cat <<'EOF'
Run the mailbox quota monitor.

Options:
  --env-file FILE       Environment file to source. Default: .env beside this wrapper
  --script FILE         Monitor script path. Default: ./monitor-mailboxes.mjs
  --working-dir DIR     Working directory. Default: script directory
  --wait SECONDS        Wait up to SECONDS for the SSH key (in the protected
                        vault) and the mail server. Default: 0, do not wait.
                        Without a readable key at the end of the wait, the
                        check is skipped with exit status 0.
  --help                Show this help.

Examples:
  ./run-mailbox-monitor.sh --env-file ~/.env
  ./run-mailbox-monitor.sh --wait 1800
EOF
}

load_env() {
  local env_file=""

  while (($#)); do
    case "$1" in
      --env-file)
        env_file="${2:-}"
        shift 2
        ;;
      --help)
        cat <<'EOF'
load_env

Options:
  --env-file FILE       Environment file to source.
  --help                Show this help.
EOF
        return 0
        ;;
      *)
        echo "Unknown load_env option: $1" >&2
        return 2
        ;;
    esac
  done

  if [[ -z "${env_file}" ]]; then
    echo "load_env requires --env-file" >&2
    return 2
  fi

  if [[ -f "${env_file}" ]]; then
    set -a
    # shellcheck source=/dev/null
    source "${env_file}"
    set +a
  else
    echo "Configuration file not found: ${env_file}. Use --env-file FILE to select the monitor configuration." >&2
    return 2
  fi
}

# Read one byte: a disconnected FUSE mount can still pass a plain -e or -r test.
ssh_key_readable() {
  timeout 5 head -c 1 -- "${1}" >/dev/null 2>&1
}

# The host and port come from ssh, so aliases in the SSH configuration work.
ssh_server_reachable() {
  local config="" host="" port=""

  config="$(timeout 5 ssh -G -- "${1}" 2>/dev/null)" || return 1
  host="$(awk '$1 == "hostname" { print $2; exit }' <<<"${config}")"
  port="$(awk '$1 == "port" { print $2; exit }' <<<"${config}")"
  # shellcheck disable=SC2016 # The inner Bash expands its own arguments.
  timeout 5 /bin/bash -c 'exec 3<>"/dev/tcp/${1}/${2}"' mailbox-monitor "${host}" "${port}" 2>/dev/null
}

# Wait for the SSH key, then for the mail server. Returns 1 only when the key is
# still unavailable: a server that stays unreachable is a real failure, which
# the monitor itself reports.
wait_for_access() {
  local deadline=$((SECONDS + ${1}))
  local ssh_key="${MAILBOX_MONITOR_SSH_KEY:-${HOME}/.ssh/id_ed25519}"
  local ssh_target="${MAILBOX_MONITOR_SSH_TARGET:-}"

  # The monitor accepts a leading ~ in the key path, so accept it here too.
  ssh_key="${ssh_key/#\~/${HOME}}"

  until ssh_key_readable "${ssh_key}"; do
    if ((SECONDS >= deadline)); then
      "${BASH_SOURCE[0]%/*}/../dnb-log" --slug mailbox-monitor --level warn --verbose \
        --message "Skipped: SSH key ${ssh_key} is not readable after ${1} seconds. Unlock the vault \"protected\" in Cryptomator."
      return 1
    fi
    sleep 10
  done

  # Without a target, the monitor reports the missing setting.
  [[ -n "${ssh_target}" ]] || return 0
  until ssh_server_reachable "${ssh_target}"; do
    ((SECONDS < deadline)) || return 0
    sleep 10
  done
}

run_monitor() {
  local script=""
  local working_dir=""

  while (($#)); do
    case "$1" in
      --script)
        script="${2:-}"
        shift 2
        ;;
      --working-dir)
        working_dir="${2:-}"
        shift 2
        ;;
      --help)
        cat <<'EOF'
run_monitor

Options:
  --script FILE         Monitor script path.
  --working-dir DIR     Working directory.
  --help                Show this help.
EOF
        return 0
        ;;
      *)
        echo "Unknown run_monitor option: $1" >&2
        return 2
        ;;
    esac
  done

  if [[ -z "${script}" ]]; then
    echo "run_monitor requires --script" >&2
    return 2
  fi

  if [[ -z "${working_dir}" ]]; then
    echo "run_monitor requires --working-dir" >&2
    return 2
  fi

  local node_bin="${MAILBOX_MONITOR_NODE_BIN:-}"
  if [[ -z "${node_bin}" ]]; then
    if ! node_bin="$(command -v node)"; then
      node_bin=""
    fi
    if [[ -z "${node_bin}" && -r "${HOME}/.nvm/nvm.sh" ]]; then
      node_bin="$(/bin/bash -c 'source "${1}" --no-use && nvm which default' mailbox-monitor "${HOME}/.nvm/nvm.sh")" || {
        echo "Cannot resolve the installed nvm default. Set MAILBOX_MONITOR_NODE_BIN to an executable Node path." >&2
        return 2
      }
    fi
  fi
  if [[ -z "${node_bin}" ]] || ! command -v "${node_bin}" >/dev/null 2>&1; then
    echo "Node is unavailable. Correct MAILBOX_MONITOR_NODE_BIN, install an nvm default, or add Node to PATH." >&2
    return 2
  fi

  cd "${working_dir}"
  "${node_bin}" "${script}"
}

main() {
  local env_file=""
  local script_dir=""
  local script_file="monitor-mailboxes.mjs"
  local working_dir=""
  local wait_seconds=0

  script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
  working_dir="${script_dir}"
  env_file="${script_dir}/.env"

  while (($#)); do
    case "$1" in
      --env-file)
        env_file="${2:-}"
        shift 2
        ;;
      --script)
        script_file="${2:-}"
        shift 2
        ;;
      --working-dir)
        working_dir="${2:-}"
        shift 2
        ;;
      --wait)
        wait_seconds="${2:-}"
        if [[ ! "${wait_seconds}" =~ ^(0|[1-9][0-9]{0,5})$ ]]; then
          echo "--wait requires a number of seconds" >&2
          show_help >&2
          return 2
        fi
        shift 2
        ;;
      --help)
        show_help
        return 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        show_help >&2
        return 2
        ;;
    esac
  done

  load_env --env-file "${env_file}"
  if ((wait_seconds > 0)) && ! wait_for_access "${wait_seconds}"; then
    return 0
  fi
  run_monitor --script "${script_file}" --working-dir "${working_dir}"
}

main "$@"
