#!/bin/bash
#
# Import new DMARC reports from Gmail with dmarcery and post a summary to
# Discord. Cron runs it (cron.yaml in this folder) through dnb-log, which
# writes the output to the shared daily logfile.

set -euo pipefail

SCRIPT_NAME="${0##*/}"
DMARCERY_CLI="${DMARCERY_CLI:-${HOME}/github.com/davidsneighbour/dmarcery/dist/cli.js}"
DMARCERY_ENV_FILE="${DMARCERY_ENV_FILE:-${HOME}/.env}"
DMARCERY_LOCK_FILE="${DMARCERY_LOCK_FILE:-${XDG_STATE_HOME:-${HOME}/.local/state}/dmarcery/import.lock}"
GMAIL_URL='https://gmail.googleapis.com/'

run='false'
dry_run='false'
verbose='false'
wait_seconds=0
node_bin=''
work_dir=''

print_help() {
  cat <<HELP
Usage: ${SCRIPT_NAME} --run | --dry-run [--wait SECONDS] [--verbose]

Import new DMARC reports from all configured Gmail mailboxes. Post a summary to
Discord when there are new reports or when the import fails.

Options:
  --run             Import, and post the summary.
  --dry-run         Validate only: no import, and no Discord message.
  --wait SECONDS    Wait up to SECONDS for a connection to Gmail. Without a
                    connection, the import is skipped with exit status 0.
                    Default: 0, one attempt.
  --verbose         Also print the full result of the import.
  -h, --help        Show this help.

Environment:
  DISCORD_WEBHOOK_URL_NOTIFICATIONS
                       Webhook URL. Default: the value in DMARCERY_ENV_FILE.
                       Without a value, no message is posted.
  DMARCERY_ENV_FILE    Default: ~/.env
  DMARCERY_CLI         Built dmarcery CLI (dist/cli.js).
  DMARCERY_NODE_BIN    Node executable. Default: node from PATH, else the nvm default.
  DMARCERY_LOCK_FILE   Lock against parallel runs.
HELP
}

fail() {
  printf 'Error: %s\n' "${1}" >&2
  exit "${2:-1}"
}

resolve_node() {
  node_bin="${DMARCERY_NODE_BIN:-$(command -v node || :)}"
  if [[ -z "${node_bin}" && -r "${HOME}/.nvm/nvm.sh" ]]; then
    # shellcheck disable=SC2016 # The inner Bash expands its own arguments.
    node_bin="$(/bin/bash -c 'source "${1}" --no-use && nvm which default' dmarcery "${HOME}/.nvm/nvm.sh")" ||
      fail 'Cannot resolve the nvm default. Set DMARCERY_NODE_BIN.'
  fi
  [[ -x "${node_bin}" ]] || fail 'Node is unavailable. Set DMARCERY_NODE_BIN.'
}

wait_for_gmail() {
  local deadline=$((SECONDS + wait_seconds))
  until curl --silent --output /dev/null --max-time 10 "${GMAIL_URL}"; do
    ((SECONDS < deadline)) || return 1
    sleep 10
  done
}

list_reports() {
  "${node_bin}" "${DMARCERY_CLI}" reports --json --limit 1000000
}

# Create the message from the report lists before and after the import.
# Prints nothing when there are no new reports and no errors.
create_message() {
  local status="${1}"
  # Gmail results are absent when the CLI stops before the import.
  jq --exit-status 'type == "array"' "${work_dir}/import.json" >/dev/null 2>&1 ||
    printf '[]\n' >"${work_dir}/import.json"

  jq --raw-output --null-input --argjson status "${status}" \
    --slurpfile before "${work_dir}/before.json" \
    --slurpfile after "${work_dir}/after.json" \
    --slurpfile mail "${work_dir}/import.json" '
    def key: [.reporter, .report_id];
    def total(f): map(f) | add // 0;
    (reduce $before[0][] as $r ({}; .[$r | key | tojson] = true)) as $known
    | [$after[0][] | select($known[key | tojson] | not)] as $new
    | [$mail[0][] | .account as $account
        | (select(.error) | "\($account): \(.error)"),
          (.messages[] | select(.error) | "\($account), message \(.id): \(.error)")] as $errors
    | [ (if ($new | length) > 0 then
          ":bar_chart: **DMARC: \($new | length) new report(s)**",
          "Messages: \($new | total(.messages)). Passed: \($new | total(.pass)). Failed: \($new | total(.fail)).",
          ($new | group_by(.domain)[]
            | "\(if total(.fail) > 0 then ":red_circle:" else ":green_circle:" end) \(.[0].domain): \(total(.pass)) passed, \(total(.fail)) failed (\(map(.reporter) | unique | join(", ")))")
        else empty end),
        (if $status != 0 then
          ":warning: **DMARC import failed** (exit status \($status))",
          (if ($errors | length) > 0 then $errors[] else "See the daily log on the workstation." end)
        else empty end) ]
    | join("\n")
    | if length > 1900 then .[:1900] + "\n(shortened)" else . end'
}

