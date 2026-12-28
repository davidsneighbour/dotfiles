# Upgrade

`upgrade` upgrades all packaging systems of this workstation, one after another. The command is available everywhere through [`bin/upgrade`](../../bin/upgrade).

```bash
upgrade                       # run all steps
upgrade --check               # show available upgrades, install nothing, no sudo
upgrade apt snap              # run only these steps
upgrade --skip firmware       # run all steps except this one
upgrade --yes                 # do not let the package managers ask questions
upgrade node --help           # explain one step
```

Without arguments, the command runs all steps. This is a deliberate exception to the repository rule that a helper without arguments prints its help. Without `--yes`, APT and Homebrew can ask before they install.

Each step shows a table of the available upgrades before it installs them. A failed step does not stop the steps after it. The run ends with a summary on stdout and with notices about what is left to do, for example a restart. All other output goes to stderr. The results are also in the shared daily logfile `~/.logs/YYYYMMDD.log` (slug `upgrade`).

After an upgrade, the runner checks the packages again. When some are still outdated, for example a snap that is in use, the step is reported as incomplete and the exit status is 1.

## Password prompts

The command does not run as root. It uses `sudo` for single commands and prints the reason each time, also with `--quiet`. The password is the login password of the current user; only `sudo` reads it. `sudo` remembers it for some minutes, so a long run can ask again. Before the first step that does not need `sudo`, and at the end of the run, the command makes `sudo` forget the password (`sudo -k`). Install scripts of third-party packages can then not become root without a prompt. `fwupd` uses a system dialogue instead of `sudo`.

## Steps

| Step | Upgrades | Needs sudo |
| --- | --- | --- |
| `10-apt` | APT packages with `apt update` and `apt upgrade`. Never removes packages. | Yes |
| `15-snap` | Snaps. APT does not upgrade them. | Yes |
| `20-obsidian` | Obsidian, from the `.deb` file on GitHub, with `configs/installs/50-obsidian.sh`. | Yes |
| `25-ollama` | `ollama`, with its official installer. Restarts the service. | Yes |
| `30-starship` | Starship, with its official installer. | Yes |
| `35-hugo` | Hugo, with the `hugov` clone that manages the active `hugo` link. | For the link |
| `40-brew` | Homebrew itself, then its packages. Pinned packages stay. | No |
| `50-node` | nvm, and the latest released Node.js as the nvm `default`, with `configs/workspace/npm/cron-node-update.sh`. Pre-releases are never selected. Global packages move to the new version. Also the LTS runtime `node-cron`, where it exists. | No |
| `55-npm` | npm and the global packages of the default Node.js version. Linked local packages stay. | No |
| `60-uv` | `uv` and the tools installed with `uv tool`. | No |
| `65-claude` | Claude Code. | No |
| `70-vscode` | VS Code extensions. | No |
| `90-firmware` | Device firmware with `fwupd`. Always asks, also with `--yes`. | System dialogue |

A step is skipped when its program is not installed. Steps that need `sudo` run first, so that the password prompts come early.

Not included:

1. Docker images, because their versions are pinned in `containers/`.
2. The Argos GNOME extension, because its commit is pinned after a review. GNOME updates the other extensions.
3. Agent skills, because `agent-skills --update` changes and commits a lockfile after a review.
4. Applications from single `.deb` files without a repository, for example Discord and Docker Desktop. List them with `apt list --installed | grep local`.

## Add a step

Create `steps.d/NN-name.sh`. `NN` sets the order and `name` is the step name on the command line. Help, `--list`, and Bash completion find the file automatically. To turn a step off, rename the file, for example to `NN-name.sh.off`.

```bash
# shellcheck shell=bash disable=SC2034,SC2154 # the runner reads the STEP_ variables and sets the UPGRADE_ ones
STEP_TITLE='Flatpak applications'
STEP_ABOUT='upgrade all Flatpak applications.'

step_available() {
  command -v flatpak >/dev/null
}

step_upgrade() {
  upgrade_run flatpak update
}
```

| Function | Required | Purpose |
| --- | --- | --- |
| `step_available` | No | Return non-zero to skip the step on this machine. |
| `step_refresh` | No | Update package lists. Also runs with `--check`, so do not use `sudo` when `UPGRADE_CHECK_ONLY` is `1`. |
| `step_outdated` | No | Print one line per available upgrade with `upgrade_row NAME CURRENT NEW`, and nothing when all is up to date. Without this function, `step_upgrade` always runs, and `--check` reports "not checked". |
| `step_upgrade` | Yes | Install the upgrades. |

Each step runs in its own subshell without `set -e`: add `|| return 1` to commands that must succeed. Set `STEP_SUDO='yes'` in a step that uses `sudo`; before all other steps, `sudo` forgets the password. When `UPGRADE_YES` is `1`, tell the package manager not to ask questions.

Helpers from [`lib.sh`](lib.sh):

1. `upgrade_run COMMAND...` shows a command and runs it.
2. `upgrade_sudo REASON COMMAND...` explains the reason and runs the command as root.
3. `upgrade_sudo_unlock REASON` does the same before a program that calls `sudo` itself.
4. `upgrade_notice TEXT` shows a text after the summary.
5. `upgrade_row_if_newer NAME CURRENT NEW` prints a line only for a higher version.
6. `upgrade_github_latest OWNER/REPOSITORY` prints the latest release version on GitHub.

Run the tests with `bash tools/upgrade/tests/upgrade-test.sh`. They use stubs and install nothing.
