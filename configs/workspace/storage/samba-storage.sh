#!/bin/bash
#
# samba-storage.sh - share the storage drive (/mnt/storage) over Samba (SMB).
#
# Installs Samba, copies samba-storage.conf to /etc/samba/storage.conf,
# includes it from /etc/samba/smb.conf, checks the configuration with
# testparm, adds the Samba password of the share user, and starts smbd.
# Every step is idempotent: run it again after a change to the share file.
# See README.md in this folder.

set -Eeuo pipefail

SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
SCRIPT_DIR="${SCRIPT_PATH%/*}"
SCRIPT_NAME="${SCRIPT_PATH##*/}"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." >/dev/null && pwd)"

for library in dnb-core-colors dnb-core-log dnb-core-ui-theme dnb-core-ui; do
  # shellcheck disable=SC1090
  source "${REPO_ROOT}/bashrc/lib/00-core/${library}.bash"
done
export DNB_LOG_SLUG='storage/samba'

SHARE_SOURCE="${SCRIPT_DIR}/samba-storage.conf"
SHARE_TARGET='/etc/samba/storage.conf'
SMB_CONF='/etc/samba/smb.conf'
INCLUDE_LINE="include = ${SHARE_TARGET}"
SHARE_PATH='/mnt/storage'
UFW_CONF='/etc/ufw/ufw.conf'

APPLY=0
DRY_RUN=0

usage() {
  cat >&2 <<EOF
Usage: ${SCRIPT_NAME} --apply [--dry-run] [--verbose] [--quiet]

Share ${SHARE_PATH} on the LAN and the Tailnet with Samba (SMB).
The share definition is ${SHARE_SOURCE#"${REPO_ROOT}/"}.

Options:
  --apply    Install Samba, write ${SHARE_TARGET}, include it from
             ${SMB_CONF}, add the Samba password of the share user if
             it is missing, and start or reload smbd. Uses sudo.
  --dry-run  With --apply: show the commands, change nothing.
  --verbose  Show each command before it runs.
  --quiet    Show only warnings and errors.
  --help     Show this help.

Examples:
  ${SCRIPT_NAME} --apply --dry-run
  ${SCRIPT_NAME} --apply
EOF
}

# run COMMAND ARG... - run a command, or only show it with --dry-run.
run() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    dnb_ui_info "Would run: $*"
    return 0
  fi
  if [[ "${DNB_VERBOSE:-0}" == '1' ]]; then
    dnb_ui_info "Run: $*"
  fi
  "$@"
}

# share_user - the user of "valid users" in the share file.
share_user() {
  awk -F '=' '$1 ~ /^[[:space:]]*valid users[[:space:]]*$/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' "${SHARE_SOURCE}"
}

install_samba() {
  # dpkg-query reports a package that is not known on stderr; the status
  # comparison below already covers that case.
  if [[ "$(dpkg-query -W -f '${Status}' samba 2>/dev/null)" == 'install ok installed' ]]; then
    dnb_ui_info 'Samba is installed.'
    return 0
  fi
  dnb_ui_info 'Install Samba.'
  run sudo apt-get update
  run sudo apt-get install -y samba
}

write_share() {
  if [[ -f "${SHARE_TARGET}" ]] && cmp -s "${SHARE_SOURCE}" "${SHARE_TARGET}"; then
    dnb_ui_info "${SHARE_TARGET} is up to date."
  else
    dnb_ui_info "Write ${SHARE_TARGET}."
    run sudo install -m 0644 -o root -g root "${SHARE_SOURCE}" "${SHARE_TARGET}"
  fi

  if [[ -f "${SMB_CONF}" ]] && grep -qxF "${INCLUDE_LINE}" "${SMB_CONF}"; then
    dnb_ui_info "${SMB_CONF} already includes ${SHARE_TARGET}."
    return 0
  fi
  dnb_ui_info "Include ${SHARE_TARGET} from ${SMB_CONF}."
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    dnb_ui_info "Would append to ${SMB_CONF}: ${INCLUDE_LINE}"
    return 0
  fi
  # The include must stay the last line: it reads the [storage] section in
  # place, so no other section may follow it.
  printf '\n# Storage share from the dotfiles repository (samba-storage.sh)\n%s\n' "${INCLUDE_LINE}" |
    sudo tee -a "${SMB_CONF}" >/dev/null
}

