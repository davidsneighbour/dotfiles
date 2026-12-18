# Bash helper commands

The shell adds this directory to `PATH`. Executable helpers run as separate processes.

## Rebase and publish a branch

`git-rebase-push` fetches the selected base and working branches, rebases the local working branch onto the remote base, runs `npm run check` from the repository root, and pushes with an explicit `--force-with-lease`. Defaults are `main`, `origin`, and the current branch. The local base branch stays unchanged.

```bash
git-rebase-push
git-rebase-push --base development
git-rebase-push --base main --remote origin --branch rework/header -- make test
```

To override `npm run check`, supply a check command after `--`; it runs directly as an argument array. For several checks, use an existing repository check script. Use `--help` for all options and `--verbose` for progress. Running the helper without arguments uses all defaults and starts the workflow.

Both remote branches and the local working branch must exist. The helper requires a clean worktree and refuses active Git operations or remote working-branch commits missing locally. Selecting `--branch` switches to that branch and leaves it checked out. The push updates only that branch, and the lease rejects a remote branch changed since the fetch.

A rebase conflict stops before checks or publication. Resolve it with `git rebase --continue`, or cancel with `git rebase --abort`. A check failure leaves the rebased branch local. After completing a rebase manually or fixing failed checks, rerun the relevant checks, review the local and remote histories, and publish manually with `git push --force-with-lease origin <branch>` using your selected remote and branch. A retry can refuse the rewritten history because the remote commits are no longer ancestors. The helper does not stash, reset, or automatically resolve conflicts.

Source functions in `git-rebase-push`: `print_help` prints safe help, `die` reports an error and exits, and `run` executes an argument array and stops on failure.

## List missing optional programs

`optional-tools` shows which optional programs the Bash startup looks for but cannot find. For a missing program, the startup skips the code for it, for example the `fzf` key bindings or the `codex` completion. The helper starts a new login shell in a clean environment, as after a fresh login, and lists the checks that this shell ran.

```bash
optional-tools --missing
optional-tools --all
```

Each row names the program, the command or file that the startup looks for, what the startup uses it for, and the file and line of the check. The exit status is 0 when no program is missing, 2 when at least one is missing, and 1 for usage errors. Without options, the helper prints its help.

The list contains only checks that use `dnb_optional`. When you add startup code that runs only when a program is installed, check the program with `dnb_optional` (see [`lib/README.md`](../lib/README.md)), so that `optional-tools` lists it.

## Find desktop launchers

`find-launcher` lists the desktop launcher files (`*.desktop`) that contain a text. It searches `${XDG_DATA_HOME:-~/.local/share}/applications` and the `applications` folder below each entry of `XDG_DATA_DIRS`. `~/.local/share/applications` and `/usr/share/applications` are always included. The search follows subfolders and symlinked launchers, for example Flatpak exports. It ignores case and treats the text as a fixed string.

```bash
find-launcher claude
find-launcher --term "Exec=code" --case-sensitive
find-launcher --matches firefox
```

The file paths go to standard output, one per line. `--matches` prints each matching line as `path:line:text` instead. `--verbose` shows the searched folders and the number of matches on standard error. Without arguments, the helper prints its help. The exit status is 0 when a launcher matches, 1 when no launcher matches, and 2 for usage or read errors.
