# Tools/msgvault

This folder contains msgvault helper commands used by scheduled and manual maintenance.

## Scheduled and manual sync

The main Dotbot profile includes [`cron.yaml`](cron.yaml). It restores sync every two minutes and backup every three hours, using the existing helpers and daily logs. To apply only these jobs, preserving other cron entries, run from the repository root:

```bash
dotbot -d "${HOME}/.dotfiles" -c tools/msgvault/cron.yaml
crontab -l
```

The archive, configuration, and account tokens must be available in `~/.msgvault`. The scheduled helpers include `/home/linuxbrew/.linuxbrew/bin` in `PATH`.

For a manual sync from any directory, run:

```bash
msgvault sync
```

Use `msgvault sync --verbose` for more detail. To save the transcript in the dotfiles daily log and update its last-run marker, use:

```bash
"${HOME}/.dotfiles/tools/msgvault/manual-sync.sh"
```

## Concurrency

A msgvault background daemon ([daemon migration guide](https://www.msgvault.io/docs/guides/daemon-migration/)) is the single writer to the archive; CLI commands talk to it over HTTP instead of opening the SQLite database directly. Concurrent mutating operations (sync, import, embeddings) queue inside the daemon and print a `Waiting: ...` message rather than racing on the database, so `sync.sh` and `manual-sync.sh` do not use a lock file of their own. Read-only commands still run immediately, even while a write is queued. `msgvault daemon status` shows whether the daemon is running.

## Re-authorise an account

msgvault accesses Gmail with an OAuth token, not with the account password. Google revokes these tokens when the account password changes, and when access is removed in [Google account permissions](https://myaccount.google.com/permissions). After that, every sync fails for that account with this error, and the error is logged:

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

Confirm that subsequent scheduled runs succeed by checking the log.

## `sync.sh`

Runs `msgvault sync --verbose`, writes the output of each run as one entry to the msgvault daily logfile `~/.logs/YYYYMMDD-msgvault.log` (slug `msgvault/sync`), and logs failures. The output is about 40 MB a day, so it does not go to the shared `~/.logs/YYYYMMDD.log`. Each run also updates the last-run marker `~/.local/state/msgvault/last-run`. Backups are managed separately by `backup` so the sync cronjob does not mirror config files or OAuth tokens.

Retired accounts: msgvault keeps old accounts in the archive and logs `Skipping <account> (no OAuth token ...)` for them on every run. Accounts listed in `DNB_MSGVAULT_IGNORED_ACCOUNTS` in `config.env` (space-separated) are filtered from the sync log. Currently this is `patrick@davids-neighbour.com`, which was replaced by `patrick@davidsneighbour.dev`.

Default paths:

* Log: `~/.logs/YYYYMMDD-msgvault.log` (slugs `msgvault/sync` and `msgvault/manual-sync`)
* Last-run marker: `~/.local/state/msgvault/last-run` (override with `DNB_MSGVAULT_STATE_FILE`)
* msgvault binary: resolved from `PATH`, including `/home/linuxbrew/.linuxbrew/bin` for scheduled runs; override sync helpers with `DNB_MSGVAULT_BIN`.

CLI option notes:

* --verbose — enable verbose helper diagnostics through `DNB_VERBOSE=1`.
* --quiet — disable helper diagnostics even when `DNB_VERBOSE=1`.
* --help — show help.

Example scheduled sync:

```cron
*/2 * * * * ${HOME}/.dotfiles/tools/msgvault/sync.sh
```

Functions/methods defined:

* `print_help`
* `parse_arguments`
* `dnb_msgvault_log`
* `dnb_msgvault_abort`
* `dnb_msgvault_filter_output`

Requirements:

* Bash, `msgvault`, and a configured log directory.

## `manual-sync.sh`

Runs a visible manual `msgvault sync --verbose` from a terminal. Its messages and the sync transcript go to `~/.logs/YYYYMMDD-msgvault.log` (slug `msgvault/manual-sync`), and it updates the last-run marker. The msgvault daemon puts concurrent runs (for example, a manual run during the scheduled cron sync) in a queue; the script has no lock of its own. See [Concurrency](#concurrency).

CLI option notes:

* `--msgvault-bin PATH`: msgvault executable path; default is `msgvault` from `PATH`.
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

## `backup`

Creates and verifies a msgvault backup snapshot repository using msgvault's native [backup format](https://www.msgvault.io/docs/usage/backup/) (`msgvault backup init/create/verify/list`), not a raw file copy. Snapshots are content-addressed and incremental: unchanged attachments and database pages are not re-stored, so repeat runs after the first full snapshot are fast (a same-day re-run with no new mail took ~2s and added 112B). `backup create` is proxied through the msgvault daemon, which briefly pauses conflicting maintenance operations to pin a consistent read of the database — so this is safe to run while `sync.sh`/`manual-sync.sh` are active.

Default paths:

* Source: `~/.msgvault`
* Target: `DNB_MSGVAULT_CONFIG_BACKUP_DIR` from `tools/msgvault/config.env`, currently `/mnt/storage/Backup/msgvault`
* Log: the shared daily logfile `~/.logs/YYYYMMDD.log` (slug `msgvault/backup`)
* Run times: `tools/msgvault/data/backup-durations.txt` (Git-ignored)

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

Duration tracking: every successful (non-dry-run) run appends one line to `data/backup-durations.txt` beside the script (Git-ignored) with the snapshot-creation time and total wrapper run time in seconds (`timestamp=... tag=... create_seconds=... total_seconds=...`), so run times can be analysed later, for example for capacity planning or to find a snapshot that suddenly takes much longer than usual. Override the path with `DNB_MSGVAULT_BACKUP_DURATIONS_FILE`.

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

Example scheduled backup (every three hours):

```cron
0 */3 * * * DNB_MSGVAULT_LOG_TO_STDOUT=0 ${HOME}/.dotfiles/bashrc/helpers/dnb-log --slug msgvault/backup --run -- ${HOME}/.dotfiles/tools/msgvault/backup --source "${HOME}/.msgvault"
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
