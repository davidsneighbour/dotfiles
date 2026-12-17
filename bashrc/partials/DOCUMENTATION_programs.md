# `bashrc/partials/_programs` documentation

This folder contains program initialisation snippets. They are Bash shell-definition snippets, not standalone commands.

`bashrc/bashrc` sources every file in this directory (`partials/_programs/*`) near the end of interactive shell startup, after the named `partials/{functions,exports,aliases,completions,prompt,topical}` files.

## `100-brew.sh`

Runs Homebrew's `brew shellenv bash` and evaluates the output.

In interactive shells, it also sources every completion script in `${HOMEBREW_PREFIX}/etc/bash_completion.d`. Homebrew packages such as `gh`, `gum`, and `glow` install their Bash completion there. The scripts stay in that folder and are not copied into `_completions`, because they link to versioned package files that change with each `brew upgrade`. When the folder is missing, nothing happens.

Requirements: Linuxbrew/Homebrew installed at `/home/linuxbrew/.linuxbrew/bin/brew`.

## `110-nvm.sh`

Exports `NVM_DIR=${HOME}/.nvm`, sources `${NVM_DIR}/nvm.sh` when present, sources NVM Bash completion in interactive shells, and runs `nvm use --silent` in interactive shells when `nvm` is available.

Requirements: `nvm` installed under `${HOME}/.nvm`. Optional completion requires `${NVM_DIR}/bash_completion`.

## `120-fzf.sh`

Runs `fzf --bash` and evaluates the output. See the [shell integration setup](https://github.com/junegunn/fzf#setting-up-shell-integration). This adds fuzzy completion with `**<TAB>` and these key bindings:

* Ctrl+T inserts files and folders.
* Ctrl+R searches the command history.
* Alt+C changes to a folder.

When `fzf` is missing, the snippet logs a short note if `DNB_VERBOSE` is set and continues.

This snippet is in `_programs` and not in `_topical`. `bashrc/bashrc` sources the `_topical` partials before `100-brew.sh` adds Homebrew to `PATH`. In `_topical`, a fresh login shell cannot find `fzf` and skips the integration.

Requirements: a version of `fzf` that supports `--bash`, installed through Homebrew (`configs/installs/90-brew-packages.sh`).

## `130-codex.sh`

In interactive shells, runs `codex completion bash` and evaluates the output. When `codex` is missing, the snippet logs a short note if `DNB_VERBOSE` is set and continues.

This snippet is in `_programs` and not in `partials/completions`. `codex` is a global npm package, so it is on `PATH` only after `110-nvm.sh` selects the Node version. `partials/completions` loads before that.

Requirements: the `codex` CLI, installed as a global npm package for the nvm default Node version.
