---
applyTo: "bashrc/**,bin/**,**/*.sh,**/*.bash"
---

# Logging and verbosity

All log-producing code writes to the one shared logfile per day, `~/.logs/YYYYMMDD.log`. Do not create per-script, per-area, or per-run logfiles. The migration of old writers is tracked in [issue #654](https://github.com/davidsneighbour/dotfiles/issues/654).

* Bash: source `bashrc/lib/00-core/dnb-core-log.bash`, set `DNB_LOG_SLUG` (`area` or `area/name`, for example `cron/repo-update`), and use `dnb_log` for messages and `dnb_log_stdin` for captured command output. Never append to the logfile with `>>`, `tee -a`, or `2>>`: only the library and `dnb-log` lock the file.
* Cron jobs, pipes, and other languages: use `bashrc/helpers/dnb-log` (`--message`, `--stdin`, or `--run -- COMMAND`).
* Node and TypeScript: import `dnbLog` and `dnbLogPath` from `bashrc/helpers/_lib/dnb-log.ts`. Each entry starts a short Bash process, so write captured output as one block, not one entry per line.
* Show the logfile path with `dnb_log_init` (Bash) or `dnb-log --path`.
* Exception for very large output: `DNB_LOG_SUFFIX=NAME` writes to `~/.logs/YYYYMMDD-NAME.log` with the same format and locking. Only msgvault sync (`msgvault`) and the Google Drive sync (`gdrive-sync`) use it; ask before you add another suffix.
* Tests set `DNB_LOG_DIR` or `DNB_LOG_FILE` to a temporary location.
* Data is not a log: reports, histories, dumps, traces, and measurements never go to `~/.logs`. A tool with its own folder writes them to a Git-ignored `data/` folder beside the tool (for example `bashrc/helpers/mailbox-monitor/data/`). A one-off command takes an output option (for example `--output-dir`) and defaults to the current directory.

Format: `Dec06 06:25:48 success [slug] text`. A text with more than one line becomes a block between two lines of 80 `#` characters. Writers take an exclusive `flock` on the daily file, so parallel scripts never mix entries.

Never clean up lock files as logs. Only prune files with obvious filename dates; report undated or ambiguous names instead of deleting by modification time. Keep new lock-file locations outside log-only trees.

When implementing Bash verbosity or verbose/quiet flag propagation, read [the Bash verbosity reference](../../references/bash-verbosity.md). For console presentation of messages, use the `dnb_ui_*` wrappers in [the terminal UI rules](terminal-ui.instructions.md); they keep `dnb_log` logfile behaviour. For requested log cleanup, read [the pruning procedure](../../references/logfile-pruning.md).
