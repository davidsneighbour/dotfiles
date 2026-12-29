#!/bin/bash
# Fixture tests for send-to-remarkable. Uses only a temporary folder.
# The conditions are evaluated in check(), so they must not expand earlier.
# shellcheck disable=SC2016,SC2034
set -euo pipefail

TOOL="$(dirname "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")")/send-to-remarkable"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT
export HOME="${work}/home"
mkdir -p "${HOME}" "${work}/src" "${work}/nautilus/scripts" "${work}/bin"
target="${HOME}/Documents/Remarkable"

check() {
  if ! eval "${2}"; then
    printf 'FAIL: %s\n' "${1}" >&2
    exit 1
  fi
  printf 'ok: %s\n' "${1}"
}
run() {
  code=0
  "$@" >"${work}/out" 2>"${work}/err" || code=$?
}

printf 'pdf' >"${work}/src/a & b.pdf"
printf 'md' >"${work}/src/note.md"
printf 'other' >"${work}/src/note.PDF"
printf 'x' >"${work}/src/photo.jpg"
ln -s note.md "${work}/src/link.md"

run "${TOOL}"
check 'no arguments show help without side effects' '((code == 0)) && [[ ! -e "${target}" ]]'
run "${TOOL}" --no-notify --file "${work}/src/a & b.pdf" --file "${work}/src/note.md"
check 'files are copied' '((code == 0)) && cmp -s "${work}/src/a & b.pdf" "${target}/a & b.pdf" && [[ -f "${target}/note.md" ]]'
check 'originals stay' '[[ -f "${work}/src/note.md" ]]'
printf 'changed' >"${work}/src/note.md"
run "${TOOL}" --no-notify -- "${work}/src/note.md"
check 'an existing name is not overwritten' '((code == 1)) && [[ "$(<"${target}/note.md")" == md ]]'
run "${TOOL}" --no-notify -- "${work}/src/note.PDF"
check 'the same name with another extension is refused' '((code == 1)) && [[ ! -e "${target}/note.PDF" ]]'
run "${TOOL}" --no-notify -- "${work}/src/photo.jpg" "${work}/src/link.md" "${work}/src"
check 'other types, links, and folders are refused' '((code == 1)) && [[ "$(find "${target}" -mindepth 1 | wc -l)" == 2 ]]'
run "${TOOL}" --unknown
check 'an unknown option is a usage error' '((code == 2))'

# Menu: names from URIs, and markup in names is escaped in the notification.
printf '#!/bin/bash\nprintf "%%s\\n" "$@" >"%s/notice"\n' "${work}" >"${work}/bin/notify-send"
chmod +x "${work}/bin/notify-send"
ln -s "${TOOL}" "${work}/nautilus/scripts/Send to reMarkable"
rm "${target}/a & b.pdf"
PATH="${work}/bin:${PATH}" NAUTILUS_SCRIPT_SELECTED_URIS="file://${work}/src/a%20&%20b.pdf"$'\n' \
  run "${work}/nautilus/scripts/Send to reMarkable" 'a & b.pdf'
check 'the file manager selection is copied' '((code == 0)) && [[ -f "${target}/a & b.pdf" ]]'
check 'the notification escapes markup' 'grep -q "a &amp; b.pdf" "${work}/notice"'
