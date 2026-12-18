# `bashrc/partials/_programs` documentation

This folder contains program initialisation snippets. They are Bash shell-definition snippets, not standalone commands.

## Stages and numbers

The number prefix of a file decides when it runs. Files run in number order inside their stage.

| Range | Stage | Runs from | Purpose |
| --- | --- | --- | --- |
| `1xx` | Environment | `~/.profile` and `bashrc/bashrc` | `PATH` and environment variables. Safe in non-interactive login shells. |
| `5xx` | Interactive | `bashrc/bashrc` | Bash completions. |
| `6xx` | Interactive | `bashrc/bashrc` | Tools that wrap existing completions. They must come after all `5xx` files. |
| `7xx` | Interactive | `bashrc/bashrc` | Other interactive integrations. |
| `9xx` | Interactive | `bashrc/bashrc` | The prompt. It must come last. |

`bashrc/bashrc` runs the environment stage (`1*`) before it cleans up `PATH` with `dnb_path_sanitise`. After that, no snippet changes `PATH`. It runs the interactive stage (`[2-9]*`) after all partials. `~/.profile` runs only the environment stage. `~/.bashrc` and `~/.bash_profile` do not run this folder.

A login shell runs the environment stage twice, once from `~/.profile` and once from `bashrc/bashrc`. Files in the `1xx` range must give the same result when they run twice.

To add a snippet, choose the range for its stage. Then choose a number that puts it after the snippets it needs. For example, a tool that comes from Homebrew needs a number above `100`.

When a snippet runs only if a program is installed, check the program with `dnb_optional` (see [`lib/README.md`](../lib/README.md#optional-programs)). Then `optional-tools --missing` lists the program when it is missing.

## `100-brew.sh`

Runs Homebrew's `brew shellenv bash` and evaluates the output. This puts Homebrew on `PATH` and exports its variables, such as `HOMEBREW_PREFIX`.

Requirements: Linuxbrew/Homebrew installed at `/home/linuxbrew/.linuxbrew/bin/brew`.

## `110-nvm.sh`

Exports `NVM_DIR=${HOME}/.nvm` and sources `${NVM_DIR}/nvm.sh` when present. When `nvm` is already loaded in the same shell (the second run in a login shell), it does not load it again, but puts the active Node version in front of `PATH` again. In interactive shells, it then runs `nvm use --silent`, which uses a `.nvmrc` file in the start folder when there is one.

Requirements: `nvm` installed under `${HOME}/.nvm`.

## `120-cargo.sh`

Sources `${HOME}/.cargo/env` when present. This puts the Rust toolchain (`rustup`, `cargo`) on `PATH`.

Requirements: none. Without the Rust toolchain, the snippet does nothing.

## `130-user-paths.sh`

Puts `${HOME}/.local/bin` and `${HOME}/.opencode/bin` in front of `PATH` when the folders exist. `${HOME}/.local/bin` comes first.

Installers such as `opencode` and Antigravity CLI append `PATH` lines to `~/.bashrc`, `~/.profile`, or `~/.bash_profile`. Move such lines here, so that they run in the environment stage, before `bashrc` cleans up `PATH`.

## `500-brew-completions.sh`

Sources every completion script in `${HOMEBREW_PREFIX}/etc/bash_completion.d`. Homebrew packages such as `gh`, `gum`, and `glow` install their Bash completion there. The scripts stay in that folder and are not copied into `_completions`, because they link to versioned package files that change with each `brew upgrade`. When the folder is missing, nothing happens.

## `510-nvm-completion.sh`

Sources `${NVM_DIR}/bash_completion` when present.

## `520-codex.sh`

Runs `codex completion bash` and evaluates the output. When `codex` is missing, the snippet logs a short note if `DNB_VERBOSE` is set and continues.

`codex` is a global npm package, so it is on `PATH` only after `110-nvm.sh`. This is why it is here and not in `partials/completions`.

Requirements: the `codex` CLI, installed as a global npm package for the nvm default Node version.

## `600-fzf.sh`

Runs `fzf --bash` and evaluates the output. See the [shell integration setup](https://github.com/junegunn/fzf#setting-up-shell-integration). This adds fuzzy completion with `**<TAB>` and these key bindings:

* Ctrl+T inserts files and folders.
* Ctrl+R searches the command history.
* Alt+C changes to a folder.

When `fzf` is missing, the snippet logs a short note if `DNB_VERBOSE` is set and continues.

The fuzzy completion wraps the completions that already exist for commands such as `cd`. This is why the snippet comes after `partials/completions` and all `5xx` snippets.

Requirements: a version of `fzf` that supports `--bash`, installed through Homebrew (`configs/installs/90-brew-packages.sh`).

## `700-zoxide.sh`

Runs `zoxide init bash` and evaluates the output when `zoxide` is installed. Otherwise it logs a short note if `DNB_VERBOSE` is set.

## `900-starship.sh`

Exports `STARSHIP_CACHE` and `STARSHIP_CONFIG` and runs `starship init bash` once per shell process. When `~/.bashrc` is sourced again in the same shell, for example with the `reload` alias, the snippet does not initialise Starship again. Starship changes `PROMPT_COMMAND`, so this snippet comes last.

Requirements: `starship` on `PATH` for the prompt. Without it, the shell keeps the default prompt.
