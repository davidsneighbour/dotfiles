#!/bin/bash

set -euo pipefail

usage() {
  cat <<'HELP'
Usage: https.sh [options]

Description:
  Configure private, browser-trusted HTTPS for Paperless on HAL2025.
  Tailscale Serve manages certificates and their renewal automatically.

Options:
  --apply    Recreate the web server and configure its HTTPS endpoints.
  --check    Check HTTPS with the system certificate trust store.
  --verbose  Enable additional diagnostics and shared logging.
  --quiet    Disable verbose diagnostics, including DNB_VERBOSE.
  --help     Show help without accessing configuration or services.
HELP
}

mode=''
quiet='false'
for argument in "$@"; do
  case "${argument}" in
  --help) usage; exit 0 ;;
  --apply|--check)
    if [[ -n "${mode}" ]]; then
      printf '%s\n' 'Choose only one of --apply or --check.' >&2
      usage >&2
      exit 2
    fi
    mode="${argument}"
    ;;
  --verbose) export DNB_VERBOSE=1 ;;
  --quiet) quiet='true' ;;
  *) printf 'Unknown option: %s\n' "${argument}" >&2; usage >&2; exit 2 ;;
  esac
done
if [[ -z "${mode}" ]]; then
  usage
  exit 0
fi
if [[ "${quiet}" == 'true' ]]; then
  unset DNB_VERBOSE
fi

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(CDPATH='' cd -- "${SCRIPT_DIR}/../../.." && pwd -P)"
for library in dnb-core-colors dnb-core-log dnb-core-ui-theme dnb-core-ui; do
  # shellcheck disable=SC1090
  source "${REPO_ROOT}/bashrc/lib/00-core/${library}.bash"
done
export DNB_LOG_SLUG='paperless/https'

if [[ "${DNB_VERBOSE:-}" == '1' ]]; then
  dnb_log_init >/dev/null
fi
if [[ "$(hostname -s)" != 'hal2025' ]]; then
  dnb_ui_error 'Run this script on hal2025, from its Paperless directory.'
  exit 1
fi
for dependency in tailscale docker curl; do
  if ! command -v "${dependency}" >/dev/null 2>&1; then
    dnb_ui_error "Required command is missing: ${dependency}"
    exit 1
  fi
done

if [[ "${mode}" == '--apply' ]]; then
  serve_command=(tailscale)
  if [[ "${EUID}" -ne 0 ]]; then
    if ! command -v sudo >/dev/null 2>&1 || ! sudo -n true; then
      dnb_ui_error 'Run sudo -v first, or arrange permission to configure Tailscale Serve.'
      exit 1
    fi
    serve_command=(sudo -n tailscale)
  fi

  cd -- "${SCRIPT_DIR}"
  docker compose config --quiet
  # Preserve the original configuration once; never reset unrelated services.
  install -d -m 0700 "${SCRIPT_DIR}/data"
  if [[ ! -f "${SCRIPT_DIR}/data/https-serve-before.json" ]]; then
    snapshot="$(mktemp "${SCRIPT_DIR}/data/https-serve.XXXXXX")"
    if ! "${serve_command[@]}" serve status --json >"${snapshot}"; then
      rm -f -- "${snapshot}"
      dnb_ui_error 'Cannot read the existing Tailscale Serve configuration.'
      exit 1
    fi
    mv -- "${snapshot}" "${SCRIPT_DIR}/data/https-serve-before.json"
  fi

  dnb_ui_info 'Applying the Paperless proxy settings.'
  docker compose up -d --no-deps --wait --wait-timeout 120 webserver
  curl --fail --silent --show-error --max-time 15 \
    http://127.0.0.1:3010/accounts/login/ >/dev/null

  dnb_ui_info 'Configuring private HTTPS with automatic certificate renewal.'
  "${serve_command[@]}" serve --yes --bg --https=3010 http://127.0.0.1:3010
  for port in 443 3010; do
    "${serve_command[@]}" serve --yes --service=svc:paperless-ng \
      "--https=${port}" http://127.0.0.1:3010
  done
fi

for url in \
  https://hal2025.trout-tortoise.ts.net:3010 \
  https://paperless-ng.trout-tortoise.ts.net \
  https://paperless-ng.trout-tortoise.ts.net:3010; do
  if [[ "${DNB_VERBOSE:-}" == '1' ]]; then
    dnb_log info "Checking certificate trust and HTTP response: ${url}"
  fi
  if ! curl --fail --silent --show-error --location --connect-timeout 5 --max-time 15 \
    --retry 4 --retry-all-errors --retry-delay 2 \
    "${url}/accounts/login/" >/dev/null; then
    dnb_ui_error "HTTPS verification failed: ${url}. Check Tailscale connectivity, service approval, and certificate provisioning."
    exit 1
  fi
done
dnb_ui_success 'All three Paperless HTTPS endpoints passed certificate and HTTP checks.'
