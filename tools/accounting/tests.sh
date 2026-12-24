#!/bin/bash
# Isolated tests: never write into the real accounting folder.
set -Eeuo pipefail
TOOL="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/send-to-accounting"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT
export HOME="${work}/home"
unset DNB_VERBOSE
mkdir -p "${HOME}" "${work}/source" "${work}/other"
root="${work}/accounting with spaces"
period="$(LC_TIME=C date +%Y/%m-%B)"
target="${root}/${period}"
printf 'first receipt\n' >"${work}/source/receipt one.pdf"
printf 'second receipt\n' >"${work}/source/receipt two.pdf"
printf 'different contents\n' >"${work}/other/receipt one.pdf"
"${TOOL}" --help >"${work}/help"
[[ ! -d "${HOME}/.logs" ]]
"${TOOL}" >"${work}/no-args"
cmp "${work}/help" "${work}/no-args"
"${TOOL}" --root "${root}" --no-notify -- "${work}/source/receipt one.pdf" "${work}/source/receipt two.pdf" >"${work}/result"
[[ $(wc -l <"${work}/result") == 2 ]]
cmp "${work}/source/receipt one.pdf" "${target}/receipt one.pdf"
cmp "${work}/source/receipt two.pdf" "${target}/receipt two.pdf"
if "${TOOL}" --root "${root}" --no-notify --file "${work}/other/receipt one.pdf" 2>"${work}/errors"; then exit 1; fi
cmp "${work}/source/receipt one.pdf" "${target}/receipt one.pdf"
ln -s "${work}/source/receipt one.pdf" "${work}/symlink.pdf"
mkdir "${work}/directory"
mkfifo "${work}/pipe"
for invalid in "${work}/missing" "${work}/directory" "${work}/symlink.pdf" "${work}/pipe" 'sftp://host/receipt.pdf'; do
  if "${TOOL}" --no-notify --root "${root}" --file "${invalid}" 2>"${work}/errors"; then exit 1; fi
done
# Reject pre-existing symlinks, directories, and pipes without opening them.
for kind in link directory pipe; do
  printf '%s' "${kind}" >"${work}/source/${kind}"
done
ln -s "${work}/absent" "${target}/link"
mkdir "${target}/directory"
mkfifo "${target}/pipe"
for kind in link directory pipe; do
  if timeout 3 "${TOOL}" --no-notify --root "${root}" --file "${work}/source/${kind}" 2>"${work}/errors"; then exit 1; else [[ $? == 1 ]]; fi
done
# Nautilus local paths, named options, environment root, and relative names.
ACCOUNTING_ROOT="${work}/nautilus" NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="$(printf '%s\n' "${work}/source/receipt one.pdf" "${work}/source/receipt two.pdf")" "${TOOL}" --no-notify >"${work}/result"
cmp "${work}/source/receipt one.pdf" "${work}/nautilus/${period}/receipt one.pdf"
# From the scripts menu, full paths take precedence over bare names.
mkdir -p "${work}/nautilus/scripts" "${work}/menu-bin"
printf '#!/bin/bash\n' >"${work}/menu-bin/notify-send"
chmod +x "${work}/menu-bin/notify-send"
ln -s "${TOOL}" "${work}/nautilus/scripts/Send to accounting"
ACCOUNTING_ROOT="${work}/menu" PATH="${work}/menu-bin:${PATH}" NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${work}/source/receipt one.pdf"$'\n' "${work}/nautilus/scripts/Send to accounting" 'receipt one.pdf' >"${work}/result"
cmp "${work}/source/receipt one.pdf" "${work}/menu/${period}/receipt one.pdf"
# A newline in a folder name must not select the path that follows it.
printf 'private' >"${work}/secret"
crafted="${work}/evil"$'\n'"${work}"
mkdir -p "${crafted}"
printf 'harmless' >"${crafted}/secret"
printf 'odd' >"${work}/source/50% \\x41 é.pdf"
ACCOUNTING_ROOT="${work}/uris" PATH="${work}/menu-bin:${PATH}" \
  NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${crafted}/secret"$'\n' \
  NAUTILUS_SCRIPT_SELECTED_URIS="file://${work}/evil%0A${work}/secret"$'\n'"file://${work}/source/50%25%20%5Cx41%20%C3%A9.pdf"$'\n' \
  "${work}/nautilus/scripts/Send to accounting" secret >"${work}/result"
[[ "$(cat "${work}/uris/${period}/secret")" == harmless ]]
cmp "${work}/source/50% \\x41 é.pdf" "${work}/uris/${period}/50% \\x41 é.pdf"
(
  cd "${work}/source"
  "${TOOL}" --no-notify --root "${work}/relative" --file 'receipt one.pdf'
) >"${work}/result"
# Embedded newline and leading dash survive explicit argument passing.
printf 'special' >"${work}/source/--dash"
printf 'newline' >"${work}/source/line
break"
"${TOOL}" --no-notify --root "${root}" -- "${work}/source/--dash" "${work}/source/line
break" >"${work}/result"
cmp "${work}/source/line
break" "${target}/line
break"
# A failed file must not prevent a subsequent valid copy.
printf 'valid' >"${work}/source/after-error"
if "${TOOL}" --no-notify --root "${root}" -- "${work}/missing" "${work}/source/after-error" >"${work}/result" 2>"${work}/errors"; then exit 1; fi
cmp "${work}/source/after-error" "${target}/after-error"
printf 'blocked' >"${work}/blocked"
if "${TOOL}" --no-notify --root "${work}/blocked" --file "${work}/source/after-error" 2>"${work}/errors"; then exit 1; fi
for option in --unknown --root --file; do
  if "${TOOL}" "${option}" >"${work}/result" 2>"${work}/errors"; then exit 1; else [[ $? == 2 ]]; fi
done
# Two simultaneous writers: exactly one succeeds, and its contents stay intact.
pids=()
for i in 1 2; do
  "${TOOL}" --no-notify --root "${work}/race" --file "${work}/source/receipt one.pdf" >"${work}/race-${i}.out" 2>"${work}/race-${i}.err" &
  pids+=("$!")
done
success=0
for pid in "${pids[@]}"; do
  if wait "${pid}"; then success=$((success + 1)); fi
done
[[ "${success}" == 1 ]]
cmp "${work}/source/receipt one.pdf" "${work}/race/${period}/receipt one.pdf"
# Exercise notification actions without opening a real file manager.
mkdir "${work}/fake-bin"
cat >"${work}/fake-bin/xdg-open" <<'STUB'
#!/bin/bash
printf '%s\n' "$@" >"${TEST_OPEN}"
STUB
cat >"${work}/fake-bin/notify-send" <<'STUB'
#!/bin/bash
printf '%s\n' "$@" >"${TEST_NOTICE}"
printf 'open\n'
STUB
chmod +x "${work}/fake-bin/"*
export TEST_OPEN="${work}/opened" TEST_NOTICE="${work}/notice"
PATH="${work}/fake-bin:${PATH}" "${TOOL}" --root "${work}/action" --file "${work}/source/receipt one.pdf" >"${work}/result"
# Wait briefly for asynchronous action dispatch.
for _attempt in {1..30}; do
  [[ -f "${TEST_OPEN}" ]] && break
  sleep 0.1
done
[[ "$(cat "${TEST_OPEN}")" == "${work}/action/${period}" ]]
[[ "$(cat "${TEST_NOTICE}")" == *'open=Open folder'* ]]
printf 'Accounting fixture tests passed.\n'
