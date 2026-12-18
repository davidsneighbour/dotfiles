# shellcheck shell=bash
# DNB_OPTIONAL_PATH is set here and read by the caller.
# shellcheck disable=SC2034

# dnb_optional
#
# Check an optional program at shell startup and record the result, so that
# the `optional-tools` helper can list the programs that a shell skipped.
# Use it instead of `command -v` or `[ -f ... ]` wherever startup code runs
# only when a program is installed.
#
# Parameters:
#   --name <name>        Name to show in the report. Default: the command name.
#   --command <name>     Present when the command is on PATH.
#   --file <path>        Present when the path is a readable regular file.
#   --executable <path>  Present when the path is an executable file.
#   --purpose <text>     What the startup does with the program.
#   --help               Show help.
#
# Give one --command, or one or more --file or --executable options. With more
# than one path, the program is present when any of them matches; the first
# match wins.
#
# Behaviour:
#   - Returns 0 when the program is present, 1 when it is missing, and 2 for
#     usage errors.
#   - Sets DNB_OPTIONAL_PATH to the matched command path or file, or to an
#     empty string when the program is missing.
#   - Appends one record to the shell array __DNB_OPTIONAL_RECORDS. The array
#     is not exported, so every shell process starts with an empty list.
#   - Prints nothing.
#
# Examples:
#   if dnb_optional --command fzf --purpose 'key bindings and fuzzy completion'; then
#     eval "$(fzf --bash)"
#   fi
#   if dnb_optional --name autojump --file /usr/share/autojump/autojump.bash; then
#     source "${DNB_OPTIONAL_PATH}"
#   fi
#
# Requirements:
#   - bash

dnb_optional() {
  local name='' purpose='' command_name='' path='' found='' kind='' checked=''
  local -a files=() executables=()

  while [[ "$#" -gt 0 ]]; do
    case "${1}" in
    --help)
      cat <<EOF
Usage: ${FUNCNAME[0]} [options]

Description:
  Check an optional program at shell startup and record the result for the
  optional-tools helper. Returns 0 when present, 1 when missing, 2 for usage errors.

Options:
      --name <name>         Name to show in the report
      --command <name>      Present when the command is on PATH
      --file <path>         Present when the path is a readable regular file
      --executable <path>   Present when the path is an executable file
      --purpose <text>      What the startup does with the program
  -h, --help                Show help without side effects

Examples:
  ${FUNCNAME[0]} --command fzf --purpose 'key bindings and fuzzy completion'
  ${FUNCNAME[0]} --name autojump --file /usr/share/autojump/autojump.bash
EOF
      return 0
      ;;
    -h)
      "${FUNCNAME[0]}" --help
      return 0
      ;;
    --name | --command | --file | --executable | --purpose)
      if [[ "$#" -lt 2 || -z "${2}" ]]; then
        printf '%s: %s needs a value\n' "${FUNCNAME[0]}" "${1}" >&2
        return 2
      fi
      case "${1}" in
      --name) name="${2}" ;;
      --command) command_name="${2}" ;;
      --file) files+=("${2}") ;;
      --executable) executables+=("${2}") ;;
      *) purpose="${2}" ;; # --purpose
      esac
      shift 2
      ;;
    *)
      printf '%s: unknown argument: %s\n' "${FUNCNAME[0]}" "${1}" >&2
      return 2
      ;;
    esac
  done

  DNB_OPTIONAL_PATH=''

  if [[ -n "${command_name}" ]]; then
    if [[ "${#files[@]}" -gt 0 || "${#executables[@]}" -gt 0 ]]; then
      printf '%s: use either --command or --file/--executable\n' "${FUNCNAME[0]}" >&2
      return 2
    fi
    kind='command'
    checked="${command_name}"
    [[ -n "${name}" ]] || name="${command_name}"
    found="$(type -P -- "${command_name}" 2>/dev/null)" || found=''
  elif [[ "${#files[@]}" -gt 0 || "${#executables[@]}" -gt 0 ]]; then
    if [[ -z "${name}" ]]; then
      printf '%s: --name is required with --file or --executable\n' "${FUNCNAME[0]}" >&2
      return 2
    fi
    kind='file'
    for path in "${files[@]}"; do
      checked+="${checked:+ or }${path}"
      if [[ -z "${found}" && -f "${path}" && -r "${path}" ]]; then
        found="${path}"
      fi
    done
    for path in "${executables[@]}"; do
      checked+="${checked:+ or }${path}"
      if [[ -z "${found}" && -f "${path}" && -x "${path}" ]]; then
        found="${path}"
      fi
    done
  else
    printf '%s: --command, --file, or --executable is required\n' "${FUNCNAME[0]}" >&2
    return 2
  fi

  # Record where the check is, relative to the dotfiles folder when possible.
  # The startup reaches the same file through ~/.dotfiles (a link) and through
  # the real DOTFILES_PATH from ~/.env, so remove both forms.
  local source_file="${BASH_SOURCE[1]:-shell}"
  local source_line="${BASH_LINENO[0]:-0}"
  if [[ -n "${DOTFILES_PATH:-}" ]]; then
    source_file="${source_file#"${DOTFILES_PATH%/}/"}"
  fi
  source_file="${source_file#"${HOME}/.dotfiles/"}"
  source_file="${source_file#"${HOME}/"}"

  # Tabs and new lines would break the record format.
  purpose="${purpose//[$'\t\n']/ }"
  checked="${checked//[$'\t\n']/ }"

  __DNB_OPTIONAL_RECORDS+=("$([[ -n "${found}" ]] && printf 'found' || printf 'missing')"$'\t'"${name}"$'\t'"${kind}"$'\t'"${checked}"$'\t'"${purpose}"$'\t'"${source_file}:${source_line}")

  DNB_OPTIONAL_PATH="${found}"
  [[ -n "${found}" ]]
}

# dnb_optional_records
#
# Print the records that dnb_optional collected in this shell, one per line,
# without duplicates. A login shell runs some checks twice (from .profile and
# from bashrc); the last result of a check wins.
#
# Format (tab-separated): status, name, kind, checked, purpose, source:line
# status is `found` or `missing`; kind is `command` or `file`.
#
# Requirements:
#   - bash

dnb_optional_records() {
  local record='' key=''
  local -A last=()
  local -a order=()

  for record in "${__DNB_OPTIONAL_RECORDS[@]}"; do
    key="${record#*$'\t'}"
    key="${key%%$'\t'*}"$'\t'"${record##*$'\t'}"
    [[ -n "${last[${key}]+set}" ]] || order+=("${key}")
    last["${key}"]="${record}"
  done

  for key in "${order[@]}"; do
    printf '%s\n' "${last[${key}]}"
  done
}