post_message() {
  local webhook=''
  # Node parses the file, so it is not executed as shell code. A value in the environment wins.
  # shellcheck disable=SC2016 # JavaScript, not shell.
  webhook="$("${node_bin}" --env-file-if-exists="${DMARCERY_ENV_FILE}" --print 'process.env.DISCORD_WEBHOOK_URL_NOTIFICATIONS ?? ""')"
  if [[ -z "${webhook}" ]]; then
    printf 'DISCORD_WEBHOOK_URL_NOTIFICATIONS is not set; no message posted.\n' >&2
    return 0
  fi
  # Reports come from outside: allowed_mentions stops @everyone and other pings.
  jq --null-input --arg content "${1}" \
    '{username: "DMARC reports", content: $content, allowed_mentions: {parse: []}}' \
    >"${work_dir}/payload.json"
  # The URL is a secret, so it goes through stdin and not through the arguments.
  printf 'url = "%s"\n' "${webhook}" |
    curl --silent --show-error --fail --max-time 30 --output /dev/null --config - \
      --header 'Content-Type: application/json' --data-binary "@${work_dir}/payload.json"
}

main() {
  while ((${#})); do
    case "${1}" in
    --run) run='true' ;;
    --dry-run) dry_run='true' ;;
    --verbose) verbose='true' ;;
    --wait)
      wait_seconds="${2:-}"
      [[ "${wait_seconds}" =~ ^(0|[1-9][0-9]{0,5})$ ]] || fail '--wait needs a number of seconds.' 2
      shift
      ;;
    -h | --help)
      print_help
      return 0
      ;;
    *)
      print_help >&2
      fail "Unknown option: ${1}" 2
      ;;
    esac
    shift
  done
  if [[ "${run}" == "${dry_run}" ]]; then
    print_help >&2
    fail 'Choose either --run or --dry-run.' 2
  fi

  local command
  for command in curl flock jq; do
    command -v "${command}" >/dev/null || fail "Required command is missing: ${command}"
  done
  [[ -r "${DMARCERY_CLI}" ]] || fail "dmarcery is not built: ${DMARCERY_CLI}. Run npm run build in its repository."
  resolve_node

  mkdir -p -- "$(dirname -- "${DMARCERY_LOCK_FILE}")"
  exec 9>"${DMARCERY_LOCK_FILE}"
  if ! flock --nonblock 9; then
    printf 'Skipped: another import is running.\n'
    return 0
  fi

  if ! wait_for_gmail; then
    printf 'Skipped: no connection to Gmail after %s seconds.\n' "${wait_seconds}"
    return 0
  fi

  work_dir="$(mktemp -d "${TMPDIR:-/tmp}/dmarcery-import.XXXXXX")"
  trap 'rm -rf -- "${work_dir}"' EXIT

  local status=0 message=''
  local -a arguments=(import --json)
  [[ "${dry_run}" == 'false' ]] || arguments+=(--dry-run)
  list_reports >"${work_dir}/before.json"
  "${node_bin}" "${DMARCERY_CLI}" "${arguments[@]}" >"${work_dir}/import.json" || status="${?}"
  list_reports >"${work_dir}/after.json"
  [[ "${verbose}" == 'false' ]] || cat -- "${work_dir}/import.json"

  message="$(create_message "${status}")"
  if [[ -z "${message}" ]]; then
    printf 'No new DMARC reports.\n'
    return 0
  fi
  printf '%s\n' "${message}"
  if [[ "${dry_run}" == 'false' ]]; then
    post_message "${message}" || fail 'The Discord message was not accepted.'
  fi
  return "${status}"
}

main "$@"
