#!/bin/bash
# Argos plugin: Clockify status icon in the GNOME top bar.
# See configs/workspace/argos/README.md for behaviour and installation.

set -euo pipefail

# Keep the link path for the menu action; the target locates the repository.
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SELF_PATH="${SELF_DIR}/$(basename "${BASH_SOURCE[0]}")"
TARGET_PATH="$(readlink -f "${SELF_PATH}")"
REPO_ROOT="$(cd "$(dirname "${TARGET_PATH}")/../../.." && pwd)"
CLOCKIFY_TOOL="${REPO_ROOT}/tools/clockify/src/cli.ts"
NVM_DIR="${NVM_DIR:-${HOME}/.nvm}"
TRACKER_URL='https://app.clockify.me/tracker'
export DNB_LOG_SLUG='clockify/argos'

# Lucide glyphs (configs/fonts/System/lucide/codepoints.json).
ERROR_ICON=$''
NUDGE_ICON=$''     # clipboard-clock
HEALTHY_ICON=$''   # clock-plus
RUNNING_ICON=$''   # clock-arrow-down

# Dracula Pro palette, as in the retired Polybar module.
COLOUR_ERROR='#9580FF'
COLOUR_HEALTHY='#8AFF80'
COLOUR_RUNNING='#FF9580'
COLOUR_NUDGE='#FFFF80'

