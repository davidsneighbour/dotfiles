# Package fragments

`package.json` is generated. The JSONC fragments in this folder are its source. [@davidsneighbour/nanny](https://github.com/davidsneighbour/nanny) merges them into `package.json`.

The committed [`nanny.config.jsonc`](../../nanny.config.jsonc) in the repository root sets this folder as the fragment directory, instead of the nanny default `src/packages`. For a setting on one machine only, use a `nanny.config.local.jsonc` in the repository root. Git ignores this file.

## Fragments

* `legacy/starter.jsonc` holds `scripts`, `dependencies`, and `devDependencies`.
* `system/default.jsonc` holds all other `package.json` fields, for example `wireit`, `engines`, `cspell`, and `overrides`.

Nanny reads every `**/*.jsonc` file in this folder. You can split `legacy/starter.jsonc` into fragments by topic later.

## Workflow

Change the fragments, not `package.json`. Then run these commands from the repository root:

```bash
npx nanny generate-package --dry-run   # show the merged result
npx nanny generate-package             # write package.json
npx nanny check                        # report drift, read-only
```

`npm install`, dependency update pull requests, and other tools change only `package.json`. After such a change, run `npx nanny update-package` to copy the dependency versions into the fragments, and add new scripts or other keys to the fragments by hand. If you do not, the next `generate-package` run reverts the change.

`nanny check` also reports uncommitted changes in `package.json`, so it fails while such changes are not committed.

## Agent skill

The nanny agent skill is in [.agents/skills/nanny](../../.agents/skills/nanny/SKILL.md), with a link in `.claude/skills/nanny`. `skills-lock.json` in the repository root records its source. To update the skill, run `npx skills update nanny --project` in the repository root.
