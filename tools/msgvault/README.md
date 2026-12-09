# Tools/msgvault

This folder contains standalone msgvault helper commands used by cron, Polybar, and manual maintenance.

## Concurrency

A msgvault background daemon ([daemon migration guide](https://www.msgvault.io/docs/guides/daemon-migration/)) is the single writer to the archive; CLI commands talk to it over HTTP instead of opening the SQLite database directly. Concurrent mutating operations (sync, import, embeddings) queue inside the daemon and print a `Waiting: ...` message rather than racing on the database, so `sync.sh` and `manual-sync.sh` do not use a lock file of their own. Read-only commands still run immediately, even while a write is queued. `msgvault daemon status` shows whether the daemon is running.

## Re-authorise an account

msgvault accesses Gmail with an OAuth token, not with the account password. Google revokes these tokens when the account password changes, and when access is removed in [Google account permissions](https://myaccount.google.com/permissions). After that, every sync fails for that account with this error, and the Polybar icon turns red:

```text
pkollitsch@gmail.com: sync failed: get profile: unauthorized (401): token may be invalid
```

To fix it, force a new OAuth flow for the affected account:

```bash
msgvault add-account pkollitsch@gmail.com --force
```

`--force` is required. Without it, `add-account` finds the existing (revoked) token file in `~/.msgvault/tokens/`, and skips the browser sign-in. With `--force`, it deletes the old token and opens the browser for a fresh authorisation. Sign in with the same Google account that you give on the command line. The archived mail is not changed.

Then confirm that the sync works again:

```bash
tools/msgvault/manual-sync.sh --verbose
```

The next successful `sync.sh` run removes the `msgvault-sync` Polybar issue, and the icon goes back to green.

## `sync.sh`

Runs `msgvault sync --verbose`, writes the output of each run as one entry to the msgvault daily logfile `~/.logs/YYYYMMDD-msgvault.log` (slug `msgvault/sync`), and records a Polybar issue when sync fails. The output is about 40 MB a day, so it does not go to the shared `~/.logs/YYYYMMDD.log`. Each run also updates the last-run marker `~/.local/state/msgvault/last-run`, which `indicator.sh` reads. Backups are managed separately by `backup` so the sync cronjob does not mirror config files or OAuth tokens.

Polybar status: when sync fails, `sync.sh` adds the `msgvault-sync` issue to `~/.config/polybar/issues.toml` (via `dnb_msgvault_add_polybar_issue` from `bashrc/lib/45-workspace/dnb-issues.bash`), and `indicator.sh` shows the icon in red. The next successful sync removes the issue again (via `dnb_polybar_issue_remove`), so the icon goes back to green.

Retired accounts: msgvault keeps old accounts in the archive and logs `Skipping <account> (no OAuth token ...)` for them on every run. Accounts listed in `DNB_MSGVAULT_IGNORED_ACCOUNTS` in `config.env` (space-separated) are filtered from the sync log. Currently this is `patrick@davids-neighbour.com`, which was replaced by `patrick@davidsneighbour.dev`.

Default paths:

* Log: `~/.logs/YYYYMMDD-msgvault.log` (slugs `msgvault/sync` and `msgvault/manual-sync`)
* Last-run marker: `~/.local/state/msgvault/last-run` (override with `DNB_MSGVAULT_STATE_FILE`)
* msgvault binary: `~/.local/bin/msgvault`

CLI option notes:

* --verbose — enable verbose helper diagnostics through `DNB_VERBOSE=1`.
* --quiet — disable helper diagnostics even when `DNB_VERBOSE=1`.
* --help — show help.

The `locutus` sync cron entry is managed in `configs/dotbot/config.host-locutus.yaml`:

```cron
*/2 * * * * ${HOME}/.dotfiles/tools/msgvault/sync.sh
```

Functions/methods defined:

* `print_help`
* `parse_arguments`
* `dnb_msgvault_log`
* `dnb_msgvault_abort`
* `dnb_msgvault_report_failure`
* `dnb_msgvault_clear_failure`
* `dnb_msgvault_filter_output`

Requirements:

* Bash, `msgvault`, configured log directory, and `bashrc/lib/45-workspace/dnb-issues.bash` for `dnb_msgvault_add_polybar_issue` and `dnb_polybar_issue_remove`.

## `indicator.sh`

Prints the msgvault status indicator text consumed by Polybar. It checks Polybar issue state and the age of the last-run marker `~/.local/state/msgvault/last-run`, and optionally appends an unread count.

CLI option notes:

* --issues-file PATH — TOML issues file to read; default is `~/.config/polybar/issues.toml`.
* --settings-file PATH — Polybar colour settings file.
* --unread-file PATH — optional plain-text unread count file.
* `--state-file PATH`: last-run marker; default is `~/.local/state/msgvault/last-run`.
* `--log-dir PATH`: ignored; accepted so a running Polybar with an older configuration keeps working.
* --healthy-window-minutes NUMBER — freshness window in minutes; default is 5.
* --show-unread — append unread count when available.
* --verbose — print debug messages to stderr.
* --help — show help.

Functions/methods defined:

* `usage`
* `log_debug`
* `get_colour`
* `get_unread_count`
* `seconds_since_last_run`

Requirements:

* Bash, Python 3 with `tomllib` when issue parsing is available, and readable Polybar colour settings.

## `manual-sync.sh`

Runs a visible manual `msgvault sync --verbose` for launchers such as Polybar click actions. Its messages and the sync transcript go to `~/.logs/YYYYMMDD-msgvault.log` (slug `msgvault/manual-sync`), and it updates the last-run marker. The msgvault daemon puts concurrent runs (for example, a manual run during the scheduled cron sync) in a queue; the script has no lock of its own. See [Concurrency](#concurrency) below.

CLI option notes:

* --msgvault-bin PATH — msgvault executable path; default is `~/.local/bin/msgvault`.
* --pause-on-exit — wait for Enter before exiting, useful from terminal launchers.
* --verbose — print extra progress messages.
* --help — show help.

Functions/methods defined:

* `usage`
* `parse_args`
* `source_libs`
* `init_logging`
* `log_verbose`
* `pause_before_exit`
* `abort_run`
* `run_msgvault_sync`
* `main`

Requirements:

* Bash, `msgvault`, and the repository logging libraries under `bashrc/lib/00-core/`.

## Polybar caller

The Polybar module in `configs/session/polybar/configs/07-module-msgvault.ini` calls these helper commands directly:

```ini
exec = ${HOME}/.dotfiles/tools/msgvault/indicator.sh --issues-file ~/.config/polybar/issues.toml --healthy-window-minutes 5 --show-unread
click-left = xfce4-terminal --title "msgvault sync" --command "${HOME}/.dotfiles/tools/msgvault/manual-sync.sh --pause-on-exit --verbose"
```

## `backup`

Creates and verifies a msgvault backup snapshot repository using msgvault's native [backup format](https://www.msgvault.io/docs/usage/backup/) (`msgvault backup init/create/verify/list`), not a raw file copy. Snapshots are content-addressed and incremental: unchanged attachments and database pages are not re-stored, so repeat runs after the first full snapshot are fast (a same-day re-run with no new mail took ~2s and added 112B). `backup create` is proxied through the msgvault daemon, which briefly pauses conflicting maintenance operations to pin a consistent read of the database — so this is safe to run while `sync.sh`/`manual-sync.sh` are active.

Default paths:

* Source: `~/.msgvault`
* Target: `DNB_MSGVAULT_CONFIG_BACKUP_DIR` from `tools/msgvault/config.env`, currently `/mnt/storage/Backup/msgvault`
* Log: the shared daily logfile `~/.logs/YYYYMMDD.log` (slug `msgvault/backup`)
* Duration log: `~/.logs/msgvault/backup-durations.log`

The backup target is configured in the sourceable `config.env` file in this
folder:

```bash
DNB_MSGVAULT_CONFIG_BACKUP_DIR="/mnt/storage/Backup/msgvault"
```

Set `DNB_MSGVAULT_BACKUP_DIR` in the environment to override the configured
default for one run.

What it backs up:

* The msgvault SQLite archive database.
* Attachments referenced by the archive.
* Deleted-content audit data when present.
* `config.toml` and OAuth token files (`--include-config --include-tokens --allow-plaintext-secrets`).

msgvault backup repositories are not encrypted yet, so config/tokens land in the repository in plaintext. That's an acceptable trade-off here specifically because `TARGET` (`/mnt/storage/Backup/msgvault`) is locally-attached, access-controlled storage — not shared, synced, or remotely reachable. If `TARGET` ever changes to something less trusted, drop these three flags from `create_backup()` in the `backup` script first.

CLI option notes:

* --source PATH — msgvault home directory; default is `~/.msgvault`.
* --target PATH — msgvault backup repository; default comes from `config.env`.
* --tag TAG — snapshot label; defaults to `msgvault-YYYYMMDD-HHMMSS`.
* --skip-verify — skip verification after the snapshot is created.
* --verify-all — run a full verification of all snapshots.
* --dry-run — print the planned repository and backup commands without changing files.
* --verbose — print additional progress and pass verbose mode to msgvault.
* --quiet — disable verbose mode even when `DNB_VERBOSE=1`.
* --help — show help.

Duration tracking: every successful (non-dry-run) run appends one line to `~/.logs/msgvault/backup-durations.log` with the snapshot-creation time and total wrapper run time in seconds (`timestamp=... tag=... create_seconds=... total_seconds=...`), so run times can be analysed later (e.g. capacity planning, spotting a snapshot that suddenly takes much longer than usual). Override the path with `DNB_MSGVAULT_BACKUP_DURATIONS_FILE`.

Manual usage examples:

```bash
tools/msgvault/backup
tools/msgvault/backup --dry-run
tools/msgvault/backup --verify-all
tools/msgvault/backup --source "${HOME}/.msgvault"
```

Restore-test manually into a temporary directory:

```bash
rm -rf /tmp/msgvault-restore-test
source tools/msgvault/config.env
msgvault --home "${HOME}/.msgvault" backup restore \
  --repo "${DNB_MSGVAULT_CONFIG_BACKUP_DIR}" \
  --target /tmp/msgvault-restore-test

msgvault --home /tmp/msgvault-restore-test stats
```

The `locutus` backup cron entry (every 3 hours) is managed in `configs/dotbot/config.host-locutus.yaml`:

```cron
0 */3 * * * LOG_FILE="${HOME}/.logs/msgvault/backup-$(date +\%Y\%m\%d-\%H\%M).log"; mkdir -p "${HOME}/.logs/msgvault" && DNB_MSGVAULT_BACKUP_LOG_FILE="${LOG_FILE}" DNB_MSGVAULT_LOG_TO_STDOUT=0 ${HOME}/.dotfiles/tools/msgvault/backup --source "${HOME}/.msgvault" >> "${LOG_FILE}" 2>&1
```

Functions/methods defined:

* `print_help`
* `log_line`
* `log_info`
* `log_verbose`
* `die`
* `record_backup_duration`
* `handle_error`
* `shell_quote`
* `run_command`
* `require_command`
* `target_is_empty`
* `target_has_repository_shape`
* `msgvault_base_command`
* `verify_repository_readable`
* `init_repository`
* `ensure_repository`
* `create_default_tag`
* `create_backup`
* `verify_backup`
* `list_backups`
* `parse_arguments`
* `validate_arguments`
* `main`

Requirements:

* Bash and `msgvault` v0.17.0 or newer.
