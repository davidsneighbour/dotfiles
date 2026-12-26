#!/bin/bash
# Argos plugin: work menu in the GNOME top bar.
# See configs/workspace/argos/README.md for behaviour and installation.

set -euo pipefail

# Keep the link path for the menu action; the target locates the repository.
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SELF_PATH="${SELF_DIR}/$(basename "${BASH_SOURCE[0]}")"
TARGET_PATH="$(readlink -f "${SELF_PATH}")"
REPO_ROOT="$(cd "$(dirname "${TARGET_PATH}")/../../.." && pwd)"
TIME_DIR="$(dirname "${REPO_ROOT}")/time"
CLOCKIFY_TOOL="${TIME_DIR}/src/cli.ts"
NVM_DIR="${NVM_DIR:-${HOME}/.nvm}"
TRACKER_URL='https://app.clockify.me/tracker'
TASKS_DIR="$(dirname "${REPO_ROOT}")/tasks"
TASKS_URL='http://127.0.0.1:3070'
TASKS_UNIT='dotfiles-tasks.service'
export DNB_LOG_SLUG='work/argos'

# Lucide glyphs (configs/fonts/System/lucide/codepoints.json).
MENU_ICON=$'\uE412' # sparkles

# Dracula Pro palette, as in the retired Polybar module.
COLOUR_ERROR='#9580FF'
COLOUR_HEALTHY='#8AFF80'
COLOUR_RUNNING='#FF9580'
COLOUR_NUDGE='#FFFF80'

print_help() {
  cat <<EOF
Usage: ${0##*/} [--open-form | --open-tasks | --serve-tasks] [--verbose] [--quiet] [--help]

Argos runs this plugin without options and reads the panel icon and the
dropdown menu from stdout. Clockify status comes from local state only;
the plugin sends no Clockify API requests.

Options:
  --open-form   Open the local Clockify form and wait until it closes.
  --open-tasks  Start Tasks if needed, wait for readiness, and open it.
  --serve-tasks Build and run Tasks (internal systemd service action).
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
  local status_text="${2}"
  local open_tasks_command=''
  local open_form_command=''

  open_form_command="$(printf '%q --open-form' "${SELF_PATH}")"

  open_tasks_command="$(printf '%q --open-tasks' "${SELF_PATH}")"

  printf '%s | font=lucide color=%s dropdown=false\n' "${MENU_ICON}" "${colour}"
  printf -- '---\n'
  printf '<b>Clockify</b>\n'
  print_text_line "${status_text}" "color=${colour}"
  printf 'Track time | iconName=document-edit-symbolic terminal=false refresh=true bash=%q\n' "${open_form_command}"
  printf 'Open Clockify website | iconName=web-browser-symbolic href=%s\n' "${TRACKER_URL}"
  printf -- '---\n'
  printf '<b>Tasks</b>\n'
  printf 'Open Tasks | iconName=view-list-symbolic terminal=false bash=%q\n' "${open_tasks_command}"
}

log_error() {
  # shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
  source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
  dnb_log error "${1}"
}

print_error() {
  print_menu "${COLOUR_ERROR}" "Error: ${1}"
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
    print_menu "${COLOUR_HEALTHY}" "${text}"
    ;;
  running)
    print_menu "${COLOUR_RUNNING}" "${text}"
    ;;
  nudge)
    print_menu "${COLOUR_NUDGE}" "${text}"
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

# The transient user service owns the server independently of the menu action.
# Build on each cold start so an old dist/ cannot silently serve stale code.
serve_tasks() {
  PATH="$(dirname "${NODE_BIN}"):${PATH}"
  export PATH
  export NODE_ENV=production HOST=127.0.0.1 PORT=3070
  cd "${TASKS_DIR}"
  "${REPO_ROOT}/bashrc/helpers/dnb-log" --slug work/tasks --run -- npm run build
  "${REPO_ROOT}/bashrc/helpers/dnb-log" --slug work/tasks --run -- npm run db:migrate
  # Stream server output rather than buffering the lifetime of the process.
  npm start 2>&1 | while IFS= read -r line; do
    dnb_log info "${line}"
  done
}

