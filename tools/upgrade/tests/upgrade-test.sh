#!/bin/bash
# shellcheck disable=SC2016 # stub bodies are expanded when the stub runs
#
# Tests for the upgrade command. They run the real runner with temporary step
# files, and the real steps with stub commands in PATH. Nothing is installed
# and the real sudo is never called.

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
UPGRADE="${SCRIPT_DIR}/../upgrade"
REAL_STEPS="$(cd -- "${SCRIPT_DIR}/../steps.d" && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/upgrade-test.XXXXXX")" || exit 1
trap 'rm -rf -- "${TMP}"' EXIT

export DNB_LOG_FILE="${TMP}/test.log" DNB_UI_FORMAT=plain
unset DNB_VERBOSE DNB_UI_QUIET
mkdir -p "${TMP}/steps" "${TMP}/real" "${TMP}/bin"
export PATH="${TMP}/bin:${PATH}"
export STATE="${TMP}/state"
failures=0

fail() {
  printf 'FAIL: %s\n' "${1}" >&2
  failures=$((failures + 1))
}

# run EXPECTED_STATUS ARG...: run upgrade, keep stdout in OUT and stderr in ERR.
run() {
  local expected="${1}" status=0

  shift
  OUT="$("${UPGRADE}" "$@" 2>"${TMP}/stderr" </dev/null)" || status="$?"
  ERR="$(<"${TMP}/stderr")"
  [[ "${status}" == "${expected}" ]] || fail "upgrade $*: exit status ${status}, expected ${expected}: ${ERR}"
}

has() {
  [[ "${1}" == *"${2}"* ]] || fail "${3}: missing \"${2}\" in: ${1}"
}

lacks() {
  [[ "${1}" != *"${2}"* ]] || fail "${3}: unexpected \"${2}\""
}

stub() {
  printf '#!/bin/bash\n%s\n' "${2}" >"${TMP}/bin/${1}"
  chmod +x "${TMP}/bin/${1}"
}

export CALLS="${TMP}/calls"
stub sudo 'printf "sudo %s\n" "$*" >>"${CALLS}"
[[ "${1}" == -n ]] && exit "${SUDO_CACHED:-0}"
exit 0'

# Runner -------------------------------------------------------------------

export UPGRADE_STEPS_DIR="${TMP}/steps"
cat >"${TMP}/steps/10-good.sh" <<'STEP'
STEP_TITLE='Good'
STEP_ABOUT='about good'
step_outdated() { [[ -e "${STATE}" ]] || upgrade_row tool 1.0 2.0; }
step_upgrade() { upgrade_notice 'remember this'; upgrade_run touch "${STATE}"; }
STEP
cat >"${TMP}/steps/20-broken.sh" <<'STEP'
STEP_TITLE='Broken'
step_outdated() { upgrade_row tool 1.0 2.0; }
step_upgrade() { return 7; }
STEP
cat >"${TMP}/steps/30-stuck.sh" <<'STEP'
STEP_TITLE='Stuck'
step_outdated() { upgrade_row held 1.0 2.0; }
step_upgrade() { return 0; }
STEP
cat >"${TMP}/steps/40-missing.sh" <<'STEP'
STEP_TITLE='Missing'
step_available() { return 1; }
step_upgrade() { touch "${STATE}-missing"; }
STEP
cat >"${TMP}/steps/50-exits.sh" <<'STEP'
STEP_TITLE='Exits'
step_upgrade() { exit 0; }
STEP
cat >"${TMP}/steps/60-self.sh" <<'STEP'
STEP_TITLE='Self'
step_upgrade() { touch "${STATE}-self"; }
STEP

run 0 --help
has "${OUT}" 'good        Good' 'help lists the steps'
run 0 good --help
has "${OUT}" 'about good' 'step help'
run 0 --list
[[ "$(wc -l <<<"${OUT}")" == 6 ]] || fail 'list shows all steps'
run 2 --nonsense
run 2 nonsense
run 2 --only

run 0 --check
[[ ! -e "${CALLS}" ]] || fail '--check must not call sudo'
[[ ! -e "${STATE}" && ! -e "${STATE}-self" ]] || fail '--check must not upgrade'
has "${OUT}" '1 available' 'check summary'
has "${OUT}" 'not checked' 'check of a tool without a list'

run 1
[[ -e "${STATE}" && -e "${STATE}-self" ]] || fail 'steps after a failed step must run'
[[ ! -e "${STATE}-missing" ]] || fail 'an unavailable step must not run'
has "${OUT}" '1 upgraded' 'summary: upgraded'
has "${OUT}" 'declined or failed' 'summary: failed'
has "${OUT}" '1 of 1 not upgraded' 'summary: incomplete'
has "${OUT}" 'not installed' 'summary: skipped'
has "${OUT}" 'ended without a result' 'summary: exit in a step'
has "${ERR}" 'remember this' 'notice'
lacks "${OUT}" 'touch' 'stdout carries only the summary'

