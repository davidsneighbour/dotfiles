# DNB bash library

## Purpose

`lib` contains source-safe reusable functions for Bash scripts.

## Rules

* Public reusable functions use the `dnb_*` prefix.
* Internal helpers use the `__dnb_*` prefix.
* Files in `lib` must only define functions and constants.
* Files in `lib` must not execute logic on source.
* Library functions should `return`, not `exit`.
* Standalone command tools belong in `bashrc/helpers`.

## Loader snippet

```bash
: "${BASHRC_PATH:?BASHRC_PATH must be set before loading Bash helper files}"
for FILE in "${BASHRC_PATH}"/lib/*/*.bash; do
  # shellcheck disable=SC1090
  [[ -f "${FILE}" && -r "${FILE}" ]] && source "${FILE}"
done
```

## Public API

* `dnb_auto_source`
* `dnb_is_interactive`
* `dnb_log_header`
* `dnb_ui_*` terminal UI facade and `dnb_ui_export_tokens` (see [`../../docs/terminal-ui.md`](../../docs/terminal-ui.md) and the colour overview in [`../../docs/colours.md`](../../docs/colours.md))
* `dnb_check_requirements`
* `dnb_log_init`, `dnb_log`, `dnb_log_stdin`, `dnb_log_capture_start`, `dnb_log_capture_stop`, `dnb_log_file`, `dnb_log_slug` (shared daily logfile `~/.logs/YYYYMMDD.log`; see [Logging](#logging))
* `dnb_load_env`
* `dnb_path_contains`
* `dnb_path_add_if_missing`
* `dnb_path_sanitise`
* `dnb_config_get`
* `dnb_config_set`
* `dnb_config_delete`
* `dnb_config_has`
* `dnb_config_list_keys`
* `dnb_repo_config_get`
* `dnb_create_directory`
* `dnb_execute_lines`
* `dnb_archive_create`
* `dnb_archive_extract`
* `getopts_long`

Config helper rules and examples are documented in [`../../docs/dnb-config.md`](../../docs/dnb-config.md).

## Logging

All scripts write to one logfile per day, `~/.logs/YYYYMMDD.log`:

```text
Dec06 06:25:48 success [cron/repo-update] All repositories are up to date
################################################################################
Dec06 06:25:49 info    [packages] $ apt-get update
Hit:1 http://archive.ubuntu.com/ubuntu noble InRelease
Reading package lists...
################################################################################
```

A message with more than one line becomes a block between two lines of 80 `#` characters. Each writer takes an exclusive `flock` on the daily file and writes the entry in one piece, so entries from parallel scripts never mix.

```bash
export DNB_LOG_SLUG='cron/repo-update'      # default: script basename, or "shell"
dnb_log success "All repositories are up to date"
some_command 2>&1 | dnb_log_stdin info '$ some_command'
printf 'Log: %s\n' "$(dnb_log_init)"
```

* `dnb_log` prints the console line on stderr. `DNB_LOG_CONSOLE=off` writes to the logfile only.
* `dnb_log --json` prints JSON on stdout; the logfile gets the normal entry.
* `DNB_LOG_DIR` (folder) and `DNB_LOG_FILE` (file) override the location, for tests.
* `DNB_LOG_SUFFIX=NAME` writes to `~/.logs/YYYYMMDD-NAME.log` instead, with the same format and locking. Use it only for sources with too much output for the shared file: `polybar` (Polybar, about 12,000 lines a day) and `msgvault` (msgvault sync, about 40 MB a day).
* `dnb_log_capture_start [--slug SLUG] LEVEL TITLE` copies all later output of the current shell, and `dnb_log_capture_stop` writes the copy as one entry. The shell startup trace uses it (`bashrc/.bashrc` and `bashrc/.profile`, with `DNB_VERBOSE` above 1).
* For cron jobs, pipes, and other languages, use [`dnb-log`](../helpers/dnb-log) (`--message`, `--stdin`, `--run -- COMMAND`, `--path`). Node and TypeScript code imports `dnbLog` and `dnbLogPath` from [`bashrc/helpers/_lib/dnb-log.ts`](../helpers/_lib/dnb-log.ts), which calls `dnb-log`.

## Add errors and warnings to polybar issue plugin

```bash
dnb_polybar_issue_add --id 1234 --prio 1 --label "issue with gmail" --description "longer description of the issue" --verbose
dnb_polybar_issue_add --id 1234 --label "issue with gmail"
```

* `id` must be unique, items with identical `id` will be updated
* `prio` is by default 1 (error), possible values are 1, 2, 3 (error, warning, note)
* `label` is required and a short notice about the issue
* `description` is markdown description, longtext possible

## Remove errors and warnings from polybar issue plugin

```bash
dnb_polybar_issue_remove --id 1234
```
