# Environment variables and recovery

Use Varlock to describe, validate, and load environment configuration. Use pass to store developer secrets as GPG-encrypted files. Keep Enpass for personal passwords. This setup works locally; the Cryptomator vault `protected` holds the encrypted pass store, and the vault backup keeps its copies.

Cloudflare [announced the Varlock acquisition on 2 December 2026](https://blog.cloudflare.com/varlock-joins-cloudflare/). Its commitment to MIT licensing and vendor neutrality makes adoption independent of Cloudflare hosting. Future Cloudflare Secrets Store integration is a roadmap item, not a dependency of this workstation. Astro has an [official Varlock integration](https://varlock.dev/integrations/astro/); adopt it per project after checking its existing environment handling and deployment needs.

## Current integration

* `package.json` and the lockfile pin Varlock `1.25.0` and its official pass plugin `1.0.4`. Run `npm install` in the dotfiles root to restore them. The scripts below use these local packages.
* The workstation APT package list includes `pass` and `gnupg`. The npm default package list also includes `varlock@1.25.0` for a global CLI on hosts that opt into that list. Keep the local and global Varlock version pins aligned. The global CLI alone does not provide the project-local pass plugin.
* [Global environment instructions](../configs/agents/instructions/security/environment.instructions.md) apply on demand through the shared agent router. The existing Dotbot AI links expose them to Claude Code and Codex; no new agent launch wrapper is needed.
* [Clockify's schema](https://github.com/davidsneighbour/time/blob/main/.env.schema) in the sibling repository `time` is the first opt-in entry point. That repository pins its own Varlock and pass plugin. Existing shell, desktop, and cron callers retain their current loaders. No existing credentials are moved, encrypted, or removed by installation.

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

Use an approved existing GPG key with an encryption-capable subkey, or follow the creation procedure below if no suitable key exists. An existing key was selected for this workstation; do not create another one automatically. Keep its fingerprint in the private store configuration, rather than this public guide. An SSH key such as `~/.ssh/id_ed25519.pub` can authenticate Git access but cannot act as a GPG recipient for pass.

### Check or create the GPG key

Run these commands in your own terminal. GPG must ask for passphrases through its secure prompt; never pass a passphrase as an argument or send it to an agent. On this workstation, `~/.gnupg` links into `protected/.gnupg`. Do not replace the directory or change unrelated keys.

List existing private-key identities, fingerprints, expiry dates, and encryption subkeys:

```bash
gpg --list-secret-keys --keyid-format long --with-subkey-fingerprint
```

Select a key that is neither expired nor revoked and has an encryption subkey marked `[E]`. Copy its full primary fingerprint, not its short key ID. Read it into a variable for the remaining commands:

```bash
read -r -p 'Full GPG fingerprint: ' DEVELOPER_GPG_FINGERPRINT
gpg --list-secret-keys --with-subkey-fingerprint "${DEVELOPER_GPG_FINGERPRINT}"
```

If a new dedicated key is required, create a certification key with this label and a two-year expiry. Choose a strong passphrase in the interactive prompt. This command does not create the encryption subkey yet:

```bash
gpg --quick-generate-key 'Developer secrets' ed25519 cert 2y
gpg --list-secret-keys --with-subkey-fingerprint 'Developer secrets'
```

Read the new primary fingerprint into the variable above, then add its encryption subkey:

```bash
gpg --quick-add-key "${DEVELOPER_GPG_FINGERPRINT}" cv25519 encr 2y
gpg --list-secret-keys --with-subkey-fingerprint "${DEVELOPER_GPG_FINGERPRINT}"
```

Confirm that the listing contains the expected primary fingerprint and an `[E]` subkey. GPG also creates a revocation certificate at `~/.gnupg/openpgp-revocs.d/<FINGERPRINT>.rev`. Keep it with the private backup; importing an active revocation certificate would revoke the key, so do not import it during a normal restore. See the [GnuPG key management manual](https://www.gnupg.org/documentation/manuals/gnupg/OpenPGP-Key-Management.html) for these commands.

Before adding real secrets, complete [the key backup check](#verify-the-key-backup) and the interactive restore test below. Repeat the backup after adding subkeys, changing the key passphrase, or extending expiry. Keep old decryption subkeys while any stored data still needs them.

In the same terminal, set the store path and initialise it with the verified fingerprint:

```bash
export PASSWORD_STORE_DIR="${HOME}/.dotfiles/protected/password-store"
install --directory --mode=0700 "${PASSWORD_STORE_DIR}"
pass init "${DEVELOPER_GPG_FINGERPRINT}"
```

Add the Clockify token through the hidden interactive prompt from pass. Do not put the token in command arguments, an agent message, or shell history:

```bash
pass insert dotfiles/clockify/CLOCKIFY_TOKEN
```

Use `<project>/<service>/<VARIABLE>` for subsequent entries. Each project schema should request only the entries it needs. `pass insert` writes an encrypted entry. Do not run `pass git init`: the store is a folder in the vault, and the vault backup is its history. Do not remove an old credential copy until all its consumers have migrated and recovery has been tested.

## Validate and run

From the root of the `time` repository:

```bash
npm run env:check
npm run env:run -- -- node src/cli.ts status
```

The dotfiles root has the same two scripts. Select a schema folder there with `npm run env:check -- -p <folder>`.

`env:check` uses `varlock load --agent`. Inspect sensitivity annotations first; agent mode relies on them. `env:run` supplies individual variables without the serialised configuration graph. Both scripts disable Varlock telemetry for their invocation. Neither script uploads secrets or provides a sandbox. Other inherited process variables remain available to the child, and the child can disclose credentials if it logs them.

An unavailable key, missing entry, or invalid configuration stops the requested command. Unrelated tools do not depend on this entry point. GPG can prompt through pinentry; headless or cron use needs a separate authentication design before migration. Do not solve unattended access by putting a passphrase in `.env`.

Avoid `varlock printenv`, `reveal`, raw export formats, and debugging commands in agent transcripts. Redaction is not a guarantee for all validation errors or arbitrary child output. The official [pass plugin guide](https://varlock.dev/plugins/pass/) describes its GPG and authentication requirements; the [CLI reference](https://varlock.dev/reference/cli/load-and-run/) describes injection and redaction limits.

## Backup and restore

The pass store and the GPG keys are in the Cryptomator vault `protected`. `~/.dotfiles/protected` links to the decrypted mount of the vault, so the store is `~/.dotfiles/protected/password-store`, and `~/.gnupg` links to `~/.dotfiles/protected/.gnupg`. The [vault backup](../configs/workspace/storage/README.md#vault-backup) copies the encrypted vault once a day to the Storage drive, Google Drive, and Dropbox. It keeps 30 daily and 12 monthly archives. Neither Varlock nor pass synchronises the store; the vault backup is its only history.

Keep the vault password, the vault recovery key, and the GPG key passphrase outside the vault, in Enpass. Do not make access to the vault depend on a secret inside it. Entry paths can reveal service names even though the values are encrypted. A deleted or rotated entry stays in older vault archives until the retention removes them, after at most 12 months.

The former private Git repository `dotfiles-protected` is retired, and its local history was deleted. Older versions of the private files exist only in the vault archives.

### Verify the key backup

A usable software-key backup needs the public keyring, the primary private key, its encryption private subkey, and the revocation certificate. All are in `.gnupg/` in the vault, so every vault archive contains them. Find the keygrips that identify the private-key filenames, and check that the files exist:

```bash
gpg --with-keygrip --with-subkey-fingerprint --list-secret-keys "${DEVELOPER_GPG_FINGERPRINT}"
ls ~/.gnupg/private-keys-v1.d/ ~/.gnupg/openpgp-revocs.d/
~/.dotfiles/configs/workspace/storage/vault-backup.sh --status
```

Review filenames, not private-key contents, in a terminal transcript. The status shows the newest verified archive for each destination. A verified archive proves the stored copy; the next test proves that the copy can decrypt.

### Test recovery without changing the live keyring

1. Restore a vault archive into a new, empty folder, and add it to Cryptomator as described in [Restore](../configs/workspace/storage/README.md#restore). Give it a different display name, for example `restore-test`, and unlock it. Cryptomator mounts it at `~/.local/share/Cryptomator/mnt/restore-test`.
2. Run this in your terminal, with `DEVELOPER_GPG_FINGERPRINT` set as above. It copies the restored keyring into a private temporary directory, encrypts a harmless test message, and decrypts it using only that restored keyring. Enter the key passphrase in the GPG prompt if requested. No real credential is used:

   ```bash
   (
     set -euo pipefail
     umask 077
     RESTORED_VAULT="${HOME}/.local/share/Cryptomator/mnt/restore-test"
     DEVELOPER_RESTORE_DIR="$(mktemp -d)"
     cp -a "${RESTORED_VAULT}/.gnupg" "${DEVELOPER_RESTORE_DIR}/.gnupg"
     chmod 700 "${DEVELOPER_RESTORE_DIR}/.gnupg"
     printf '%s\n' 'Developer key recovery test' > "${DEVELOPER_RESTORE_DIR}/probe.txt"
     gpg --no-options --homedir "${DEVELOPER_RESTORE_DIR}/.gnupg" \
       --trust-model always --recipient "${DEVELOPER_GPG_FINGERPRINT}" \
       --output "${DEVELOPER_RESTORE_DIR}/probe.gpg" \
       --encrypt "${DEVELOPER_RESTORE_DIR}/probe.txt"
     gpg --no-options --homedir "${DEVELOPER_RESTORE_DIR}/.gnupg" \
       --output "${DEVELOPER_RESTORE_DIR}/restored.txt" \
       --decrypt "${DEVELOPER_RESTORE_DIR}/probe.gpg"
     cmp "${DEVELOPER_RESTORE_DIR}/probe.txt" "${DEVELOPER_RESTORE_DIR}/restored.txt"
     gpgconf --homedir "${DEVELOPER_RESTORE_DIR}/.gnupg" --kill gpg-agent
     rm -r -- "${DEVELOPER_RESTORE_DIR}"
     printf '%s\n' 'GPG backup restore test passed.'
   )
   ```

3. Lock the test vault, remove it from Cryptomator, and delete its folder.

The explicit trust setting applies only to this isolated test with the selected fingerprint. If a command fails, stop and investigate; do not initialise the store with an unverified key. The temporary directory remains after a failure so it can be inspected locally; stop its GPG agent and remove it afterwards. A successful test proves recovery from that archive on this system. It does not prove access to the backup accounts after losing this workstation.

On a replacement workstation:

1. Restore dotfiles, run `npm install`, and install pass and GnuPG.
2. Restore the vault and link `protected` to its mount, as described in [the first steps](../FIRST-STEPS.md#4-private-data). The `dotfiles` run links `~/.gnupg` into the vault. Check that the selected fingerprint matches `.gpg-id` in the pass store.
3. Run the redacted Clockify validation command and confirm that GPG can decrypt. Then run an authorised read-only command such as Clockify `status`.
4. Test this procedure on a second system or isolated account before treating the backups as a verified recovery solution.

Varlock's [local encryption](https://varlock.dev/guides/local-encryption/) is device-bound. It is useful for local protection, but its payloads are not a portable substitute for the pass store and its GPG key backup. Backup verification must distinguish matching remote files from a completed decryption test; record which checks actually passed.
