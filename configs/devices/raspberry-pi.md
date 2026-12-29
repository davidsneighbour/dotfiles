# Raspberry Pi maintenance

Shared procedures for [HAL 2025](hal2025.md) and [HAL 2026](hal2026.md). Read the individual machine record first, especially the protected configuration differences. The workstation setup in [FIRST-STEPS.md](../../FIRST-STEPS.md) is not a Pi provisioning profile.

## Update the dotfiles checkout

Use standard SSH over Tailscale under the user `patrick`. Follow the [Tailscale connection policy](../../.agents/references/tailscale.md). Verify the hostname before changing the machine. The two hosts have independent checkouts of the same public repository.

Run on the selected Pi:

```bash
hostname
cd ~/.dotfiles
git status --short --branch
git branch --show-current
git remote -v
```

Expect `main`. Inspect any tracked changes, untracked files and divergence before proceeding. Do not discard local work, reset the branch, clean untracked files or modify submodules.

Fetch and fast-forward only:

```bash
git fetch origin main &&
  git merge --ff-only origin/main &&
  git status --short --branch
```

If the SSH remote rejects authentication, the public repository can be fetched via HTTPS without unlocking the vault or changing the configured remote:

```bash
GIT_TERMINAL_PROMPT=0 git fetch --no-tags \
  https://github.com/davidsneighbour/dotfiles.git \
  refs/heads/main:refs/remotes/origin/main &&
  git merge --ff-only origin/main &&
  git status --short --branch
```

Stop on any fetch error, merge conflict or non-fast-forward result. Do not push from a Pi unless Patrick explicitly asks.

Updating the tracked checkout does not apply Dotbot, install packages, change system services or restart containers. Do not automatically run the default `dotfiles` command: its [default and included profiles](../dotbot/README.md) contain workstation links and desktop commands, including forced changes to protected links. Review and apply only the relevant feature or configuration for the selected Pi.

## Protected vault

Anansi is the source of the encrypted Cryptomator vault. Both Pi hosts have a one-way local replica; neither is an authoring or backup source. On 21 December 2026 the encrypted copy on each host was approximately 130 MiB and was checksum verified. A separate disposable test vault mounted read-only successfully under systemd on each host. The real vault needs the password from Enpass. Never send or log the password.

| Component | Location on each Pi |
| --- | --- |
| Encrypted vault | `~/.protected/protected/` |
| Decrypted mount | `~/.local/share/Cryptomator/mnt/protected` |
| CLI | `~/.local/opt/cryptomator-cli-0.7.0/bin/cryptomator-cli` |
| Installed local helper | `~/.local/bin/protected-vault` |
| Transient systemd user service | `cryptomator-protected.service` |

