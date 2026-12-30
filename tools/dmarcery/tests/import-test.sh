#!/bin/bash
#
# Tests for import.sh with a fake dmarcery CLI and a fake curl. No network, no
# Gmail access, no Discord message, and no access to the real report database.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
IMPORT="${SCRIPT_DIR}/../import.sh"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf -- "${TEST_DIR}"' EXIT

mkdir "${TEST_DIR}/bin"
cat >"${TEST_DIR}/cli.js" <<'JS'
const fs = require("node:fs");
const [command, ...rest] = process.argv.slice(2);
const marker = `${process.env.TEST_DIR}/imported`;
const report = (id, domain, fail) => ({ reporter: "google.com", report_id: id, domain, messages: 5, pass: 5 - fail, fail });
if (command === "reports") {
  const rows = [report("old", "example.com", 0)];
  if (fs.existsSync(marker)) rows.push(report("a", "example.com", 0), report("b", "example.org", 2));
  console.log(JSON.stringify(rows));
} else if (process.env.TEST_CASE === "failure") {
  console.log(JSON.stringify([{ account: "me@example.com", messages: [], error: "OAuth refresh failed (400)" }]));
  process.exitCode = 1;
} else if (process.env.TEST_CASE === "usage") {
  console.error("dmarc: bad configuration");
  process.exitCode = 2;
} else {
  if (process.env.TEST_CASE === "new" && !rest.includes("--dry-run")) fs.writeFileSync(marker, "");
  console.log(JSON.stringify([{ account: "me@example.com", messages: [] }]));
}
JS
cat >"${TEST_DIR}/bin/curl" <<'SH'
#!/bin/bash
for argument in "$@"; do
  if [[ "${argument}" == @* ]]; then
    cp -- "${argument#@}" "${TEST_DIR}/payload"
    cat >"${TEST_DIR}/curl-config"
    exit "${TEST_POST_STATUS:-0}"
  fi
done
exit "${TEST_CONNECT_STATUS:-0}"
SH
chmod +x "${TEST_DIR}/bin/curl"
printf 'DISCORD_WEBHOOK_URL_NOTIFICATIONS="https://discord.invalid/test"\n' >"${TEST_DIR}/env"

export TEST_DIR
export PATH="${TEST_DIR}/bin:${PATH}"
export DMARCERY_CLI="${TEST_DIR}/cli.js"
export DMARCERY_ENV_FILE="${TEST_DIR}/env"
export DMARCERY_LOCK_FILE="${TEST_DIR}/state/import.lock"
unset DISCORD_WEBHOOK_URL_NOTIFICATIONS

failures=0

# check NAME CASE EXPECTED_STATUS EXPECTED_OUTPUT POSTED(yes|no) ARGUMENTS...
check() {
  local name="${1}" expected_status="${3}" expected="${4}" posted="${5}"
  local output='' status=0 actual_posted='no'
  export TEST_CASE="${2}"
  shift 5
  rm -f -- "${TEST_DIR}/payload" "${TEST_DIR}/imported"
  output="$("${IMPORT}" "$@" 2>&1)" || status="${?}"
  [[ ! -e "${TEST_DIR}/payload" ]] || actual_posted='yes'
  if [[ "${status}" != "${expected_status}" || "${output}" != *"${expected}"* || "${actual_posted}" != "${posted}" ]]; then
    printf 'FAIL: %s (status %s, posted %s)\n%s\n' "${name}" "${status}" "${actual_posted}" "${output}" >&2
    failures=$((failures + 1))
  fi
}

check 'new reports are posted' new 0 '2 new report(s)' yes --run
jq --exit-status '.allowed_mentions.parse == [] and (.content
  | contains("Messages: 10. Passed: 8. Failed: 2.")
  and contains(":green_circle: example.com: 5 passed, 0 failed (google.com)")
  and contains(":red_circle: example.org: 3 passed, 2 failed (google.com)"))' \
  "${TEST_DIR}/payload" >/dev/null || {
  printf 'FAIL: unexpected payload\n' >&2
  failures=$((failures + 1))
}
grep -qF 'url = "https://discord.invalid/test"' "${TEST_DIR}/curl-config" || failures=$((failures + 1))
check 'no news is silent' none 0 'No new DMARC reports.' no --run
check 'an account error is posted' failure 1 'OAuth refresh failed (400)' yes --run
check 'an error without JSON is posted' usage 2 'See the daily log' yes --run
check 'a dry run posts nothing' failure 1 'DMARC import failed' no --dry-run
TEST_POST_STATUS=22 check 'a rejected message is an error' new 1 'not accepted' yes --run
TEST_CONNECT_STATUS=6 check 'offline is a skip' new 0 'no connection to Gmail' no --run
DMARCERY_ENV_FILE="${TEST_DIR}/missing" check 'no webhook is not an error' new 0 'DISCORD_WEBHOOK_URL_NOTIFICATIONS is not set' no --run
check 'an action is required' none 2 'Choose either' no
exec 8>"${DMARCERY_LOCK_FILE}"
flock 8
check 'a parallel run is a skip' new 0 'another import is running' no --run
exec 8>&-

if ((failures)); then
  printf '%s test(s) failed.\n' "${failures}" >&2
  exit 1
fi
printf 'dmarcery import tests passed.\n'
