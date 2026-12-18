#!/bin/bash
#
# Tests for dnb_optional and dnb_optional_records (bashrc/lib/00-core/dnb-core-optional.bash),
# which the optional-tools helper reads.

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=bashrc/lib/00-core/dnb-core-optional.bash
source "${root}/bashrc/lib/00-core/dnb-core-optional.bash"

work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

fail() {
  printf 'FAIL: %s\n' "${1}" >&2
  exit 1
}

# Command checks.
dnb_optional --command bash --purpose 'test' || fail 'bash should be found'
[[ "${DNB_OPTIONAL_PATH}" == "$(type -P bash)" ]] || fail 'DNB_OPTIONAL_PATH should be the bash path'
if dnb_optional --command dnb-no-such-command-xyz; then
  fail 'a missing command should return 1'
fi
[[ -z "${DNB_OPTIONAL_PATH}" ]] || fail 'DNB_OPTIONAL_PATH should be empty for a missing command'

# File checks: the first matching path wins.
touch "${work}/readable"
printf '#!/bin/sh\n' >"${work}/tool"
chmod +x "${work}/tool"
dnb_optional --name pair --file "${work}/missing" --file "${work}/readable" ||
  fail 'the second --file should match'
[[ "${DNB_OPTIONAL_PATH}" == "${work}/readable" ]] || fail 'DNB_OPTIONAL_PATH should be the matched file'
dnb_optional --name tool --executable "${work}/tool" || fail 'an executable file should match'
if dnb_optional --name plain --executable "${work}/readable"; then
  fail 'a file without the executable bit should not match --executable'
fi

# Usage errors return 2 and record nothing.
records_before="${#__DNB_OPTIONAL_RECORDS[@]}"
for args in '--file /x' '--command a --file /x' '--name' '' '--bogus'; do
  status=0
  # shellcheck disable=SC2086 # split the test arguments on purpose
  dnb_optional ${args} 2>/dev/null || status=$?
  [[ "${status}" -eq 2 ]] || fail "usage error should return 2 for: '${args}' (got ${status})"
done
[[ "${#__DNB_OPTIONAL_RECORDS[@]}" -eq "${records_before}" ]] || fail 'usage errors should not add records'

# The same check twice (as in a login shell) gives one record; the last result wins.
__DNB_OPTIONAL_RECORDS=()
check_twice() {
  dnb_optional --name twice --file "${work}/later" --purpose 'twice' || true
}
check_twice
touch "${work}/later"
check_twice
mapfile -t records < <(dnb_optional_records)
[[ "${#records[@]}" -eq 1 ]] || fail "repeated check should give 1 record, got ${#records[@]}"
IFS=$'\t' read -r status name kind checked purpose where <<<"${records[0]}"
[[ "${status}" == 'found' ]] || fail 'the last result should win'
[[ "${name}|${kind}|${checked}|${purpose}" == "twice|file|${work}/later|twice" ]] ||
  fail "unexpected record fields: ${records[0]}"
[[ "${where}" == *'optional-tools-test.sh:'* ]] || fail "record should name the calling file: ${where}"

# Tabs in the purpose do not break the record format.
__DNB_OPTIONAL_RECORDS=()
dnb_optional --command bash --purpose $'with\ttab' || fail 'bash should be found'
[[ "$(dnb_optional_records | awk -F'\t' '{print NF}')" -eq 6 ]] || fail 'a record should have 6 fields'

printf 'optional-tools tests passed\n'
