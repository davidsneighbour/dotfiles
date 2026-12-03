# Environment variables and recovery

Use Varlock to describe, validate, and load environment configuration. Use pass to store developer secrets as GPG-encrypted files. Keep Enpass for personal passwords. This setup works locally; the existing private protected repository supplies transport and backup for the encrypted pass store.

Cloudflare [announced the Varlock acquisition on 2 December 2026](https://blog.cloudflare.com/varlock-joins-cloudflare/). Its commitment to MIT licensing and vendor neutrality makes adoption independent of Cloudflare hosting. Future Cloudflare Secrets Store integration is a roadmap item, not a dependency of this workstation. Astro has an [official Varlock integration](https://varlock.dev/integrations/astro/); adopt it per project after checking its existing environment handling and deployment needs.

## Current integration

* `package.json` and the lockfile pin Varlock `1.25.0` and its official pass plugin `1.0.4`. Run `npm install` in the dotfiles root to restore them. The scripts below use these local packages.
* The workstation APT package list includes `pass` and `gnupg`. The npm default package list also includes `varlock@1.25.0` for a global CLI on hosts that opt into that list. Keep the local and global Varlock version pins aligned. The global CLI alone does not provide the project-local pass plugin.
* [Global environment instructions](../configs/agents/instructions/security/environment.instructions.md) apply on demand through the shared agent router. The existing Dotbot AI links expose them to Claude Code and Codex; no new agent launch wrapper is needed.
* [Clockify's schema](../tools/clockify/.env.schema) is the first opt-in entry point. Existing shell, desktop, and cron callers retain their current loaders. No existing credentials are moved, encrypted, or removed by installation.

## Files and precedence

Commit `.env.schema` with variable names, descriptions, types, public defaults, and explicit `@sensitive` annotations for credentials. Agents work with that file. Keep real `.env`, `.env.local`, and environment-specific value files ignored by Git and private to the user (`0600`). The dotfiles ignore rules permit secret-free `.env.schema`, `.env.example`, and `.env.template` files, and ignore other `.env.*` files and Varlock runtime state. Review the content before committing any permitted file.

For the Clockify entry point, the schema resolves `CLOCKIFY_TOKEN` from pass. Local `.env` and `.env.local` values can override it, and the process environment has the highest precedence. The schema never imports the full personal environment. The npm scripts set `PASSWORD_STORE_DIR` to the developer store explicitly. For direct `pass` or `varlock` commands, export that variable first as shown below. The pass plugin does not expand `~` in a literal `storePath`, so the scripts use the shell-expanded home path.

The existing protected Dotbot profile links `~/.env` to `protected/.env`. Leave that format intact while existing tools read it directly. Varlock `1.25.0` rejects direct imports of bare `.env` files (single-file imports require `.env.*`); the Clockify Varlock entry point therefore does not import `~/.env`. Its old launcher still reads `~/.env` as before.

Varlock treats `KEY=` as undefined, which does not override a lower-precedence value. Use `KEY=""` for an explicit empty value. This differs from some existing dotenv loaders. Do not replace a loader without checking precedence and empty-value behaviour. Plain dotenv and shell consumers cannot resolve `pass(...)` or `varlock(...)` expressions.

## Initialise the developer store

Install pass if it is not available:

```bash
sudo apt-get install pass gnupg
```

Choose a GPG key with an encryption-capable key or subkey, and record its full fingerprint. This repository does not select a key or create one automatically. The selected approach is a dedicated developer encryption key. Create it interactively with `gpg --full-generate-key`, then make an independent encrypted or offline backup before storing real credentials. An SSH key such as `~/.ssh/id_ed25519.pub` can authenticate Git access but cannot act as a GPG recipient for pass. On this workstation, `~/.gnupg` is managed by the protected configuration; do not change or replace it as part of an automatic setup.

In a terminal, set the store path for these setup commands and initialise it. Replace `GPG_FINGERPRINT` with the selected fingerprint:

```bash
export PASSWORD_STORE_DIR="${HOME}/.dotfiles/protected/password-store"
install --directory --mode=0700 "${PASSWORD_STORE_DIR}"
pass init GPG_FINGERPRINT
```

Add the Clockify token through the hidden interactive prompt from pass. Do not put the token in command arguments, an agent message, or shell history:

```bash
pass insert dotfiles/clockify/CLOCKIFY_TOKEN
```

Use `<project>/<service>/<VARIABLE>` for subsequent entries. Each project schema should request only the entries it needs. `pass insert` writes an encrypted entry. Do not run `pass git init`: the store is a subfolder of the protected repository, not a nested repository. Record changes through the protected repository with explicit paths. Do not remove an old credential copy until all its consumers have migrated and recovery has been tested.

## Validate and run

From the dotfiles root:

```bash
npm run env:check -- -p tools/clockify
npm run env:run -- -p tools/clockify -- node tools/clockify/src/cli.ts status
```

`env:check` uses `varlock load --agent`. Inspect sensitivity annotations first; agent mode relies on them. `env:run` supplies individual variables without the serialised configuration graph. Both scripts disable Varlock telemetry for their invocation. Neither script uploads secrets or provides a sandbox. Other inherited process variables remain available to the child, and the child can disclose credentials if it logs them.

An unavailable key, missing entry, or invalid configuration stops the requested command. Unrelated tools do not depend on this entry point. GPG can prompt through pinentry; headless or cron use needs a separate authentication design before migration. Do not solve unattended access by putting a passphrase in `.env`.

Avoid `varlock printenv`, `reveal`, raw export formats, and debugging commands in agent transcripts. Redaction is not a guarantee for all validation errors or arbitrary child output. The official [pass plugin guide](https://varlock.dev/plugins/pass/) describes its GPG and authentication requirements; the [CLI reference](https://varlock.dev/reference/cli/load-and-run/) describes injection and redaction limits.

## Backup and restore

Use the existing **private** protected repository. It already has its own Git history and remote; no second repository or remote is needed. Inspect its status before recording a store change, and stage only the store paths:

```bash
git -C "${HOME}/.dotfiles/protected" status --short
git -C "${HOME}/.dotfiles/protected" add -- password-store/
```

Inspect the staged diff and ensure that it contains only the intended encrypted entries and `.gpg-id` recipient files before committing. Commit and push through the protected repository only when authorised; do not include unrelated staged work. Neither Varlock nor pass automatically synchronises this subfolder. Pull the protected repository with `--ff-only` before changes on another workstation and push authorised commits after changes. Resolve Git conflicts deliberately. Entry paths and Git history can reveal service names even though the values are encrypted. Deleting or rotating an entry does not remove its previous ciphertext from Git history.

The remote holds ciphertext, not a recovery key. Keep the GPG private key, its passphrase, and any key file or hardware-token recovery requirements available through a separate encrypted or offline backup. Do not keep the only key backup on the workstation or in the same Git repository. Enpass can retain recovery information without serving as the automated developer store.

On a replacement workstation:

1. Restore dotfiles, run `npm install`, and install pass and GnuPG.
2. Restore the selected GPG private key through the approved private backup process. Check that the fingerprint matches `.gpg-id` in the pass store.
3. Restore the existing protected repository and its Dotbot links; its `password-store/` subfolder is the store. Keep that folder private (`0700`).
4. Run the redacted Clockify validation command and confirm that GPG can decrypt. Then run an authorised read-only command such as Clockify `status`.
5. Test this procedure on a second system or isolated account before treating the remote as a verified recovery solution.

Varlock's [local encryption](https://varlock.dev/guides/local-encryption/) is device-bound. It is useful for local protection, but its payloads are not a portable substitute for the pass store and its GPG key backup. This change configures the integration; it does not establish that a real remote backup or restore has succeeded.
