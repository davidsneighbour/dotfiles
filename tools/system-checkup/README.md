# System checkup

A manual health check for this workstation. Run `system-checkup --help` for options. Google Drive mounts also have a separate scheduled monitor; see [storage](../../configs/workspace/storage/README.md).

## Files

| Path | Purpose |
| --- | --- |
| `system-checkup` | Runner. Run `system-checkup --help` for all options. |
| `lib.sh` | Shared check helpers (`check_mount_responds`, `check_gdrive_label`). |
| `checks.d/*.sh` | One check per file. Only executable files run, in name order. |
| `~/.local/state/system-checkup/report.txt` | Last report. Failed checks first, each with a fix hint. |
| `~/.local/state/system-checkup/failures` | Number of failed checks in the last run. |
| `~/.logs/YYYYMMDD.log` | Shared daily logfile. Each full run writes one entry per check (slug `system-checkup`). |

## Current checks

| Check | Passes when |
| --- | --- |
| `10-gdrive-pkollitsch` | `~/GoogleDrive/pkollitsch` is a `fuse.google-drive-ocamlfuse` mount and its root folder can be listed. |
| `11-gdrive-davidsneighbour` | Same for `~/GoogleDrive/davidsneighbour`. |
| `20-storage` | `/mnt/storage` (the external "Storage" drive) is an `ext4` mount and its root folder can be listed. |
| `30-private-vault` | The Cryptomator vault "protected" is unlocked: `~/.local/share/Cryptomator/mnt/protected` is a `fuse.fuse-nio-adapter` mount, its root folder answers a listing, and the mount has no `allow_other` option. A locked vault fails this check. |
| `31-vault-backup` | Every destination of `configs/workspace/storage/vault-backup.sh` (Storage drive, Google Drive mount, and Dropbox) has a verified vault archive from the last two days. |
| `32-hal2025-backup` | The Storage drive has a complete [backup of the HAL 2025 services](../../configs/workspace/storage/README.md#hal-2025-backup) that is at most two days old. |
| `40-ai-config-links` | `~/.claude/settings.json` and `~/.codex/config.toml` are links into `protected/ai-configs`. Claude Code and Codex can replace a link with a regular file when they save settings. The check then exits 3, and the `dotfiles` helper refuses to run Dotbot until the file is merged by hand. A missing link, or a link whose target does not exist (for example while the vault is locked), exits 1 and does not block `dotfiles`. |

google-drive-ocamlfuse has no separate health command. The mount check is the alive check: a broken FUSE mount fails `stat` on its root folder, and a hung one does not answer a listing within 20 seconds. Both count as failures.

## Add a check

1. Create an executable file `checks.d/NN-name.sh`. `NN` sets the order.
2. Print one or more short lines that say what was found. On failure, add a line that starts with `Fix:` and says what to do.
3. Exit 0 when the check passes and non-zero when it fails.

A check runs as its own process, with a 60-second limit. `SYSTEM_CHECKUP_DIR` is set to this folder, so a check can use the shared helpers:

```bash
#!/bin/bash
#
# One line that says what this check makes sure of.

# Checks run through system-checkup, which exports SYSTEM_CHECKUP_DIR.
: "${SYSTEM_CHECKUP_DIR:?run this check with: system-checkup --check <name>}"
# shellcheck source=tools/system-checkup/lib.sh
source "${SYSTEM_CHECKUP_DIR}/lib.sh"

check_mount_responds "/mnt/example" "ext4"
```

Put a helper in `lib.sh` only when more than one check uses it. To turn a check off for a time, remove its executable bit (`chmod -x`).

Test a single check without changing the report:

```bash
~/.dotfiles/tools/system-checkup/system-checkup --check NN-name
```
