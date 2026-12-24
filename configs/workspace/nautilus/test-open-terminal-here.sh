#!/bin/bash
# Isolated tests: stubs replace the terminal and the notification command.
set -Eeuo pipefail
TOOL="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/open-terminal-here"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT
mkdir -p "${work}/bin" "${work}/my folder/sub"
touch "${work}/my folder/a file.txt"
ln -s "${work}/my folder/sub" "${work}/link"
for stub in xdg-terminal-exec notify-send; do
  printf '#!/bin/bash\nprintf "%%s\\n" "$@" >"%s"\n' "${work}/${stub}.out" >"${work}/bin/${stub}"
done
chmod +x "${work}/bin/"*
export PATH="${work}/bin:${PATH}"
unset "${!NAUTILUS_SCRIPT_@}"

expect() {
  local actual
  actual="$(cat "${work}/xdg-terminal-exec.out")"
  rm -f "${work}/xdg-terminal-exec.out"
  [[ "${actual}" == "--dir=${1}" ]] || {
    printf 'Expected %s, got %s\n' "${1}" "${actual}" >&2
    exit 1
  }
}
refuse() {
  local code=0
  "$@" 2>/dev/null || code="$?"
  [[ "${code}" == 2 && ! -e "${work}/xdg-terminal-exec.out" ]]
}

"${TOOL}" --path "${work}/my folder"
expect "${work}/my folder"
"${TOOL}" --path "${work}/my folder/a file.txt"
expect "${work}/my folder"
"${TOOL}" --path "${work}/link"
expect "${work}/link"
[[ "$("${TOOL}")" == "$("${TOOL}" --help)" ]]
refuse "${TOOL}" --path "${work}/missing"
refuse "${TOOL}" --unknown

export NAUTILUS_SCRIPT_CURRENT_URI="file://${work}"
cd "${work}"
# GNOME Files passes names as arguments and full paths in the environment.
NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${work}/my folder/sub"$'\n' "${TOOL}" 'sub'
expect "${work}/my folder/sub"
NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="${work}/my folder/a file.txt"$'\n'"${work}/link"$'\n' "${TOOL}" 'a file.txt' link
expect "${work}/my folder"
"${TOOL}"
expect "${work}"
refuse env NAUTILUS_SCRIPT_SELECTED_URIS=$'sftp://host/file\n' "${TOOL}" file
[[ -s "${work}/notify-send.out" ]]
refuse env NAUTILUS_SCRIPT_CURRENT_URI=trash:/// "${TOOL}"
printf 'Open terminal here tests passed.\n'