The helper is installed locally on both hosts, not tracked in the repository. The official Cryptomator CLI 0.7.0 ARM64 release includes its Java runtime and supports FUSE on these systems; see [the upstream CLI repository](https://github.com/cryptomator/cli). Both hosts already have `fusermount3` and `/dev/fuse`.

### Unlock, check and lock

Run on the Pi in an interactive SSH terminal:

```bash
~/.local/bin/protected-vault --mount
```

The helper asks for the passphrase interactively, sends it through a private runtime FIFO to the CLI, and removes the FIFO. It does not store the passphrase in a file or in process arguments. The service uses umask `077` and mounts read-only to prevent conflicting writes to the replica.

Check the mount, view service diagnostics or lock it:

```bash
~/.local/bin/protected-vault --status
journalctl --user --unit=cryptomator-protected.service --no-pager
~/.local/bin/protected-vault --unmount
```

A successful mount must be a read-only FUSE filesystem, not merely an existing directory. The helper supports `--help`. Its transient service is not enabled at boot; a reboot requires manual unlocking. HAL 2025 may also lose the mount when its last login session ends. HAL 2026 has user lingering enabled.

If the helper is unavailable, the CLI can mount in the foreground with the following equivalent flags. Stop with Ctrl+C. The CLI prompts for the password; do not put it into the command line.

```bash
umask 077
mkdir -p ~/.local/share/Cryptomator/mnt/protected
~/.local/opt/cryptomator-cli-0.7.0/bin/cryptomator-cli unlock \
  --password:stdin \
  --mounter=org.cryptomator.frontend.fuse.mount.LinuxFuseMountProvider \
  --mountPoint="$HOME/.local/share/Cryptomator/mnt/protected" \
  --mountOption=-oro \
  --mountOption=-oumask=077 \
  --mountOption=-oauto_unmount \
  "$HOME/.protected/protected"
```

### Refresh the encrypted replica

No recurring sync is configured. Perform a manual one-way refresh after changing the vault on Anansi. Never sync decrypted files or update the ciphertext beneath a mounted replica. Do not run syncs concurrently.

1. Stop the Pi mount with `protected-vault --unmount` if mounted. Confirm it is not a mount using `mountpoint`. Pause any vault-using services for the duration.
2. On Anansi, close applications that write to the vault and preferably lock it. Check that `~/.protected/protected/` is the encrypted source containing `vault.cryptomator` and `masterkey.cryptomator`, not the decrypted FUSE mount.
3. On Anansi, select the target below (change the hostname for HAL 2026). Create a new private staging directory and copy ciphertext only:

```bash
target=patrick@hal2025.trout-tortoise.ts.net
ssh "$target" 'umask 077; mkdir -m 700 ~/.protected/protected-next' &&
  rsync -a --delete --chmod=D700,F600 \
    ~/.protected/protected/ "$target:.protected/protected-next/"
```

The directory creation must succeed before copying. If it already exists, inspect the interrupted staging copy before reusing it. Use the host-key alias from the relevant machine record if the normal SSH configuration does not work.

Run a checksum-based comparison against the staging copy:

```bash
rsync -acni --delete --chmod=D700,F600 \
  ~/.protected/protected/ "$target:.protected/protected-next/"
```

Continue only if the comparison exits successfully and reports no differences. If it reports differences, repeat the copy and comparison with the source quiescent. The deletion option applies only to the staging copy; it must never point at the decrypted mount or an existing production directory.

On the Pi, check that the mount remains locked and the staging vault is complete. Keep the previous encrypted replica as a rollback copy:

```bash
cd ~/.protected &&
  ! mountpoint -q ~/.local/share/Cryptomator/mnt/protected &&
  test -f protected-next/vault.cryptomator &&
  test -f protected-next/masterkey.cryptomator &&
  test -d protected &&
  test ! -e protected-previous &&
  mv -T protected protected-previous &&
  mv -T protected-next protected
```

If the final rename fails, restore `protected-previous` to `protected` before trying to unlock. If a previous rollback copy already exists, stop and review it rather than deleting it automatically. Unlock and verify the refreshed mount before deciding whether to remove the old **encrypted** replica. Keep the source vault and its [backups](../workspace/storage/README.md#vault-backup) independent.

### Reinstall the CLI if needed

Use the pinned ARM64 asset from the [official release](https://github.com/cryptomator/cli/releases/tag/0.7.0). Run the following on the target Pi. It checks the published SHA-256 digest and refuses to overwrite an existing installation.

```bash
(
  set -euo pipefail
  umask 077
  destination="$HOME/.local/opt/cryptomator-cli-0.7.0"
  mkdir -p "$HOME/.local/opt"
  test ! -e "$destination"
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  curl -fLsS \
    https://github.com/cryptomator/cli/releases/download/0.7.0/cryptomator-cli-0.7.0-linux-aarch64.zip \
    -o "$work/cli.zip"
  printf '%s  %s\n' \
    760ccdb3866658ef92266709e45f062fc55764f7c5a8994b955a384b3bdf7b57 \
    "$work/cli.zip" | sha256sum -c
  unzip -q "$work/cli.zip" -d "$work/unpacked"
  mv -T "$work/unpacked/cryptomator-cli" "$destination"
  "$destination/bin/cryptomator-cli" --version
)
```

The two current installations were verified using this digest. Do not blindly upgrade the CLI or the vault format; check compatibility with both Pi hosts and Anansi first.

## Operating system updates

Verify the device record and free disk space before any package upgrades. Run `sudo apt update` and review `apt list --upgradable` on the target. Install only the intended updates; do not perform a Debian major-release upgrade without a separate decision. Both hosts require the sudo password. Do not reboot either device or restart its workloads without considering its service role.
