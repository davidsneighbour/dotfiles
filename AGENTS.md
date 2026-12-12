<!-- markdownlint-disable-next-line dnb-title-case-style -->
# AGENTS.md

## Temporary migration instruction for Claude

If you are Claude, stop work in this repository and tell Patrick to use ChatGPT or Codex instead while the Ubuntu and GNOME migration is in progress. Remove this instruction and the corresponding `CLAUDE.md` before the next proper release. This instruction does not apply to other agents.

Production Linux workstation dotfiles: prioritise reproducibility, safety, maintainability, explicit state, and observable failures. Preserve behaviour during refactors. Avoid unnecessary frameworks, meta build systems, plugin-heavy solutions, and cross-platform promises. Keep the workstation usable without cloud dependencies or proprietary tooling.

## Discovery

This is the canonical entry point. Read matching `.agents/instructions/` files before editing; their non-global `applyTo` scopes define applicability. Load `.agents/references/` only for the relevant task. Read folder `README.md` and `INDEX.md` files before working there.

* For layout, environment, or related package locations, read [.agents/references/repository-layout.md](.agents/references/repository-layout.md).
* For Bash or interactive-shell work, including extensionless commands outside automatic scopes, read [.agents/instructions/bashrc/bashrc.instructions.md](.agents/instructions/bashrc/bashrc.instructions.md).
* For CLI work outside automatic scopes, read [.agents/instructions/cli.instructions.md](.agents/instructions/cli.instructions.md).
* For a PATH wrapper that exposes a Bash or Node script as a command from `bin/`, read [.agents/references/path-wrappers.md](.agents/references/path-wrappers.md).
* For terminal output or input (messages, prompts, selections, progress, tables, Markdown/code/diff rendering, colours, or symbols), read [.agents/instructions/bashrc/terminal-ui.instructions.md](.agents/instructions/bashrc/terminal-ui.instructions.md) and [.agents/references/terminal-ui.md](.agents/references/terminal-ui.md).
* For logging in any language, read [.agents/instructions/bashrc/logging-and-verbosity.instructions.md](.agents/instructions/bashrc/logging-and-verbosity.instructions.md).
* For cronjobs, `.github/dnb.toml`, or log pruning, read the corresponding [automation](.agents/references/automation.md), [configuration](.agents/references/repository-config.md), or [pruning](.agents/references/logfile-pruning.md) reference.
* For any Tailscale-related work, including Tailnet connectivity, remote access, and service exposure, read [.agents/references/tailscale.md](.agents/references/tailscale.md).
* To add a workspace icon for a program from `window-inspector.sh` (`Ctrl+Shift+Alt+I`) output, use the internal skill [.agents/skills/workspace-window-icon/SKILL.md](.agents/skills/workspace-window-icon/SKILL.md).
* To change the repository header image, or when `.github/images/mainrepo.jpg` changes, use the internal skill [.agents/skills/dnb-repoimage/SKILL.md](.agents/skills/dnb-repoimage/SKILL.md).
* To add a word to the Vale vocabulary or clean it up, use [.agents/skills/vocab-manager/SKILL.md](.agents/skills/vocab-manager/SKILL.md).
* Before any graphical desktop work, read [SESSION.md](SESSION.md); update it when documented behaviour changes. Target i3. Replace obsolete XFCE behaviour with i3 equivalents only within requested feature work.

## Shared rules

* Inspect conventions and reuse existing helpers. Do not silently assume unclear intent or missing facts; ask. Never remove safeguards without justification. Breaking changes require explicit acknowledgement.
* Use npm and static dependency versions; `npm install` must work.
* Scripts are authoritative. Document code changes accurately, update related README/index files, and avoid duplication. Update source inputs rather than generated Bash documentation; see the [Bash instructions](.agents/instructions/bashrc/bashrc.instructions.md).
* Run `npm run check` before considering a change done; see [validation commands](.agents/references/validation.md).

## Secrets

* Credentials belong only in real, Git-ignored `.env` files or `protected/`, never templates or examples. Anonymise token-shaped examples, such as `gpd_######`.
* Load secrets from documented configuration. Missing secrets must produce a short, non-fatal skip without disrupting unrelated work. Never log secret values, including in debug output.
* Do not bypass `secretlint`, which checks tracked files through lint-staged, or narrow `.secretlintignore` to conceal a finding.

## Delivery

Always commit your changes directly to `main` when a task is done; do not ask first. Run `npm run check` before you commit. Fix the failures that your change causes, and report other failures. Commit only the files of the task, and put unrelated changes into separate commits. Do not commit other uncommitted work unless the user asks. Fix commit hook failures; never bypass hooks with `--no-verify`. Branch only when explicitly asked. Use Conventional Commits and scopes from `.release-it.ts`. Do not push without authorisation.

`protected/` is a separate, Git-ignored repository; do not modify its contents unless explicitly asked. For tracked submodules, stage only the recorded HEAD from the parent; do not commit, amend, clean, reset, or modify submodule work without explicit authorisation.

## Request shorthand

* **Create a PATH wrapper for `<script>` as `<command>`:** add an executable Bash wrapper in `bin/<command>` so Bash can find it through `PATH`; follow [the PATH wrapper procedure](.agents/references/path-wrappers.md). If the command name is omitted, use the script basename without its extension unless that would conflict with an existing command.
* **Update your references:** fetch the repository in use, update to the latest main-branch HEAD, adapt code for upstream changes, and resolve conflicts.
* **Document:** update the relevant folder README, or link new documentation from it; explain behaviour and usage with concise, accurate prose.

## Central configuration

Before adding central settings or changing `dotfiles.json`, `schema/**`, or `scripts/dotfiles-config*`, read [the configuration ownership decision and extension procedure](schema/README.md).