print_help() {
  cat <<EOF
Usage: ${0##*/} [--open-form] [--verbose] [--quiet] [--help]

Argos runs this plugin without options and reads the panel icon and the
dropdown menu from stdout. Clockify status comes from local state only;
the plugin sends no Clockify API requests.

Options:
  --open-form   Open the local Clockify form and wait until it closes.
  --verbose     Enable verbose mode for child commands.
  --quiet       Disable verbose mode.
  --help        Show this help.
EOF
}

find_node() {
  local node_candidate=''
  local node_path=''

  if node_path="$(command -v node 2>/dev/null)" && [[ -x "${node_path}" ]]; then
    printf '%s\n' "${node_path}"
    return 0
  fi

  # Argos inherits the GNOME Shell environment, which has no NVM PATH.
  if [[ -d "${NVM_DIR}/versions/node" ]]; then
    shopt -s nullglob
    for node_path in "${NVM_DIR}"/versions/node/*/bin/node; do
      [[ -x "${node_path}" ]] && node_candidate="${node_path}"
    done
    shopt -u nullglob
  fi

  if [[ -n "${node_candidate}" ]]; then
    printf '%s\n' "${node_candidate}"
    return 0
  fi

  return 1
}

# Prints one Argos line with plain text: no markup, emoji, or escapes,
# and no "|", which would start the attribute list.
print_text_line() {
  local text="${1}"
  shift
  text="${text//|//}"
  printf '%s | useMarkup=false emojize=false unescape=false %s\n' "${text}" "$*"
}

print_menu() {
  local colour="${1}"
  local icon="${2}"
  local status_text="${3}"
  local open_form_command=''

  open_form_command="$(printf '%q --open-form' "${SELF_PATH}")"

  printf '%s | font=lucide color=%s dropdown=false\n' "${icon}" "${colour}"
  printf -- '---\n'
  print_text_line "${status_text}" "color=${colour}"
  printf -- '---\n'
  printf 'Track time | iconName=document-edit-symbolic terminal=false refresh=true bash=%q\n' "${open_form_command}"
  printf 'Open Clockify website | iconName=web-browser-symbolic href=%s\n' "${TRACKER_URL}"
}

log_error() {
  # shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
  source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
  dnb_log error "${1}"
}

print_error() {
  print_menu "${COLOUR_ERROR}" "${ERROR_ICON}" "Error: ${1}"
}

# Reads status JSON on stdin and prints "<state>\t<text>".
# shellcheck disable=SC2016 # JavaScript source; ${...} are template literals.
STATUS_PARSER='
let data = "";
process.stdin.on("data", (chunk) => { data += chunk; });
process.stdin.on("end", () => {
  let state = "error";
  let text = "Unreadable status output.";
  try {
    const status = JSON.parse(data).data ?? {};
    state = status.state ?? "error";
    const clean = (value) => String(value ?? "").replace(/[\t\r\n]+/g, " ").trim().slice(0, 80);
    if (state === "running") {
      const start = status.entry?.timeInterval?.start;
      const since = start ? new Date(start).toTimeString().slice(0, 5) : "";
      text = `Tracking${since ? ` since ${since}` : ""}: ${clean(status.label)}`;
    } else if (state === "nudge") {
      text = `No timer running for ${Math.floor((status.nudgeActiveSeconds ?? 0) / 60)} active minutes`;
    } else if (state === "healthy") {
      text = "No timer running";
    } else {
      text = clean(status.error ?? status.label) || "Unknown status.";
    }
  } catch {
    state = "error";
  }
  process.stdout.write(`${state}\t${text}`);
});
'

print_status() {
  local node_bin="${1}"
  local status_json=''
  local parsed=''
  local state=''
  local text=''

  local stderr_file=''
  local status_ok='true'

  stderr_file="$(mktemp)"
  # --remind sends the hourly notification when nothing was tracked.
  if ! status_json="$("${node_bin}" "${CLOCKIFY_TOOL}" status --json --remind 2>"${stderr_file}")"; then
    status_ok='false'
  fi
  # stdout belongs to Argos, so diagnostics go to the shared logfile.
  if [[ -s "${stderr_file}" ]]; then
    log_error "dnb-clockify status: $(<"${stderr_file}")"
  fi
  rm -f -- "${stderr_file}"

  if [[ "${status_ok}" != 'true' ]]; then
    print_error 'dnb-clockify status failed. See the daily logfile in ~/.logs.'
    return 0
  fi

  parsed="$(printf '%s' "${status_json}" | "${node_bin}" -e "${STATUS_PARSER}")"
  state="${parsed%%$'\t'*}"
  text="${parsed#*$'\t'}"

  case "${state}" in
  healthy)
    print_menu "${COLOUR_HEALTHY}" "${HEALTHY_ICON}" "${text}"
    ;;
  running)
    print_menu "${COLOUR_RUNNING}" "${RUNNING_ICON}" "${text}"
    ;;
  nudge)
    print_menu "${COLOUR_NUDGE}" "${NUDGE_ICON}" "${text}"
    ;;
  *)
    print_error "${text}"
    ;;
  esac
}

# Runs the form in the foreground: Argos refreshes the icon when it exits.
open_form() {
  local node_bin="${1}"
  local output=''

  if output="$("${node_bin}" "${CLOCKIFY_TOOL}" form --open --quiet 2>&1)"; then
    return 0
  fi

  log_error "Clockify form failed: ${output}"
  if ! notify-send --app-name=Clockify --urgency=normal \
    'Clockify form failed' "${output:0:300}"; then
    log_error 'The form error notification could not be sent.'
  fi
  return 1
}

command='status'

while [[ "$#" -gt 0 ]]; do
  case "${1}" in
  --open-form)
    command='open-form'
    ;;
  --verbose)
    export DNB_VERBOSE='1'
    ;;
  --quiet)
    unset DNB_VERBOSE
    ;;
  --help)
    print_help
    exit 0
    ;;
  *)
    printf 'Unknown option: %s\n\n' "${1}" >&2
    print_help >&2
    exit 1
    ;;
  esac
  shift
done

# Argos shows a failed status in the menu; --open-form exits non-zero.
fail() {
  printf '%s\n' "${1}" >&2
  if [[ "${command}" == 'status' ]]; then
    print_error "${1}"
    exit 0
  fi
  exit 1
}

if [[ ! -f "${CLOCKIFY_TOOL}" ]]; then
  fail "Clockify tool not found: ${CLOCKIFY_TOOL}"
fi

if ! NODE_BIN="$(find_node)"; then
  fail "Node.js not found in PATH or ${NVM_DIR}."
fi

case "${command}" in
status)
  print_status "${NODE_BIN}"
  ;;
open-form)
  open_form "${NODE_BIN}"
  ;;
*)
  print_help >&2
  exit 1
  ;;
esac