run 0 good self
has "${OUT}" 'up to date' 'second run'
lacks "${OUT}" 'Broken' 'step selection'
run 0 --only 10-good --only=self --skip self
lacks "${OUT}" 'Self' 'skip'

# Real steps with stubs ----------------------------------------------------

export UPGRADE_STEPS_DIR="${REAL_STEPS}"
stub apt 'exit 0'
stub apt-get '[[ "$*" == *autoremove* ]] && { echo "Remv old [1]"; exit 0; }
grep -q "apt .*upgrade" "${CALLS}" 2>/dev/null && exit 0
echo "Inst curl [8.1-1] (8.2-1 Ubuntu:26.10 [amd64])"
echo "Inst newlib (1.0 Ubuntu:26.10 [amd64])"
echo "Conf curl (8.2-1 Ubuntu:26.10 [amd64])"'

: >"${CALLS}"
run 0 apt --check
[[ ! -s "${CALLS}" ]] || fail 'apt --check must not call sudo'
grep -Eq '^curl +8\.1-1 +8\.2-1$' <<<"${ERR}" || fail 'apt: upgraded package row'
grep -Eq '^newlib +\(new\) +1\.0$' <<<"${ERR}" || fail 'apt: new package row'

run 0 apt --yes
has "$(<"${CALLS}")" 'Lock::Timeout=120 update' 'apt update'
has "$(<"${CALLS}")" 'Lock::Timeout=120 upgrade --yes' 'apt upgrade'
has "${ERR}" 'Administrator rights (sudo) are needed: APT' 'sudo reason'
has "${ERR}" 'sudo apt autoremove' 'autoremove notice'
has "${OUT}" '2 upgraded' 'apt summary'

run 0 apt --quiet
has "${ERR}" 'Administrator rights (sudo) are needed' 'sudo reason with --quiet'

# Without a cached password and without a terminal, sudo must not be tried.
: >"${CALLS}"
export SUDO_CACHED=1
OUT="$(setsid --wait "${UPGRADE}" apt 2>"${TMP}/stderr" </dev/null)" && fail 'apt without a terminal must fail'
has "$(<"${TMP}/stderr")" 'no terminal' 'sudo without a terminal'
lacks "$(<"${CALLS}")" 'update' 'no apt without sudo'
unset SUDO_CACHED

# sudo must forget the password before steps that do not need it.
mkdir "${TMP}/order"
cat >"${TMP}/order/10-root.sh" <<'STEP'
STEP_TITLE='Root'
STEP_SUDO='yes'
step_upgrade() { upgrade_sudo 'a test' first; }
STEP
sed 's/first/second/' "${TMP}/order/10-root.sh" >"${TMP}/order/20-root2.sh"
cat >"${TMP}/order/30-user.sh" <<'STEP'
STEP_TITLE='User'
step_upgrade() { echo user-step >>"${CALLS}"; }
STEP
export UPGRADE_STEPS_DIR="${TMP}/order"
: >"${CALLS}"
run 0
[[ "$(grep -v -- '-n -v' "${CALLS}" | paste -sd,)" == 'sudo first,sudo second,sudo -k,user-step' ]] ||
  fail "sudo -k order: $(paste -sd, "${CALLS}")"
: >"${CALLS}"
run 0 root
[[ "$(tail -n 1 "${CALLS}")" == 'sudo -k' ]] || fail 'sudo -k at the end of the run'
: >"${CALLS}"
run 0 user
[[ "$(paste -sd, "${CALLS}")" == 'sudo -k,user-step' ]] || fail 'sudo -k for a password from before the run'
export UPGRADE_STEPS_DIR="${REAL_STEPS}"

# Hugo: sudo must forget the password before the new binary runs.
mkdir -p "${TMP}/hugov/executables"
cat >"${TMP}/hugov/executables/hugo-v1.0.0" <<'STUB'
#!/bin/bash
echo "hugo-run" >>"${CALLS}"
if [[ -e "${STATE}-hugo" ]]; then echo 'hugo v2.0.0'; else echo 'hugo v1.0.0'; fi
STUB
cat >"${TMP}/hugov/hugov" <<'STUB'
#!/bin/bash
echo "hugov" >>"${CALLS}"
touch "${STATE}-hugo"
STUB
chmod +x "${TMP}/hugov/hugov" "${TMP}/hugov/executables/hugo-v1.0.0"
ln -s "${TMP}/hugov/executables/hugo-v1.0.0" "${TMP}/bin/hugo"
stub curl 'printf "https://github.com/x/y/releases/tag/v2.0.0"'
: >"${CALLS}"
run 0 hugo
[[ "$(uniq "${CALLS}" | paste -sd,)" == 'sudo -k,hugo-run,hugov,sudo -k,hugo-run' ]] ||
  fail "hugo: sudo -k order: $(paste -sd, "${CALLS}")"

