# `logs/` documentation

This file documents every file currently present in `bashrc/helpers/logs`.

Parent index: [`../INDEX.md`](../INDEX.md).

## Existing markdown references

* [`ToDo.md`](./ToDo.md)

## Files

### `logs/ToDo.md`

Backlog notes for the log cleanup helper.

Documentation status: this is an existing Markdown document. The implementation-specific documentation below references it rather than duplicating all prose.

### `logs/cleanup.ts`

Config-driven log cleanup and archive helper. Beyond `--log-root` (which
matches `*.log` files), the config's `[[location]]` array lets it clean up
other local-only generated/downloaded payloads (caches, vendored theme
downloads, etc.) — each location has its own root, glob-style file pattern
(`*` and `?` wildcards), action, and retention window. A location marked
`protected = true` is only ever inventoried/logged; pass `--allow-protected`
to actually act on it.

CLI option notes:

* --config PATH — TOML config file.
* --log-root PATH — root log directory.
* --temp-root PATH — temporary work directory.
* --verbose — verbose output, also via DNB_VERBOSE.
* --dry-run — show without changing files.
* --allow-protected — also act on `[[location]]` entries marked `protected = true` (otherwise report-only).
* --help — show help.

Rules:

* `folderslug` selects a folder below the log root; `"."` is the log root
  itself. The optional `pattern` (`*` and `?` wildcards, default `*`) matches
  the file name. The longest matching `folderslug` wins; at the same
  `folderslug`, a rule with a pattern wins.
* The shared daily logfiles of today (`YYYYMMDD.log` and `YYYYMMDD-NAME.log`
  in the log root) are never touched, because writers still append to them.
  Older days are compressed into `YYYYMMDD.logs.tar.xz` in the log root.

Runtime state:

* The cleanup lock file is written below the configured temporary work
  directory, not below the log root.
* A run that deletes or compresses files, or fails, writes one entry to the
  shared daily logfile `~/.logs/YYYYMMDD.log` (slug `logs/cleanup`). A run
  that changes nothing writes no entry, because the clean-up runs every hour.
* Tests: `bashrc/helpers/tests/log-cleanup.test.ts` (`npm run test:log-node`).

Functions/methods defined:

* `printHelp`
* `consoleVerbose`
* `isVerboseEnv`
* `parseArgs`
* `ensureDir`
* `expandHome`
* `matchesPattern`
* `fileExists`
* `runCommand`
* `moveFile`
* `isCleanupAction`
* `validateConfig`
* `loadConfig`
* `toFolderSlug`
* `isMoreSpecific`
* `resolvePolicy`
* `isActiveDailyLog`
* `deriveArchiveDay`
* `findCandidateFiles`
* `walk`
* `writeTaskLog`
* `flushTaskLog`
* `errorText`
* `acquireLock`
* `releaseLock`
* `groupCandidatesForCompression`
* `archivePathFor`
* `ensureUniquePath`
* `deleteFiles`
* `compressGroup`
* `processCandidates`
* `formatCurrentDay`
* `ensureBinaryAvailable`
* `main`

Requirements:

* Node.js/TypeScript runtime compatible with this repository's `.ts` helpers.
* Filesystem permissions for the configured log and temporary paths.
* `tar` and `xz` for compression actions.

### `logs/config.toml`

Default log clean-up configuration. It has root rules for the large daily logfiles `YYYYMMDD-msgvault.log` (1 hour) and `YYYYMMDD-polybar.log` (24 hours); other daily logfiles use `[default]` (48 hours).

### `logs/log-cleanup.config.schema.json`

JSON Schema for logs/config.toml.
