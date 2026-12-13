# `bash/` documentation

This file documents every file currently present in `bashrc/helpers/bash`.

Parent documentation: [`../DOCUMENTATION.md`](../DOCUMENTATION.md).

## Files

### `bash/startup-profiler.sh`

Profiles Bash startup with xtrace timestamps and writes a TSV report of slow startup lines.

By default, the raw trace and the report go to `bash-startup-trace.txt` and `bash-startup-report.tsv` in the current directory.

CLI option notes:

* --trace-file FILE — raw Bash xtrace output path.
* --report-file FILE — TSV timing report path.
* --top NUMBER — number of slowest trace steps to display.
* --login — profile a login shell.
* --keep-trace — explicit no-op; raw trace is kept.
* --help — show help.

Functions/methods defined:

* `print_help`
* `fail`
* `ensure_parent_dir`
* `run_trace`
* `generate_report`
* `print_top_results`
* `main`

Requirements:

* bash, awk, sort, head, tail.