check_config() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    dnb_ui_info "Would run: testparm -s ${SMB_CONF}"
    return 0
  fi
  local output=''
  if ! output="$(testparm -s "${SMB_CONF}" 2>&1 >/dev/null)"; then
    printf '%s\n' "${output}" | dnb_log_stdin error "testparm rejects ${SMB_CONF}:"
    return 1
  fi
  dnb_ui_info 'testparm accepts the configuration.'
}

add_samba_user() {
  local user=''
  user="$(share_user)"
  if [[ -z "${user}" ]]; then
    dnb_ui_error "No 'valid users' line in ${SHARE_SOURCE}."
    return 1
  fi
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    dnb_ui_info "Would add a Samba password for ${user} if it has none (sudo smbpasswd -a ${user})."
    return 0
  fi
  if sudo pdbedit -L -u "${user}" >/dev/null 2>&1; then
    dnb_ui_info "Samba user ${user} exists."
    return 0
  fi
  if [[ ! -t 0 ]]; then
    dnb_ui_warning "Samba user ${user} has no password. Run in a terminal: sudo smbpasswd -a ${user}"
    return 0
  fi
  dnb_ui_info "Set the Samba password for ${user}. Devices use it to connect."
  run sudo smbpasswd -a "${user}"
}

start_smbd() {
  run sudo systemctl enable --now smbd.service
  run sudo systemctl reload smbd.service
}

check_firewall() {
  if [[ -r "${UFW_CONF}" ]] && grep -qx 'ENABLED=yes' "${UFW_CONF}"; then
    dnb_ui_warning 'ufw is enabled. Allow Samba from the LAN and the Tailnet:'
    dnb_ui_warning '  sudo ufw allow from 192.168.1.0/24 to any app Samba'
    dnb_ui_warning '  sudo ufw allow in on tailscale0 to any app Samba'
  fi
}

main() {
  local verbose=0 quiet=0

  if [[ "$#" -eq 0 ]]; then
    usage
    return 0
  fi
  while [[ "$#" -gt 0 ]]; do
    case "${1}" in
    --apply) APPLY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --verbose) verbose=1 ;;
    --quiet) quiet=1 ;;
    --help)
      usage
      return 0
      ;;
    *)
      dnb_ui_error "Unknown option: ${1}"
      usage
      return 2
      ;;
    esac
    shift
  done

  if [[ "${quiet}" -eq 1 ]]; then
    unset DNB_VERBOSE
    export DNB_UI_QUIET=1
  elif [[ "${verbose}" -eq 1 ]]; then
    export DNB_VERBOSE=1
  fi
  if [[ "${DNB_VERBOSE:-0}" == '1' ]]; then
    dnb_log_init
  fi

  if [[ "${APPLY}" -ne 1 ]]; then
    dnb_ui_error 'Nothing to do: add --apply.'
    usage
    return 2
  fi
  if [[ "${EUID}" -eq 0 ]]; then
    dnb_ui_error "Run ${SCRIPT_NAME} as your normal user, not as root. It uses sudo where needed."
    return 1
  fi
  if [[ ! -r "${SHARE_SOURCE}" ]]; then
    dnb_ui_error "Share file not found: ${SHARE_SOURCE}"
    return 1
  fi
  if ! mountpoint -q "${SHARE_PATH}"; then
    dnb_ui_warning "${SHARE_PATH} is not mounted. Samba refuses connections to the share until the drive is mounted."
  fi

  install_samba
  write_share
  check_config
  add_samba_user
  start_smbd
  check_firewall

  if [[ "${DRY_RUN}" -eq 1 ]]; then
    dnb_ui_success 'Dry run complete. Nothing changed.'
    return 0
  fi
  dnb_ui_success "Samba shares ${SHARE_PATH} as 'storage':"
  dnb_ui_info "  smb://$(hostname).local/storage (LAN)"
  dnb_ui_info "  smb://$(hostname).trout-tortoise.ts.net/storage (Tailnet)"
}

main "$@"
