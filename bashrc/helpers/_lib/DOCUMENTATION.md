# `_lib/` documentation

This file documents every file currently present in `bashrc/helpers/_lib`.

Parent documentation: [`../DOCUMENTATION.md`](../DOCUMENTATION.md).

## Files

### `_lib/dnb-log.ts`

Shared daily logfile for Node and TypeScript code. Writes entries to `~/.logs/YYYYMMDD.log` through the [`dnb-log`](../dnb-log) helper, so the format, the `flock`, and `DNB_LOG_DIR`, `DNB_LOG_FILE`, and `DNB_LOG_SUFFIX` are the same as in Bash. Throws `DnbLogError` when the logfile cannot be written. Tests: `npm run test:log-node`.

Functions/methods defined:

* `dnbLog`
* `dnbLogPath`

### `_lib/node.ts`

Shared TypeScript helper exporting ensureNodeVersion(requiredMajor), which exits if process.versions.node is below the required major.

Functions/methods defined:

* `ensureNodeVersion`
