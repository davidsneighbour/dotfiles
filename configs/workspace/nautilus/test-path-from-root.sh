#!/bin/bash
# Isolated tests: stubs replace the clipboard and the notification command.
set -Eeuo pipefail
TOOL="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/path-from-root"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT
mkdir -p "${work}/bin" "${work}/my folder"
touch "${work}/my folder/a file.txt"
ln -s "${work}/my folder" "${work}/link"
printf '#!/bin/bash\ncat >"%s"\n' "${work}/clipboard" >"${work}/bin/wl-copy"
printf '#!/bin/bash\nprintf "%%s\\n" "$@" >"%s"\n' "${work}/notification" >"${work}/bin/notify-send"
chmod +x "${work}/bin/"*
export PATH="${work}/bin:${PATH}"
unset "${!NAUTILUS_SCRIPT_@}"

# Compare bytes, because a final newline must not reach the clipboard.
expect() {
  printf '%s' "${1}" | cmp - "${work}/clipboard"
  rm -f "${work}/clipboard"
}
refuse() {
  local code=0
  "$@" 2>/dev/null || code="$?"
  [[ "${code}" == 2 && ! -e "${work}/clipboard" ]]
}

cd "${work}"
"${TOOL}" --path 'my folder/a file.txt' --path link
expect "${work}/my folder/a file.txt"$'\n'"${work}/link"
[[ "$("${TOOL}")" == "$("${TOOL}" --help)" ]]
refuse "${TOOL}" --path "${work}/missing"
refuse "${TOOL}" --path
refuse "${TOOL}" --unknown

export NAUTILUS_SCRIPT_CURRENT_URI="file://${work}"
# GNOME Files passes names as arguments and full paths in the environment.
NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${work}/my folder/a file.txt"$'\n' "${TOOL}" 'a file.txt'
expect "${work}/my folder/a file.txt"
NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${work}/my folder"$'\n'"${work}/link"$'\n' "${TOOL}" 'my folder' link
expect "${work}/my folder"$'\n'"${work}/link"
"${TOOL}"
expect "${work}"
refuse env NAUTILUS_SCRIPT_SELECTED_URIS=$'sftp://host/file\n' "${TOOL}" file
[[ -s "${work}/notification" ]]
refuse env NAUTILUS_SCRIPT_CURRENT_URI=trash:/// "${TOOL}"

# Control characters in names must not reach the clipboard.
bad="${work}/bad"$'\n'"name"
mkdir "${bad}"
refuse "${TOOL}" --path "${bad}"
refuse env NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${bad}"$'\n' \
  NAUTILUS_SCRIPT_SELECTED_URIS="file://${work}/bad%0Aname"$'\n' "${TOOL}" bad
refuse env NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${work}/"$'a\rb\n' "${TOOL}" x
cd "${bad}"
refuse "${TOOL}"
printf 'Path from root tests passed.\n'
