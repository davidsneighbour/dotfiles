<!-- markdownlint-disable dnb-title-case-style -->
# AI tooling selection

[ai-tooling](https://github.com/davidsneighbour/ai-tooling) owns the shared agent instructions, skills manager, usage command, and repeatable installer. Check out its approved revision beside dotfiles as `../ai-tooling`, then run `npm ci` there. Dotbot calls that checkout without fetching or updating it. Keep both checkouts together; the compatibility file links under `configs/agents` and `bashrc/helpers/ai-usage` point to it.

The AI profile calls `install.sh --profile "$HOME/.dotfiles/configs/ai-tooling/profiles/$(hostname).json" --yes`. It remains in the default Dotbot include order. Profiles select instructions, maintained skills, third-party skills, and tools. Unknown hostnames fail with a missing-profile error. Only Anansi has an approved profile. Dionysus has no new selection; do not run the AI profile there until a profile is agreed. Its Ubuntu version stays unchanged.

Preview with `../ai-tooling/install.sh --profile configs/ai-tooling/profiles/anansi.json --dry-run`. Check with the same command and `--check`. Supply Node.js and npm on PATH, including for unattended Dotbot runs. The independent installer has no dotfiles runtime fallback.

Private Claude and Codex settings remain linked by Dotbot. The independent installer never reads or replaces their contents. Project skills remain in dotfiles. Maintained collection sources remain in skillwerk. Open WebUI and its data remain unchanged. `ollama` is excluded from the independent installer; the [workstation `ollama` installer](../installs/50-ollama.sh) is separate. `ollama` is available only on Anansi itself, not on the LAN. The `codex-local` function remains a removal candidate until its retirement is handled separately.

`agent-skills` and `ai-usage` retain their old paths through compatibility links. `skillz` now calls the independent installer; use `skillz --yes`. It uses the profile of the current host by default, and stops with an error if that profile does not exist. Pass `--profile FILE` to select another one. It no longer generates Dotbot YAML or removes links under the broad `davidsneighbour` directory. Obsolete maintained links require manual review and removal. `install-skills` now restores the tracked third-party catalogue. `codex-update` reconciles the committed profile and pinned version, rather than selecting `latest`.

After an nvm upgrade, load the new runtime, run `codex-update`, and check `codex --version`. General npm runtime maintenance stays in dotfiles. Claude's existing native CLI, plugins, and integrations remain locally managed during this migration; no private settings or plugin caches are extracted as templates.

To roll back, revert the dotfiles migration commit, restore the old managed source files from Git, and keep the independent checkout until all global links have been reviewed. Do not delete agent state directories or private settings.
