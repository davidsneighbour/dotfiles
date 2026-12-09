# Bashrc/cronjobs documentation

This folder contains automation scripts for cron or other scheduled runs. Cron entries run through `bashrc/helpers/dnb-log --slug cron/<name> --run -- <command>`, which writes the output of each run as one entry to the shared daily logfile `~/.logs/YYYYMMDD.log`.

## `docker-backup.sh`

Backs up Docker Compose project directories. For each subfolder with a compose file, it can stop the compose project, rsync it into a dated backup directory, restart it, and rotate old backups.

Options:

* `--docker-path PATH` — Docker directory containing container subfolders.
* `--backup-path PATH` — backup root directory.
* `--keep-count NUMBER` — number of normal dated backups to keep.
* `--keep` — create a keep backup named `yyyymmdd-keep`.
* `--apply` — actually execute backup changes.
* `--dry-run` — accepted by parser; dry-run is also the default when `--apply` is absent.
* `--verbose` — print detailed progress.
* `--help` — show help.

Requirements: Bash, Docker Compose (`docker compose`), `rsync`, and permissions for Docker and the source/destination paths.

## `filespace-discord.sh`

Checks root (`/`) filesystem usage and posts a Discord warning when usage exceeds a threshold.

Options:

* `--project-name NAME` — label used in the Discord alert (default: `Behemoth`).
* `--threshold PERCENT` — disk usage percent that triggers an alert (default: `80`).
* `--help` — show help.

Configuration/environment expected by the script:

* `DISCORD_WEBHOOK` — Discord webhook URL, sourced from `~/.env` if present. Missing or empty is not an error: the check still runs, the alert is skipped.

Requirements: Bash, `df`, `awk`/standard text utilities, `curl`, and network access to Discord.

## `git_updates.sh`

Automatically updates configured Git repositories when a fast-forward is possible and the working tree is clean. It can clone missing repositories, fetch comprehensively, set upstreams, and send Discord notifications.

Options:

* `--config FILE` — required path to config file (JSON, YAML, or TOML as supported by the parser).
* `--dry-run` — simulate and report without applying changes.
* `--verbose` — enable verbose logging.
* `--discord-webhook URL` — override webhook URL from `.env` files.
* `--help` — show help.

Documented internal helper functions and their option contracts:

* `notify_discord --content TEXT [--username NAME]` — sends a Discord message; `--help` prints function usage.
* `parse_config --file PATH` — parses repository config; `--help` prints usage.
* `clone_repo_if_missing --path DIR --url URL [--remote NAME] [--branch NAME]` — clones when absent.
* `ensure_git_repo --path DIR` — validates a Git repository.
* `process_repo --path DIR [--branch NAME] [--remote NAME] [--url URL]` — processes one repository.

Requirements: Bash, `git`, `curl` for Discord notifications, and parser tools used by the config implementation (`jq`, Python, or language-specific parsers depending on config type). Network access is required for fetch/clone and Discord.

## `node-update.sh`

Loads [`../../configs/session/npm/cron-node-update.sh`](../../configs/session/npm/cron-node-update.sh).
That npm-owned cron script installs the latest Current Node.js release through NVM, migrates globally installed npm packages from the active version, sets the NVM default alias to that release, and installs the default global npm package list when the resolved default Node.js version changes. The package step runs only on hosts that have `~/.nvm/default-packages` (linked by the `host-locutus` Dotbot profile); other hosts skip it.

Options:

* `--dry-run` — print the commands that would run.
* `--verbose` — print detailed progress.
* `--help` — show help.

Package source:
[`../../configs/session/npm/default-packages`](../../configs/session/npm/default-packages),
via
[`../../configs/session/npm/install-default-packages.ts`](../../configs/session/npm/install-default-packages.ts).

The `locutus`, `hal2025`, and `hal2026` host profiles run it weekly on Sunday at `04:15`, and log each run to `~/.logs/YYYYMMDD.log` (slug `cron/node-update`).

Requirements: Bash, NVM installed under `~/.nvm`, Node.js, npm, and network access to the Node.js and npm registries.

## `synch_downloads.json`

JSON configuration for `synch_downloads.sh`.

## `synch_downloads.sh`

Synchronises configured download folders with `rsync`, supports host filtering, and reads jobs from JSON.

Options:

* `--config PATH` — path to JSON config file; defaults to `bashrc/cronjobs/synch_downloads.json`.
* `--dry-run` — pass `--dry-run` to `rsync`.
* `--verbose` — enable verbose output and add `-v` to `rsync`.
* `--help` — show help and exit.

Requirements: Bash, `jq`, `rsync`, `hostname`, and readable source/destination paths.
