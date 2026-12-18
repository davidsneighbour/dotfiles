# Bashrc documentation

This document is the top-level map for everything under `bashrc`. The implementation remains authoritative; where a feature already has adjacent Markdown documentation, this file links to it and only adds enough context to explain how it fits into Bash startup.

## Startup model

### Startup order

The number prefixes in `lib/NN-*/` and `partials/_programs/NNN-*` decide the order of the steps that depend on each other. See [the stage table](./partials/DOCUMENTATION_programs.md#stages-and-numbers).

Interactive shell (`~/.bashrc`):

1. `~/.bashrc` sets `DNB_IS_INTERACTIVE`, `DOTFILES_PATH`, and `BASHRC_PATH`, loads `lib/*/*.bash`, and sources `bashrc`.
2. `bashrc` loads `${HOME}/.env` and applies the static shell settings (history, shell options, GPG, colours, and similar).
3. `bashrc` builds `PATH`: the dotfiles `bin` folder, the folders in `configs/workspace/paths`, `helpers`, and `${DENO_INSTALL}/bin`. Then it runs the environment stage `partials/_programs/1*` (Homebrew, nvm, cargo, user tool folders). Then `dnb_path_sanitise` removes duplicate and missing folders. This is the last `PATH` change.
4. `bashrc` sources the partials `functions`, `exports`, `aliases`, `completions`, `prompt`, and `topical`, in this order. Because `PATH` is complete, partials can check for tools such as `gum`.
5. `bashrc` runs the interactive stage `partials/_programs/[2-9]*`: completions (`5xx`), tools that wrap completions (`6xx`, `fzf`), other integrations (`7xx`, `zoxide`), and the prompt (`9xx`, Starship) last.

Login shell (`~/.bash_profile`): `~/.profile` loads the library and runs only the environment stage `partials/_programs/1*`. Then `~/.bashrc` runs as above. The library loads once per shell process. The environment stage runs again in `bashrc`, so that the folders that `bashrc` adds come after Homebrew and nvm in `PATH`, as in a non-login shell.

Each step runs once per shell. Do not add `PATH` changes or tool setup to `~/.bashrc`, `~/.profile`, or `~/.bash_profile`. Add a numbered file to `partials/_programs/` instead.

Startup code that runs only when a program is installed checks the program with `dnb_optional`. To list the programs that the startup skips, run `optional-tools --missing` (see [`helpers/README.md`](./helpers/README.md#list-missing-optional-programs)).

### `bashrc`

Primary interactive Bash startup file. It returns immediately for non-interactive shells, resolves `DOTFILES_PATH`, sets `BASHRC_PATH`, and loads all Bash libraries from `lib/*/*.bash` when `~/.bashrc` has not loaded them. Then it runs the steps in [Startup order](#startup-order).

Runtime behaviour and requirements:

* Requires Bash; it is designed to be sourced, not executed as a standalone command.
* Uses `${HOME}/.dotfiles` when present; otherwise derives the repository path from the file location.
* Requires readable library files for shared `dnb_*` functions.
* Optionally loads `${HOME}/.env`.
* Adds the dotfiles `bin` folder, the folders in `configs/workspace/paths`, `bashrc/helpers`, and `${DENO_INSTALL}/bin` to `PATH` when they exist.
* Sets `GPG_TTY`, updates the GPG agent terminal when `gpg-connect-agent` exists, configures umask/history/shell options, sets Go/Perl/Pager variables, and configures coloured man pages. `partials/completions` enables bash-completion.

### `.bashrc`

Compatibility entry point with the same role as `bashrc` for deployments that install a dotfile named `.bashrc`. It should be treated as a sourced interactive Bash startup file.

### `.bash_profile`

Login-shell bridge for Bash. It sources the appropriate Bash startup/profile file according to the file contents.

### `.profile`

Login profile for shells/display managers that read `.profile`. It sets up user-session environment according to the file contents and should not be treated as a standalone command.

### `.bash_logout`

Logout hook for Bash login shells. It performs logout-time cleanup according to the file contents.

## Shared bash library

Folder: [`lib/`](./lib/README.md).

The library defines reusable `dnb_*` functions for sourcing, environment loading, logging, colours, requirement checks, path management, repository config lookup, filesystem helpers, archive creation/extraction, package-list parsing, string conversion, and compatibility aliases. It is loaded before partials so aliases/functions/helpers can use it.

Requirements vary by function and are documented in [`lib/README.md`](./lib/README.md). Notable optional tools include `python3` for TOML parsing, archive tools (`tar`, `zip`, `unzip`), and package managers used by package helpers.

## Partials

Folder documentation: [`partials/DOCUMENTATION.md`](./partials/DOCUMENTATION.md).

Partials are sourced shell definitions:

* [`partials/aliases`](./partials/DOCUMENTATION.md#aliases) and [`partials/_aliases/`](./partials/DOCUMENTATION_aliases.md) — aliases and alias-like shell functions.
* [`partials/functions`](./partials/DOCUMENTATION.md#functions) and [`partials/_functions/`](./partials/DOCUMENTATION_functions.md) — interactive Bash functions such as `cdg`, `change_directory`, `codex-local`, `dotfiles`, `glone`, `gh_repos_list`, `searchfor`, and VS Code helpers.
* [`partials/exports`](./partials/DOCUMENTATION.md#exports) — exported environment defaults.
* [`partials/completions`](./partials/DOCUMENTATION.md#completions) and [`partials/_completions/`](./partials/DOCUMENTATION_completions.md) — programmable completions and completion integrations.
* [`partials/prompt`](./partials/DOCUMENTATION.md#prompt) — prompt-adjacent colour setup.
* [`partials/_programs/`](./partials/DOCUMENTATION_programs.md): numbered program initialisation snippets. The number range decides the stage: `1xx` for `PATH` and environment, `5xx` to `9xx` for interactive integrations.

## Helper commands

Folder documentation: [`helpers/DOCUMENTATION.md`](./helpers/DOCUMENTATION.md).

`bashrc/helpers` contains standalone helper commands and grouped helper folders. The top-level Bash startup adds this folder to `PATH`, so extensionless executable helpers can be run as commands. Existing folder-level documentation is preserved and linked from the helper documentation.

Important grouped docs:

* [`helpers/_lib/DOCUMENTATION.md`](./helpers/_lib/DOCUMENTATION.md)
* [`helpers/api/DOCUMENTATION.md`](./helpers/api/DOCUMENTATION.md)
* [`helpers/bash/DOCUMENTATION.md`](./helpers/bash/DOCUMENTATION.md)
* [`helpers/docker/DOCUMENTATION.md`](./helpers/docker/DOCUMENTATION.md)
* [`helpers/docker/examples/DOCUMENTATION.md`](./helpers/docker/examples/DOCUMENTATION.md)
* [`helpers/freshrss/DOCUMENTATION.md`](./helpers/freshrss/DOCUMENTATION.md)
* [`helpers/gh/DOCUMENTATION.md`](./helpers/gh/DOCUMENTATION.md)
* [`helpers/logs/DOCUMENTATION.md`](./helpers/logs/DOCUMENTATION.md)
* [`helpers/remarkable/DOCUMENTATION.md`](./helpers/remarkable/DOCUMENTATION.md)

Top-level helper commands and support files are documented in [`helpers/DOCUMENTATION.md`](./helpers/DOCUMENTATION.md), including `dotbot`, `explore`, `github-token`, `lpack`, `node-run`, `screencaps.ts`, `set_max_listeners.cjs`, `synch-devspace.sh`, `thunar-standalone`, `update-npm.sh`, and `web-mirror.sh`.

## Cron jobs

Folder documentation: [`cronjobs/DOCUMENTATION.md`](./cronjobs/DOCUMENTATION.md).

This folder contains scheduled automation for Docker backups, disk-space Discord alerts, repository updates, and download synchronisation. The msgvault cron commands now live under [`tools/msgvault/`](../tools/msgvault/README.md) so related sync and backup helpers stay together.

## Documentation coverage note

Markdown files next to a feature remain the detailed documentation for that feature; this top-level document links to them instead of duplicating their full content.