# The Obsidian installer must download into a private folder.
stub dpkg-query 'if [[ -e "${STATE}-obsidian" ]]; then echo 2.0.0; else echo 1.0.0; fi'
stub curl 'printf "https://github.com/x/y/releases/tag/v2.0.0"'
stub bash 'for a in "$@"; do [[ "${a}" == --download-dir=* ]] && stat -c %a "${a#*=}" >"${STATE}-obsidian"; done
exit 0'
run 0 obsidian
[[ "$(cat "${STATE}-obsidian")" == 700 ]] || fail 'obsidian: private download folder'
rm -f "${TMP}/bin/bash" "${TMP}/bin/curl" "${TMP}/bin/dpkg-query"

stub snap 'if [[ "${1}" == list ]]; then
  printf "Name Version Rev\nfirefox 1.0 5\nother 3 1\n"
else
  printf "Name Version Rev\nfirefox 2.0 6\n"
fi'
run 0 snap --check
grep -Eq '^firefox +1\.0 +2\.0$' <<<"${ERR}" || fail 'snap: row'
lacks "${ERR}" 'other' 'snap: current snap'

# Flatpak: separate user and system installations, including runtime rebuilds.
stub flatpak 'printf "flatpak %s\n" "$*" >>"${CALLS}"
case "${1}" in
list)
  if [[ "$*" == *--user* ]]; then
    printf "app/be.alexandervanhee.gradia/x86_64/stable\t1.13.0\taaaa1111\nruntime/org.gnome.Platform/x86_64/51\t\tbbbb2222\n"
  else
    printf "app/be.alexandervanhee.gradia/x86_64/stable\t1.12.0\tcccc3333\n"
  fi ;;
remote-ls)
  [[ "${FLATPAK_FAIL:-0}" == 0 ]] || exit 1
  [[ ! -e "${STATE}-flatpak" ]] || exit 0
  if [[ "$*" == *--user* ]]; then
    printf "app/be.alexandervanhee.gradia/x86_64/stable\t1.14.0\tdddd4444\nruntime/org.gnome.Platform/x86_64/51\t\teeee5555\n"
  else
    printf "app/be.alexandervanhee.gradia/x86_64/stable\t1.14.0\tdddd4444\n"
  fi ;;
update)
  [[ "${FLATPAK_STUCK:-0}" == 1 ]] || touch "${STATE}-flatpak" ;;
*) exit 2 ;;
esac'
: >"${CALLS}"
run 0 flatpak --check
has "${OUT}" '3 available' 'flatpak: count both scopes and runtime'
has "${ERR}" 'stable (user)' 'flatpak: user scope'
has "${ERR}" 'stable (system)' 'flatpak: system scope'
grep -Eq '1\.13\.0 +1\.14\.0' <<<"${ERR}" || fail 'flatpak: version row'
grep -Eq 'bbbb2222 +eeee5555' <<<"${ERR}" || fail 'flatpak: runtime commit row'
lacks "$(<"${CALLS}")" 'flatpak update' 'flatpak: check must not update'
lacks "$(<"${CALLS}")" 'sudo' 'flatpak: check must not call sudo'
run 0 flatpak --yes
has "$(<"${CALLS}")" 'flatpak update --assumeyes' 'flatpak: non-interactive update'
has "${OUT}" '3 upgraded' 'flatpak: verify after updating'
run 0 flatpak
has "${OUT}" 'up to date' 'flatpak: current'
rm -f "${STATE}-flatpak"
: >"${CALLS}"
export FLATPAK_STUCK=1
run 1 flatpak
has "$(<"${CALLS}")" 'flatpak update' 'flatpak: interactive update'
lacks "$(<"${CALLS}")" '--assumeyes' 'flatpak: preserve confirmation'
has "${OUT}" '3 of 3 not upgraded' 'flatpak: remaining updates'
unset FLATPAK_STUCK
export FLATPAK_FAIL=1
run 1 flatpak --check
has "${OUT}" 'could not check' 'flatpak: report remote failure'
unset FLATPAK_FAIL

if [[ "${failures}" -gt 0 ]]; then
  printf '%s upgrade test(s) failed.\n' "${failures}" >&2
  exit 1
fi
printf 'All upgrade tests passed.\n'