tasks_ready() {
  local health='' page=''
  health="$(curl --silent --fail --max-time 1 "${TASKS_URL}/health")" || return 1
  [[ "${health}" == '{"status":"ok"}' ]] || return 1
  curl --silent --fail --max-time 1 "${TASKS_URL}/api/status" >/dev/null || return 1
  page="$(curl --silent --fail --max-time 1 "${TASKS_URL}/")" || return 1
  [[ "${page,,}" == *'<!doctype html'* ]]
}

tasks_error() {
  log_error "${1}"
  if ! notify-send --app-name='Work menu' --urgency=normal 'Tasks could not open' "${1}"; then
    log_error 'The Tasks error notification could not be sent.'
  fi
  return 1
}

open_tasks() {
  local output='' deadline=0 dependency=''
  for dependency in curl systemctl systemd-run xdg-open flock; do
    command -v "${dependency}" >/dev/null || {
      tasks_error "Missing ${dependency}; install it and try again."
      return 1
    }
  done
  # Serialise rapid/repeated clicks; systemd also guarantees a single service.
  exec 9>"${XDG_RUNTIME_DIR:?GNOME runtime directory is missing}/dotfiles-tasks.lock"
  if ! flock --wait 130 9; then
    tasks_error 'Another Tasks launch is still waiting. Try again shortly.'
    return 1
  fi
  if ! tasks_ready; then
    if ! systemctl --user is-active --quiet "${TASKS_UNIT}"; then
      if [[ ! -f "${TASKS_DIR}/package.json" || ! -d "${TASKS_DIR}/node_modules" ]]; then
        tasks_error "Tasks or its dependencies are missing in ${TASKS_DIR}. Run npm install there."
        return 1
      fi
      if ! output="$(systemd-run --user --collect --unit="${TASKS_UNIT}" \
        --property=TimeoutStopSec=10 \
        --setenv="PATH=$(dirname "${NODE_BIN}"):${PATH}" \
        "${TARGET_PATH}" --serve-tasks 2>&1)"; then
        tasks_error "Tasks service could not start: ${output}"
        return 1
      fi
    fi
    deadline=$((SECONDS + 120))
    while ((SECONDS < deadline)); do
      if tasks_ready; then break; fi
      if ! systemctl --user is-active --quiet "${TASKS_UNIT}"; then
        tasks_error 'Tasks stopped during startup. See ~/.logs/YYYYMMDD.log (work/tasks), fix the error, and try again.'
        return 1
      fi
      sleep 1
    done
    if ! tasks_ready; then
      # Stop only our service, so the next click can retry from a clean start.
      systemctl --user stop "${TASKS_UNIT}"
      tasks_error 'Tasks was not ready within 120 seconds. See ~/.logs/YYYYMMDD.log (work/tasks), then try again.'
      return 1
    fi
  fi
  exec 9>&-
  if ! xdg-open "${TASKS_URL}/"; then
    tasks_error "Tasks is ready, but the browser could not open ${TASKS_URL}/."
    return 1
  fi
}

command='status'

while [[ "$#" -gt 0 ]]; do
  case "${1}" in
  --open-form)
    command='open-form'
    ;;
  --open-tasks)
    command='open-tasks'
    ;;
  --serve-tasks)
    command='serve-tasks'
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
  if [[ "${command}" == 'open-tasks' ]]; then
    tasks_error "${1}"
    exit 1
  fi
  printf '%s\n' "${1}" >&2
  if [[ "${command}" == 'status' ]]; then
    print_error "${1}"
    exit 0
  fi
  exit 1
}

if [[ "${command}" == 'status' || "${command}" == 'open-form' ]] && [[ ! -f "${CLOCKIFY_TOOL}" ]]; then
  fail "Clockify tool not found: ${CLOCKIFY_TOOL}. Clone davidsneighbour/time there, then run npm install and npm run build."
fi

if ! NODE_BIN="$(find_node)"; then
  fail "Node.js not found in PATH or ${NVM_DIR}."
fi

case "${command}" in
open-tasks)
  open_tasks
  ;;
serve-tasks)
  # shellcheck source=bashrc/lib/00-core/dnb-core-log.bash
  source "${REPO_ROOT}/bashrc/lib/00-core/dnb-core-log.bash"
  export DNB_LOG_SLUG='work/tasks'
  serve_tasks
  ;;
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
