# Bash environment architecture

* [Architecture Notes](#architecture-notes)
* [Shell Startup Model](#shell-startup-model)
  * [Login shells](#login-shells)
    * [Flow](#flow)
  * [Interactive shells](#interactive-shells)
  * [Non-interactive shells](#non-interactive-shells)
* [Interactive Detection](#interactive-detection)
  * [Where it is defined](#where-it-is-defined)
* [Interactive Detection Helper](#interactive-detection-helper)
* [Partial Script Architecture](#partial-script-architecture)
  * [`lib`](#lib)
  * [`_programs`](#_programs)
* [Runtime Initialisation Strategy](#runtime-initialisation-strategy)
  * [Environment-only tools](#environment-only-tools)
  * [Interactive integrations](#interactive-integrations)
* [Node Execution Wrapper](#node-execution-wrapper)
* [Node Wrapper Behaviour](#node-wrapper-behaviour)
* [Fast Node Resolution](#fast-node-resolution)
* [Automatic Fallback](#automatic-fallback)
* [Wrapper Usage](#wrapper-usage)
  * [Run script with default Node](#run-script-with-default-node)
  * [Specify Node version](#specify-node-version)
  * [Use project `.nvmrc`](#use-project-nvmrc)
  * [Enable debug output](#enable-debug-output)
* [Cron Usage Example](#cron-usage-example)
* [TypeScript Support](#typescript-support)

## Architecture notes

This repository implements a structured Bash environment that separates:

* login/session configuration
* interactive shell behaviour
* program initialisation
* reusable helper libraries

The goal is predictable shell behaviour across:

* login shells
* interactive shells
* non-interactive shells
* cron jobs
* scripts

This document explains how the environment is structured and how scripts integrate with it.

## Shell startup model

The environment follows the standard Bash startup sequence.

### Login shells

Login shells load: `.bash_profile`. This file then loads: `.profile` and `.bashrc`.

This ensures login shells receive both session environment and interactive configuration.

#### Flow

```plaintext
login shell
    └── .bash_profile
            ├── .profile
            └── .bashrc
```

### Interactive shells

Interactive shells load: `.bashrc`. These shells include:

* terminal sessions
* shells opened inside editors
* subshells launched by interactive tools

### Non-interactive shells

Non-interactive shells do not automatically load shell configuration.

Examples:

* cron
* system scripts
* CI jobs
* shell scripts invoked directly

Scripts should bootstrap their environment explicitly if required. Bash remote command sessions that source `~/.bashrc` also receive the [`ollama` client default](../bashrc/partials/_programs/140-ollama.sh) on Anansi; ordinary cron jobs, services and containers must set their own environment.

## Interactive detection

The environment defines the variable: `DNB_IS_INTERACTIVE`.

* 1 = interactive shell
* 0 = non-interactive session

### Where it is defined

* `.profile`: sets `DNB_IS_INTERACTIVE=0`.
* `.bashrc`: sets and exports `DNB_IS_INTERACTIVE` from the shell mode in `$-`: `1` for an interactive shell, `0` otherwise. `.bash_profile` sources `.bashrc` in every login shell, also in non-interactive ones such as `bash -lc`.

## Interactive detection helper

To simplify checks across partial scripts, a helper function is provided.

```bash
dnb_is_interactive() {
  [[ "${DNB_IS_INTERACTIVE:-0}" == "1" ]]
}

if dnb_is_interactive; then
  # interactive-only logic
fi
```

This avoids repeated direct variable comparisons and ensures consistent behaviour.

## Partial script architecture

Shell configuration is split into reusable partial scripts.

Directory structure:

```plaintext
bashrc/
    lib/
    partials/
        _programs/
```

### `lib`

Contains reusable shell helpers and functions.

Examples:

```plaintext
dnb_is_interactive
```

These are loaded early by both `.profile` and `.bashrc`.

### `_programs`

Contains program-specific initialisation.

Examples:

```plaintext
nvm
language runtimes
tool integrations
```

The number prefix of a file decides its stage and its order:

* `1xx`: environment stage (`PATH` and environment variables). `.profile` and `bashrc` run it.
* `5xx` to `9xx`: interactive stage (completions, then tools that wrap completions, then other integrations, then the prompt last). Only `bashrc` runs it.

See [the stage table](../bashrc/partials/DOCUMENTATION_programs.md#stages-and-numbers) for details.

These scripts should:

* be idempotent, because a login shell runs the environment stage twice
* use the number range of their stage instead of `dnb_is_interactive` checks
* use a number after the snippets they depend on, for example above `100` for tools from Homebrew
* check optional programs with `dnb_optional`, so that `optional-tools --missing` lists the programs that the startup skips

## Runtime initialisation strategy

Programs fall into three categories.

### Environment-only tools

These only require environment variables or PATH adjustments.

Example:

```plaintext
deno
```

These can safely run in both login and non-interactive environments.

### Interactive integrations

These add features like:

* shell completions
* prompt integration
* aliases
* shell functions

These must be guarded:

```plaintext
if dnb_is_interactive; then
```

## Node execution wrapper

Cron jobs and automation scripts often require Node from `nvm`.

However, cron environments do not load shell startup files.

To solve this, a wrapper script is used.

Location example:

```plaintext
~/bin/node-run.sh
```

This script:

* loads `nvm`
* optionally selects a Node version
* executes a script

## Node wrapper behaviour

The wrapper supports:

* explicit Node version selection
* `.nvmrc` detection
* automatic fallback to `nvm`
* fast resolution when possible

## Fast node resolution

When the requested version is simple, the wrapper resolves Node directly.

Supported fast versions:

```plaintext
22
v22
22.12.0
v22.12.0
```

The wrapper searches:

```plaintext
~/.nvm/versions/node/
```

and selects the appropriate binary without loading `nvm`.

Benefits:

* faster startup
* reduced shell overhead
* ideal for cron jobs

## Automatic fallback

For complex selectors, the wrapper loads `nvm`.

Examples:

```plaintext
lts/*
node
aliases
.nvmrc
```

This guarantees compatibility with full `nvm` behaviour.

## Wrapper usage

### Run script with default node

```bash
node-run.sh --script /path/job.ts
```

### Specify node version

```bash
node-run.sh --script /path/job.ts --node-version 22
```

### Use project `.nvmrc`

```bash
node-run.sh --script job.ts --cwd /path/project
```

### Enable debug output

```bash
node-run.sh --script job.ts --verbose
```

## Cron usage example

Example cron job:

```crontab
*/5 * * * * /home/patrick/.dotfiles/bashrc/helpers/dnb-log --slug cron/example --run -- /home/patrick/bin/node-run.sh --script /home/patrick/jobs/example.ts
```

This ensures:

* the correct Node version is used
* runtime resolution does not depend on shell startup files

## TypeScript support

Modern Node versions (v24+) include built-in TypeScript typing support. And we assume that support baked in. No special treatment of `node` calls is done when we work with TypeScript files.

The wrapper does not modify Node's TypeScript behaviour. It only resolves the Node runtime.
