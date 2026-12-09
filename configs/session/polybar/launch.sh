#!/bin/bash
#
# Launch the i3 session Polybar bar.
#
# Safe to run from i3's `exec_always`: it never exits non-zero in a way that
# would matter to i3 (i3 does not act on exec_always exit status), and it
# is safe to run repeatedly (e.g. on `i3-msg restart`) because it kills its
# own previous bar instance first.
#
# NOTE: this script matches Polybar processes by binary name only (`-x
# polybar`), not by config file, so it stops every Polybar process of the
# user on every display (see SESSION.md). Do not reuse this pattern in a
# setup where multiple bars might legitimately run concurrently for the
# same user.

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.ini"
LOGLEVEL="info"

for library in dnb-core-colors dnb-core-log; do
  # shellcheck disable=SC1090
  source "${SCRIPT_DIR}/../../../bashrc/lib/00-core/${library}.bash"
done
# Polybar writes about 12,000 lines a day, so it has its own daily logfile
# next to the shared one: ~/.logs/YYYYMMDD-polybar.log.
export DNB_LOG_SUFFIX='polybar'
export DNB_LOG_SLUG='polybar'
export DNB_LOG_CONSOLE='off'

# Polybar click handlers (e.g. the powermenu module) run as children of the
# Polybar process started below. i3's `exec_always` runs this script from a
# plain, non-interactive, non-login shell that never sourced bashrc/.profile,
# so BASHRC_PATH would otherwise be missing for those handlers even though it
# is set for interactive shells and for i3 keybindings that set it inline
# (see i3/config's $mod+Shift+e binding).
export BASHRC_PATH="${HOME}/.dotfiles/bashrc"

print_help() {
  cat <<EOF
Usage: $(basename "${0}") [--help]

Start the i3 session Polybar bar (configs/session/polybar/config.ini).

Behaviour:
  1. Terminates any existing Polybar instances owned by the current user.
  2. Waits (up to 5s) for them to exit.
  3. Starts the bar defined in config.ini, logging to:
       ~/.logs/YYYYMMDD-polybar.log
     Each output line of Polybar is one entry; the file changes at midnight.
  4. Never exits in a way that should be treated as fatal by a caller such
     as i3's exec_always; failures are logged, not thrown.

Options:
  --help   Show this help and exit.
EOF
}

if [[ "${1:-}" == "--help" ]]; then
  print_help
  exit 0
fi

if [[ "${#}" -gt 0 ]]; then
  printf 'Unknown argument: %s\n\n' "${1}" >&2
  print_help >&2
  exit 2
fi

log() {
  dnb_log "${1}" "${2}"
}

# Write each line of Polybar output as one entry. Polybar starts its lines
# with "polybar|<level>:"; that level becomes the entry level.
forward_polybar_output() {
  local line='' level=''
  while IFS= read -r line; do
    case "${line}" in
    polybar\|error:*) level='error' ;;
    polybar\|warn:*) level='warn' ;;
    *) level='info' ;;
    esac
    if [[ "${line}" == polybar\|*:* ]]; then
      line="${line#polybar|*:}"
      line="${line#"${line%%[! ]*}"}"
    fi
    dnb_log "${level}" "${line}"
  done
}

if ! command -v polybar >/dev/null 2>&1; then
  log error "polybar executable not found on PATH; not starting the bar."
  exit 0
fi

if [[ ! -f "${CONFIG_FILE}" ]]; then
  log error "config file not found: ${CONFIG_FILE}; not starting the bar."
  exit 0
fi

if pgrep -u "${UID}" -x polybar >/dev/null 2>&1; then
  log info "stopping existing polybar instance(s) for UID ${UID}"
  pkill -u "${UID}" -x polybar || true

  for _ in {1..20}; do
    pgrep -u "${UID}" -x polybar >/dev/null 2>&1 || break
    sleep 0.25
  done

  if pgrep -u "${UID}" -x polybar >/dev/null 2>&1; then
    log warn "a polybar process is still running after waiting; starting anyway."
  fi
fi

log info "starting bar/i3bar from ${CONFIG_FILE}"
# The process substitution keeps $! as the pid of Polybar. The reader ends
# when Polybar ends.
polybar -l "${LOGLEVEL}" -c "${CONFIG_FILE}" i3bar > >(forward_polybar_output) 2>&1 &
bar_pid="$!"
disown || true

log info "launch script done (pid of bar: ${bar_pid})"
