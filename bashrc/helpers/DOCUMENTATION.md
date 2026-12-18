# Bashrc/helpers documentation

This file is the central documentation map for every helper command, support file, and grouped helper under `bashrc/helpers`.

The implementation remains authoritative. Existing README or Markdown files are referenced from the relevant sections, and undocumented implementation details are summarised here.

<!-- markdownlint-disable-next-line title-case-style -->
<!-- markdownlint-disable-next-line dnb-title-case-style -->
## Execution and TypeScript note

Bash helpers are standalone helper commands unless noted otherwise. Several TypeScript files have Node shebangs but are still `.ts` source files; run them with the repository `node-run` helper, a Node version that supports direct type stripping, `ts-node`, or an equivalent TypeScript runner. Do not assume plain `node file.ts` works on older Node releases.

## Folder documentation

* [`_lib/`](./_lib/DOCUMENTATION.md)
* [`api/`](./api/DOCUMENTATION.md)
* [`ai-usage/`](./ai-usage/DOCUMENTATION.md)
* [`bash/`](./bash/DOCUMENTATION.md)
* [`docker/`](./docker/DOCUMENTATION.md)
* [`docker/examples/`](./docker/examples/DOCUMENTATION.md)
* [`freshrss/`](./freshrss/DOCUMENTATION.md)
* [`gh/`](./gh/DOCUMENTATION.md)
* [`logs/`](./logs/DOCUMENTATION.md)
* [`mailbox-monitor/`](./mailbox-monitor/README.md)
* `packages/`
* [`remarkable/`](./remarkable/DOCUMENTATION.md)
* [`tests/`](#tests)

## Top-level helper files

### `dnb-log`

Writes entries to the shared daily logfile `~/.logs/YYYYMMDD.log` (format `Dec06 06:25:48 success [slug] text`; a multi-line text becomes a block between two lines of 80 `#` characters). It uses `dnb_log` from `bashrc/lib/00-core/dnb-core-log.bash`, so the format and the `flock` are the same as in Bash scripts. Cron jobs, pipes, and the Node module [`_lib/dnb-log.ts`](./_lib/DOCUMENTATION.md) use it.

CLI option notes:

* --message TEXT writes one entry. --stdin [--title TEXT] reads standard input as one block. --run -- COMMAND runs a command, logs its output, and exits with its status. --path prints the path of today's logfile.
* --slug SLUG (default `DNB_LOG_SLUG`), --level LEVEL, --verbose, --quiet.
* `DNB_LOG_DIR`, `DNB_LOG_FILE`, and `DNB_LOG_SUFFIX` change the target file.

Functions/methods defined:

* `print_help`

### `dotfiles`

Dotbot wrapper that runs a selected `configs/dotbot/config*.yaml` profile via the brew-installed `dotbot` binary.

Before Dotbot runs, it runs the system checkup `40-ai-config-links`. When a regular file replaced `~/.claude/settings.json` or `~/.codex/config.toml`, it stops, because that file holds changes that are not in the repository. The AI profile links with `force: false`, so Dotbot itself would also stop at that file instead of overwriting it; the check stops earlier and explains the fix. Merge the file into the repository copy, delete it, and run `dotfiles ai` again.

CLI option notes:

* --config CONFIG_NAME — run a specific configs/dotbot profile.
* --list — choose a config interactively through `dnb_ui_select` (Gum menu, or a numbered menu without Gum); exits non-zero when nothing is selected.
* -h, --help — show help.
* Positional CONFIG_NAME — preferred shorthand for selecting a config.

Functions/methods defined:

* `source_core_libs`
* `print_help`
* `ensure_dotbot_ready`
* `ensure_ai_config_links_safe`
* `normalize_config_to_filename`
* `resolve_config_path`
* `run_dotbot_with_config`
* `pick_config`
* `main`

Requirements:

* bash, `dotbot` installed via `brew install dotbot`.
* gum is optional for --list; see [the terminal UI documentation](../../docs/terminal-ui.md).

### `explore`

Opens a directory with the desktop's default file manager.

CLI option notes:

* --path PATH — open this path instead of positional path.
* --verbose — print diagnostic output.
* --help — show help.
* Positional path — optional path to open; defaults to current directory or HOME.

Functions/methods defined:

* `explore`
* `_help`
* `_log`
* `_error`
* `_default_path`

Requirements:

* Bash and `xdg-open`.

### `thunar-standalone`

Opens a new Thunar window on the current workspace.

CLI option notes:

* --path PATH — directory to open. Default: `${HOME}`.
* --verbose — print diagnostic output.
* --help — show help.

Functions/methods defined:

* `thunar-standalone`
* `_help`
* `_log`
* `_error`

Requirements:

* bash, `/usr/bin/thunar`.

### `fetch-and-run.sh`

Downloads a remote installer to a temp file, optionally verifies a sha256
checksum, and executes it explicitly instead of piping curl directly into a
shell. Used by install scripts and aliases instead of
`curl ... | sh`/`bash`.

CLI option notes:

* --url URL — required; installer URL to download.
* --sha256 HEX — expected checksum; aborts on mismatch.
* --interpreter sh|bash — interpreter to run the download with. Default: sh.
* --dry-run — print what would be downloaded and run, without doing it.
* --verbose — print the download location and a content preview.
* --help — show help.

Requirements:

* bash, curl, sha256sum.

### `git-repos-status`

Shows local changes, remote changes (ahead/behind upstream), and stash counts for every direct child Git repository of a root folder in one table. Only repositories that need attention are listed by default. Exits `2` when at least one repository needs attention.

The table goes to stdout. Counts are coloured with the terminal UI theme (`dnb_ui_style_code`) only when stdout is a colour terminal; verbose messages go to stderr.

Example: `git-repos-status ~/github.com/davidsneighbour --fetch`

CLI option notes:

* ROOT — folder that contains the repositories (required).
* --fetch — run `git fetch --prune` in each repository first; without it, remote state is from the last fetch.
* --jobs N — parallel jobs for status and fetch (default: 8).
* --all — also list clean repositories.
* --verbose / --quiet — toggle verbose logging (follows `DNB_VERBOSE`).
* --help — show help.

Functions/methods defined:

* `print_help`
* `collect_repo`
* `cell`
* `main`

Requirements:

* bash, git, GNU find, xargs, and timeout.

### `github-token`

Selects a GitHub token from environment variables or .env files by role and visibility; can print, export, or run a command with the token.

CLI option notes:

* --role ROLE — token role: read, content, or admin.
* --visibility VISIBILITY — repository visibility: public or private.
* --env-file PATH — load tokens from this explicit .env file.
* --verbose — print diagnostic output.
* --help — show help.
* Subcommand get — print only the selected token.
* Subcommand print-env — print export lines for GH_TOKEN and GITHUB_TOKEN.
* Subcommand run -- COMMAND — run COMMAND with token variables set.
* Subcommand show-config — print selected role, visibility, env file, and variable name.

Functions/methods defined:

* `print_usage`
* `print_verbose`
* `print_error`
* `die`
* `validate_role`
* `validate_visibility`
* `resolve_env_file`
* `load_env_file`
* `get_default_role`
* `get_default_visibility`
* `get_token_variable_name`
* `get_token_value`
* `cmd_get`
* `cmd_print_env`
* `cmd_show_config`
* `cmd_run`
* `main`

Requirements:

* bash and trusted environment/.env files containing the expected token variable.

### `lpack`

Packages the current directory into a zip file, with excludes from CLI, .gitignore, and optional TOML config.

CLI option notes:

* --exclude PATH — exclude a path; repeatable.
* --config PATH — read lpack.exclude from a TOML file.
* --no-gitignore — ignore .gitignore excludes.
* --dry-run — print files without creating a zip.
* --output FILE — output zip filename.
* --verbose — enable verbose logging.
* --help — show help.

Functions/methods defined:

* `lpack_help`
* `lpack_source_libs`
* `lpack_normalize_exclude`
* `lpack_append_unique`
* `lpack_collect_config_excludes`
* `main`

Requirements:

* bash, zip, git for .gitignore handling, optional python3/toml helper libraries from bashrc/lib.

### `node-run`

Runs a Node/TypeScript script through nvm with optional Node version installation and working-directory control.

CLI option notes:

* --script FILE — Node/TypeScript script to execute.
* --node-version VERSION, -v VERSION — nvm version to use or install.
* --cwd DIR — change working directory before execution.
* --verbose — enable verbose output.
* --debug — enable full debug output.
* --help — show help.
* -- — separates node-run options from script arguments.

Functions/methods defined:

* `node_run`
* `get_help_node_context`
* `usage`
* `log_message`
* `load_nvm`
* `use_or_install_node_version`
* `use_project_or_default_node_version`

Requirements:

* bash, nvm, Node.js.

### `optional-tools`

Lists the optional programs that the Bash startup checks, and shows which ones are missing. Startup files check each optional program with `dnb_optional` (see [`lib/README.md`](../lib/README.md)) and skip the code for a missing one. The helper starts a new interactive login shell (`bash -lic`) in a clean environment, as after a fresh login, and reads the checks that this shell ran. Exits `2` when at least one program is missing.

The table goes to stdout; the summary line goes to stderr.

Example: `optional-tools --missing`

CLI option notes:

* --missing: list the missing programs.
* --all: list all checked programs, with their status.
* --current-env: start the shell with the current environment instead of a clean one.
* --verbose: show the probe command on stderr.
* --quiet: do not print the summary line.
* --help: show help. Without options, the helper also prints its help.

Functions/methods defined:

* `print_help`
* `run_probe`
* `main`

Requirements:

* `bash`, `env`, and `timeout`.

### `registry.toml`

Registry metadata for helper commands and their documented properties.

### `screencaps.ts`

Extracts multiple screenshots from a video via ffmpeg/ffprobe.

CLI option notes:

* --video FILE — input video, equivalent to first positional argument.
* --screens N — number of screenshots; minimum 2.
* --padding SECONDS — trim from start/end before sampling.
* --mode single|multi — one ffmpeg run or multiple accurate seeks.
* --outdir DIR — output directory.
* --format png|jpg|webp — output image format.
* --jpg-quality N — ffmpeg JPG q:v value, lower is better.
* --png-compression N — PNG compression 0..9.
* --webp-lossless — force lossless WEBP.
* --no-webp-lossless — allow lossy WEBP.
* --webp-quality N — lossy WEBP quality 0..100.
* --jobs N|auto — concurrent workers for multi mode.
* --scale W:H — resize output.
* --overwrite — replace existing screenshots.
* --plan — print sampling plan without extraction.
* --dry-run — print ffmpeg/ffprobe commands only.
* --verbose — show ffmpeg/ffprobe output.
* --help, -h — show help.

Functions/methods defined:

* `log`
* `logErr`
* `isString`
* `commandExists`
* `run`
* `getDurationSeconds`
* `buildSamplingPlan`
* `fmtTimeLabel`
* `parseMode`
* `parseFormat`
* `parseNumberStrict`
* `parseIntStrict`
* `parseJobs`
* `buildQualityArgs`
* `mergeScaleFilter`
* `extractSingleRun`
* `extractMultiRun`
* `one`
* `helpText`
* `parseArgs`
* `errToString`
* `main`

Requirements:

* Node.js with TypeScript execution support.
* ffmpeg and ffprobe.

### `skillz`

Generates the AI skill Dotbot profile from the configured skill sources, writes it to `cache/dotbot/config.ai-skills.yaml`, runs that generated profile through `dotfiles`, and prints the installed skill symlinks. The cache profile is derived state and is ignored by Git.

Skill sources are configured in `SKILL_SOURCES` as `<type>:<root>` entries:

* `collections` — skillwerk layout. Every `<root>/collections/<collection>/skills/<skill>` directory that contains a `SKILL.md` is a skill.
* `tree` — free-form tree, for example the `skills` repository. Every deepest directory with a `SKILL.md` up to three folder levels below the root is a skill: `<skill>`, `<collection>/<skill>`, or `<topic>/<collection>/<skill>`. Hidden directories are skipped.

Each skill is linked by its directory name into `~/.agents/skills`, `~/.codex/skills`, and `~/.claude/skills`. Two different skill directories with the same name, or a skill with the same name as a tracked third-party skill in `configs/agents/skills-lock.json`, are conflicts. `skillz` collects all conflicts, reports them together, and stops before any symlink changes. The same directory reached through two paths is linked once.

Usage:

```bash
skillz            # collect, regenerate the profile, and relink
skillz --verbose  # also list every skill found and every directory skipped
skillz --help
```

Functions/methods defined:

* `die`
* `usage`
* `log_verbose`
* `add_skill`
* `collect_collections`
* `collect_tree`
* `collect_skills`
* `portable_path`
* `write_dotbot_config`
* `show_symlinks`
* `main`

Requirements:

* bash, the `dotfiles` helper, and the configured local skill repositories.

### `set_max_listeners.cjs`

Node preload/snippet that raises EventEmitter.defaultMaxListeners to 20.

Requirements:

* Node.js CommonJS runtime.

### `synch-devspace.sh`

Synchronises a Git workspace tree to a local or remote target using rsync.

CLI option notes:

* --target PATH|USER@HOST:PATH — required destination root.
* --source PATH — source root; default is ~/github.com.
* --delete — delete target files missing from source.
* --dry-run — preview rsync changes.
* --verbose — print more output.
* --exclude-file PATH — additional rsync exclude file.
* --ssh-port PORT — SSH port for remote targets.
* --no-compress — disable rsync compression.
* --help — show help.
* --version — show script version.

Functions/methods defined:

* `print_usage`
* `print_version`
* `print_info`
* `print_warn`
* `print_error`
* `print_debug`
* `require_command`
* `is_remote_target`
* `ensure_directory_exists`
* `create_temp_exclude_file`
* `cleanup`
* `build_rsync_command`
* `validate_arguments`
* `show_summary`
* `parse_arguments`
* `get_remote_connection_parts`
* `run_remote_github_check`
* `post_checks`
* `main`

Requirements:

* bash and rsync.
* ssh for remote targets.
* git for post-checks.

### `update-npm.sh`

Updates nvm itself and reinstalls global npm packages into installed Node
versions. Downloads the nvm installer via `fetch-and-run.sh` instead of
piping curl directly into bash; nvm does not publish a checksum for this
installer, so no `--sha256` is passed.

Requirements:

* bash, curl, nvm, npm, network access to nvm install script.

### `web-mirror.sh`

Mirrors a webpage and assets with wget and optionally compresses the result.

CLI option notes:

* --url URL — required HTTP/HTTPS URL to mirror.
* --compress true|false — archive output and remove folder by default when true.
* --keep-folder — keep mirrored folder after compression.
* --output NAME — output base name.
* --verbose — more output.
* --help — show help.

Functions/methods defined:

* `print_help`
* `log_init`
* `log`
* `die`
* `require_cmd`
* `safe_slug`
* `pick_archiver`

Requirements:

* bash, wget, and one archiver: tar, zip, or 7z.

## Grouped helper summary

### `_lib/`

See [`_lib/DOCUMENTATION.md`](./_lib/DOCUMENTATION.md).

* `_lib/node.ts`: Shared TypeScript helper exporting ensureNodeVersion(requiredMajor), which exits if process.versions.node is below the required major.

### `api/`

See [`api/DOCUMENTATION.md`](./api/DOCUMENTATION.md).

* `api/porkbun-api.ts`: Porkbun API inspector. Lists domains or gathers metadata, nameservers, DNS, forwards, glue, and SSL information for one domain.

### `bash/`

See [`bash/DOCUMENTATION.md`](./bash/DOCUMENTATION.md).

* `bash/startup-profiler.sh`: Profiles Bash startup with xtrace timestamps and writes a TSV report of slow startup lines.

### `docker/`

See [`docker/DOCUMENTATION.md`](./docker/DOCUMENTATION.md).

* `docker/README.md`: Existing Docker backup runner guide; documents backup task formats and examples.
* `docker/backup-runner.ts`: Executable TypeScript orchestrator for the docker backup runner.

### `docker/examples/`

See [`docker/examples/DOCUMENTATION.md`](./docker/examples/DOCUMENTATION.md).

* `docker/examples/backup.sh`: Example custom Bash backup task for backup-runner.
* `docker/examples/backup.toml`: Example TOML backup task for backup-runner.
* `docker/examples/backup.ts`: Example custom TypeScript backup task for backup-runner.

### `freshrss/`

See [`freshrss/DOCUMENTATION.md`](./freshrss/DOCUMENTATION.md).

* `freshrss/export.ts`: FreshRSS Google Reader API exporter that emits RSS XML for starred items or one label stream.

### `gh/`

See [`gh/DOCUMENTATION.md`](./gh/DOCUMENTATION.md).

* `gh/cdg`: Changes to a local GitHub repository directory by fuzzy-selecting a subdirectory under a base path; meant to be sourced/evaluated when used to affect the current shell.
* `gh/git-sig-lint.sh`: Scans recent Git commits and reports signature status.
* `gh/git-sync.sh`: Synchronises a Git repository with remote state using fetch/pull/push-style operations implemented by the script.
* `gh/git-verify-committer.sh`: Validates Git commit author/committer identity for recent commits.
* `gh/git-verify-identity.sh`: Validates the local repository Git identity configuration.
* `gh/github-manager.md`: Existing detailed guide for github-manager.ts.
* `gh/github-manager.ts`: GitHub repository manager for inventory, pull, status, audit, remote listing, topic cloning, clone-all, and sync-all workflows.
* `gh/label-migration.sh`: Migrates GitHub issue/PR labels between repositories or from a definition source using gh.

### `logs/`

See [`logs/DOCUMENTATION.md`](./logs/DOCUMENTATION.md).

* `logs/ToDo.md`: Backlog notes for the log cleanup helper.
* `logs/cleanup.ts`: Config-driven log cleanup and archive helper.
* `logs/config.toml`: Default log cleanup configuration.
* `logs/log-cleanup.config.schema.json`: JSON Schema for logs/config.toml.

### `mailbox-monitor/`

See [`mailbox-monitor/README.md`](./mailbox-monitor/README.md).

* `mailbox-monitor/monitor-mailboxes.mjs`: Reads mailbox quotas over SSH with `doveadm`, appends them to a local usage history, and sends a Discord alert above a configured threshold. Configured via a gitignored `.env` file (see `.env.template` conventions in AGENTS.md); intended to run from cron on a personal machine.
* `mailbox-monitor/run-mailbox-monitor.sh`: Cron entrypoint wrapper for the monitor script.
* `mailbox-monitor/analyse-history.mjs`: Shows mailbox space usage over time from the monitor's history file.

### `packages/`

See `packages/DOCUMENTATION.md`.

* `packages/README.md`: Existing guide for package archive helper configuration.
* `packages/create.sh`: Creates zip archives from line-oriented `[packages.NAME]` TOML sections.

### `remarkable/`

See [`remarkable/DOCUMENTATION.md`](./remarkable/DOCUMENTATION.md).

* `remarkable/README.md`: Existing user guide for reMarkable transfers.
* `remarkable/transfer.ts`: Transfers PDF/EPUB files to/from a reMarkable tablet and supports raw rsync backups.

### `tests/`

No dedicated documentation file; run via `npm run test:shell`.

* `tests/dnb-ui-test.sh`: Contract tests for the terminal UI facade (`dnb_ui_*`), including pseudo-terminal checks; run with `npm run test:ui`.
* `tests/dnb-log.test.ts` and `tests/log-cleanup.test.ts`: Tests for the Node module of the shared daily logfile and for the log clean-up; run with `npm run test:log-node`.
* `tests/dotfiles-includes-test.sh`: Sources the `dotfiles` helper and asserts its internal include/config-resolution functions behave correctly.

### `session-colour-scheme`

Applies the dark preference with `--apply`, or launches a configured tool with `--tool NAME -- [arguments]`. Internal `usage` prints help; `fail` reports an actionable error on stderr and exits non-zero.
