# Storage

<!-- markdownlint-disable-next-line dnb-title-case-style -->
## Google Drive mounts

[`gdrive-mounts.sh`](gdrive-mounts.sh) mounts the Google Drive accounts `pkollitsch` and `davidsneighbour` with `google-drive-ocamlfuse` at `~/GoogleDrive/<label>`. Dotbot links and enables these systemd user units:

| Unit | Purpose |
| --- | --- |
| [`gdrive-mount@.service`](gdrive-mount@.service) | One instance per account (`gdrive-mount@pkollitsch.service`, `gdrive-mount@davidsneighbour.service`). It starts at login and runs `google-drive-ocamlfuse` in the foreground through `gdrive-mounts.sh --service`. When the process exits, systemd starts it again after 30 seconds, with longer waits up to 10 minutes when it fails again. On stop, it unmounts the drive and waits up to 20 seconds for the process to exit. If the drive is busy or hangs, systemd stops the process with SIGTERM. |
| [`gdrive-monitor.timer`](gdrive-monitor.timer) | Runs [`gdrive-monitor.sh`](gdrive-monitor.sh) two minutes after login and every five minutes. |

[`gdrive-monitor.sh`](gdrive-monitor.sh) finds the failures that systemd cannot see: a unit that is stopped, and a mount that hangs or reports "Transport endpoint is not connected". When a mount does not respond to two probes 10 seconds apart, the monitor stops the unit (this unmounts the drive lazily) and starts it again. File operations that are in progress on a hanging mount can fail. The monitor sends a desktop notification once when an account becomes unavailable, and once when it is connected again. A healthy check writes no log entry.

Do not start `google-drive-ocamlfuse` from a `Type=oneshot` unit. When the script of such a unit ends, systemd stops all its processes. This removed the mount seconds after the old monitor mounted it.

Without a valid Google sign-in, `--service` exits with status 78, and the unit does not restart. It does not start the browser sign-in, which needs you at the computer. Run `gdrive-mount --reauth --label <label>` (see [Expired or revoked sign-in](#expired-or-revoked-sign-in)).

When the unit is installed, `gdrive-mount` starts the unit instead of a separate process, so the drive stays supervised. The script waits for each mount. When a mount fails, it shows a desktop notification. It logs to the shared daily logfile `~/.logs/YYYYMMDD.log` (slug `gdrive`, and `gdrive/monitor` for the monitor), with the `google-drive-ocamlfuse` output of each mount or sign-in as one entry. The unit also writes that output to the journal: `journalctl --user -u gdrive-mount@pkollitsch.service`.

The units start when you log in, not at boot, because user lingering is off.

The [`gdrive-mount`](../../../bin/gdrive-mount) wrapper is available on `PATH`. Run `gdrive-mount --verbose` to mount all configured labels, or `gdrive-mount --label pkollitsch` to mount one account. With no arguments, the wrapper shows help.

Run `gdrive-mount --list-profiles` to list available profiles without mounting or starting sign-in. Help also shows this list. Profiles are directory names with a `config` file under `${XDG_CONFIG_HOME:-~/.config}/gdfuse/` or `~/.gdfuse/`; duplicate names appear once. Discovery does not change the default mount list (`pkollitsch` and `davidsneighbour`).

### Hide files shared with you

google-drive-ocamlfuse 0.9.3 adds the option `hide_shared_with_me`. It removes `.shared` from the listing of the mount's root folder, so that recursive tools such as `find` and `du` do not enter it. `.shared` stays available by path. To use it, add this to `~/.config/gdfuse/<label>/config`, then restart `gdrive-mount@<label>.service`:

```toml
[mount]
hide_shared_with_me = true
```

Install version 0.9.3 or later first (`google-drive-ocamlfuse -version`). Older versions reject the unknown key and do not mount the drive. `gdrive-sync` and `gdrive-push` use rclone, not the mount, so the option does not affect them.

### Desktop trash

The GNOME file library (GIO) trashes a file on a mount into the folder `.Trash-<uid>` at the top of that mount. On a google-drive-ocamlfuse mount, that folder and the trashed files go to Google Drive, outside the Google Drive trash. To stop this, the script puts an empty file `.Trash-<uid>` at the top of each mount. It does this after each mount, and also when the drive is already mounted. GIO then cannot make the trash folder. GNOME Files tells you that the file cannot go to the trash and offers to delete it at once. google-drive-ocamlfuse turns a delete into a move to the Google Drive trash. You restore the file in Google Drive for 30 days. A `rm` in the terminal does the same.

The GIO mount option `x-gvfs-notrash` does not work here, because `fusermount` drops `x-*` mount options. When an existing `.Trash-<uid>` folder holds no files, the script removes it first. When it holds trashed files, the script logs a warning and does not change it. Move or delete the files, then run `gdrive-mount --label <label>`.

### Expired or revoked sign-in

When Google rejects the stored refresh token (`Invalid refresh token. Quitting.` in the log), re-authorise the affected account by hand:

```bash
gdrive-mount --reauth --label pkollitsch
```

`--reauth` stops the label's unit if it runs without a mount, so that a restart cannot block the sign-in port. It then moves the label's `state` file (it holds the refresh token) to `state.bak-YYYYMMDD-HHMMSS`, runs `google-drive-ocamlfuse -label <label>` without a mount point so that it only does the browser sign-in, and then mounts the drive. If the sign-in fails, the old state file is restored.

google-drive-ocamlfuse waits for its browser command to exit before it reads the sign-in code from its local server on `127.0.0.1:8080`. When Chrome is not already running, `xdg-open` stays in the foreground until the last Chrome window closes, so the sign-in seemed to stop after the browser part. `--reauth` therefore passes `-browser` with a command that starts `xdg-open` detached through `setsid -f`. After the browser shows "Success!", the terminal continues within about 5 seconds. If `setsid` or `xdg-open` is missing, the script uses the default browser command and logs a warning; in that case, close the browser after the sign-in.

The `state` file is in `~/.local/share/gdfuse/<label>/` when `~/.config/gdfuse/<label>/config` exists, else in `~/.gdfuse/<label>/`.

Both labels use a custom OAuth client (`client_id` in the label's `config`). If that Google Cloud project's OAuth consent screen has the publishing status "Testing", Google expires its refresh tokens after 7 days, and the sign-in fails again each week. Set the publishing status to "In production" to stop this.

Run `gdrive-mount --help` for all options.

<!-- markdownlint-disable-next-line dnb-title-case-style -->
## Google Drive sync

[`gdrive-sync.sh`](gdrive-sync.sh) mirrors the rclone remote `gdrive:` into the local mirror folder with `rclone sync`. The folder and the drive that holds it are set in [`configs/dotfiles.json`](../../dotfiles.json) (see [Mirror location](#mirror-location)); on Anansi, the folder is `/mnt/storage/GoogleDrive`. The remote has the scope `drive.readonly`, so the sync goes down only. It deletes local files that are not on Google Drive, and it overwrites local changes. Keep local edits in a separate working folder. Google Docs, Sheets, and Slides arrive as Office files (rclone default). Shared drives and "Shared with me" are not part of `gdrive:`.

The [`gdrive-sync`](../../../bin/gdrive-sync) wrapper is available on `PATH`. With no arguments, it shows help.

| Command | Effect |
| --- | --- |
| `gdrive-sync --start` | Start the sync in the background and return. Closing the terminal does not stop it. Use this for the first sync, which takes hours or days. |
| `gdrive-sync --status` | Show whether a sync runs, its last progress line, the last result, and the rclone logfile. |
| `gdrive-sync --status --follow` | Refresh the current status every five seconds until Ctrl+C, including while idle. |
| `gdrive-sync --check` | Compare Google Drive with the local folder and show matching, missing, different, and unreadable file counts. |
| `gdrive-sync --diff` | Run the same comparison and also list paths for missing, different, or unreadable files. |
| `gdrive-sync --last-errors` | Show errors, warnings, and notices from the last completed sync, with repeated messages counted together. |
| `gdrive-sync --stop` | Stop the running sync. rclone removes its unfinished `.partial` files. |
| `gdrive-sync --restart` | Stop the running sync, then start it in the background. |
| `gdrive-sync --run` | Run the sync in this terminal and wait for its end. Ctrl+C stops it. The cronjob uses this. |
| `gdrive-push [<path>]` | Preview and confirm remote changes through the separate write connection. See [Push one folder or file](#push-one-folder-or-file). |
| `gdrive-pull [<path>]` | Sync one folder or file only (`gdrive-sync --pull`). See [Sync one folder or file](#sync-one-folder-or-file). |

Only one sync runs at a time (lock in `~/.local/state/gdrive-sync/`). `--run` and `--start` while a sync runs report the running sync (PID and start time), start nothing, and exit with status 0. Only `--restart` and `--stop` stop a running sync. A stopped or failed sync is not lost: the next sync skips the files that are already complete.

Follow mode prints a fresh status with an update timestamp every five seconds, including when the saved state is unchanged or no sync is running. While a sync runs, each refresh shows an estimated countdown in minutes and seconds to the next rclone progress report, based on the last report or the sync start time. rclone writes progress every 10 minutes, so several display refreshes can show the same saved progress. When a report is overdue, the watcher shows a waiting message. Ctrl+C ends the watcher.

### Mirror location

`dotfiles.storage.googleDriveMirror` in [`configs/dotfiles.json`](../../dotfiles.json) sets the paths. Both are required absolute paths; see [the schema documentation](../../../docs/dotfiles-configuration.md).

```json
"storage": {
  "googleDriveMirror": {
    "mountPoint": "/mnt/storage",
    "localRoot": "/mnt/storage/GoogleDrive"
  }
}
```

`localRoot` is the local folder that matches the root of `gdrive:`. It must be below `mountPoint`. The script reads the file with `jq`, not with the Node configuration CLI, because the cronjob has no Node on its `PATH`. A missing file, a missing value, or a `localRoot` outside `mountPoint` stops every action except `--help` with an error.

### Sync one folder or file

[`gdrive-pull`](../../../bin/gdrive-pull) syncs one folder or file down, in the foreground. Afterwards the local folder matches Google Drive: new and changed files are downloaded, and local files that are not on Google Drive are deleted. Nothing is uploaded. It is the same as `gdrive-sync --pull`.

| Where you are | Command | Synced folder |
| --- | --- | --- |
| `/mnt/storage/GoogleDrive/Clients/APS` | `gdrive-pull` | `Clients/APS` |
| `/mnt/storage/GoogleDrive/Clients/APS` | `gdrive-pull Projects` | `Clients/APS/Projects` |
| anywhere outside the mirror | `gdrive-pull Clients/APS` | `Clients/APS` |
| anywhere | `gdrive-pull /mnt/storage/GoogleDrive/Clients/APS` | `Clients/APS` |

Path rules:

* Without a path, the current folder is synced. Outside the mirror, this is an error, and the help is shown.
* When the current folder is in the mirror, a relative path starts there, as in the shell (`..` works). Anywhere else, a relative path starts at the mirror root.
* An absolute path must be in the mirror. The mirror root itself is refused; use `gdrive-sync --start` for the whole drive.
* A file path syncs only that file; the other files in its folder do not change.
* A path that is not on Google Drive is refused, and nothing is deleted. To remove such a file or folder locally, pull its parent folder.
* `--path <path>` is the same as the path argument; use it for names that start with `-`.

`gdrive-pull` with no arguments syncs the current folder and does not show help, unlike the other repository commands. `gdrive-pull --help` shows the help.

Add `--dry-run` to see the changes first: it prints `download  <path>` and `delete    <path>` lines on stdout and changes nothing. In a terminal, a status line shows the transferred data, the speed, the time left, and the number of downloaded and deleted files. It is updated every second. `--verbose` shows every rclone line instead of the status line. Ctrl+C stops the pull; rclone removes its unfinished `.partial` files.

A pull logs every file (rclone `-v`) to `~/.logs/YYYYMMDD-gdrive-sync.log`, and its progress every minute. The start and a summary go to `~/.logs/YYYYMMDD.log` (slug `gdrive/sync`). The pull has its own lock: one pull runs at a time, and `gdrive-sync --status` shows it. A pull does not change the state, the last result, or the progress of the full sync. It can run while the full sync runs; it then warns that both write into the mirror. The next full sync corrects a file that the two changed in between.

### Push one folder or file

[`gdrive-push`](../../../bin/gdrive-push) mirrors a local file or folder upwards through the separate rclone remote `gdrive-push:`. It uses the same path rules as `gdrive-pull`, including the current folder when no path is given. The mirror root and missing local sources are refused. To delete an item remotely, delete it locally and push its existing parent folder. The remote parent of the selected item must already exist; select an existing parent when creating a new nested tree.

```bash
gdrive-push --dry-run --path Clients/APS
gdrive-push --path Clients/APS
gdrive-push --path Clients/APS/offer.pdf
```

The command prints every remote file and folder to `create`, `update`, or `delete`, with paths in JSON quotes to make spaces and punctuation clear. It then asks for confirmation, with no as the default. Updates overwrite remote file contents. Files and folders absent locally are proposed for deletion remotely; an empty local folder proposes deleting its ordinary remote contents. Native Google documents are preserved even when their local representations are missing. A file selection affects only that file. `--dry-run` prints the same full plan without asking or changing anything. There is no `--yes` flag, and application needs an interactive terminal. `--help` is safe without configuration, credentials, or network access. Bash completion uses that help.

The preview is a saved manifest, not an open-ended sync. After confirmation, both sides are listed and checked again, including MD5 content checksums. If either side changed, nothing is applied, and a new preview is required. Application creates folders, uploads files, deletes files, and removes empty folders, in that order, using only the approved paths. Each target is checked again before its operation; each upload also checks its local source. Deletions explicitly use the Google Drive trash. The command preserves native Google documents and any folders needed to contain them. It matches their local export names by the remote object ID and skips those files and matching `.desktop` links. The preview lists each preserved native document and each skipped local file. Local edits to these representations are not uploaded; edit native documents in Google Drive. Selecting a representation directly produces no remote changes. Other `.desktop` files remain ordinary files. The command does not import or convert native Google documents. Duplicate names require a separate review as described below. Symbolic links, shortcuts, missing checksums on ordinary files, control characters in paths, file/folder conflicts, and ambiguous export names stop the push before confirmation. A new top-level folder is supported, including empty folders.

For duplicate file names in the same remote folder, the command lists every copy's Drive ID, size in bytes, MD5 checksum (or `unavailable`), and modification time. Identical checksums or dates never select a copy automatically. Choose which copy to keep, or stop and keep all copies. The command then prints the exact IDs to keep and move to Trash and requires a separate confirmation. It checks the selected objects again, including their parent folder, before acting by ID. Duplicate folders require manual review. Dry runs and non-interactive runs report duplicates and stop without removing anything. Each completed duplicate removal is followed by a fresh push preview and the ordinary push confirmation. Cancelling that later push leaves the separately approved duplicate removal in place.

Duplicate removal uses the authorised `gdrive-push` token from rclone's configuration, refreshed through rclone. The token stays inside the helper process and is never printed or logged. Only the reviewed IDs are passed to the [Drive file update API](https://developers.google.com/workspace/drive/api/guides/delete#move_a_file_to_the_trash), with `trashed` set to `true`; no permanent deletion is used. A failed metadata check or API call stops removal. Earlier approved removals may already have finished if a later operation fails.

A push holds both download locks from preview until completion or cancellation. It therefore excludes full syncs, pulls, and other pushes, including downloads already running. `gdrive-sync --status` shows an active push. To cancel a push, press Ctrl+C in its terminal; `gdrive-sync --stop` stops full downloads only. Preview, operations, and result go to the shared daily logfile `~/.logs/YYYYMMDD.log` with slug `gdrive/push`; `--verbose` shows transport diagnostics after each stage, and `--quiet` disables verbose diagnostics. Temporary private manifests are removed on exit.

Application is not atomic: a failure or cancellation can leave earlier operations completed. Run the command again to review the remaining changes. Avoid changing either side while a push runs. Google Drive does not provide a transaction for the complete plan, so another client can still change an item between the final check and its operation. The locks cover these repository commands only. Scheduled downloads run again afterwards and can overwrite local edits made before a later push.

The workstation's `gdrive-push:` connection has scope `drive`, with a separately authorised token for the same account, root folder, and shared-drive setting as `gdrive:`. The existing download connection keeps scope `drive.readonly`; the download commands never select the write connection. Credentials stay in `~/.config/rclone/rclone.conf`, outside Git. To reproduce this setup, use `rclone config` to create a Drive remote named `gdrive-push`, select the same OAuth app and account as `gdrive`, choose scope `drive`, preserve its root and shared-drive settings, and complete a fresh browser authorisation. Do not copy the read-only token. See [rclone's scope documentation](https://rclone.org/drive/#scopes).

Offline regression checks use real rclone transfers between temporary local folders and mocked CLI confirmation; they never write to Google Drive:

```bash
node --test configs/workspace/storage/tests/gdrive-push-test.mjs configs/workspace/storage/tests/gdrive-duplicates-test.mjs
bash configs/workspace/storage/tests/gdrive-push-cli-test.sh
bash configs/workspace/storage/tests/gdrive-sync-test.sh
```

### Files blocked as malware or spam

When Google returns `cannotDownloadAbusiveFile`, the sync logs a warning with recovery commands and attempts one desktop notification per run. The last completed full run records the block in `gdrive-sync --status`. Use `gdrive-sync --last-errors` for its affected paths; pull errors are in the rclone log. The sync keeps its non-zero exit status and does not mark an incomplete mirror as successful.

For a file whose warning you accept, add its exact path to `dotfiles.storage.googleDriveMirror.acknowledgedAbuseFiles` in [`configs/dotfiles.json`](../../dotfiles.json). Paths start at the mirror root, use `/`, and have no wildcard expansion. Missing or empty means no automatic acknowledgement. The configured compromised-site backup `_CLEANUP/Backup/Glacier/kevinchoosri.tar.gz` is acknowledged for archival download; the flagged WordPress plugins archive is not on the list.

Before a full sync, each listed path is checked to be a file and gets a separate `rclone copyto --drive-acknowledge-abuse` attempt. A pull applies this only to listed files in its selected path, and `--dry-run` applies to both stages. rclone checks whether each copy is needed. The normal sync then runs without blanket acknowledgement. A failed acknowledged attempt keeps the overall result non-zero. Moved, deleted, or directory entries cause a failure; update the list when paths change. The list acknowledges a path, including future content at that path, so review it when replacing an archive.

A flag can indicate a harmful file; its name or archive format does not establish that it is safe. Downloading a compromised-site backup does not make it safe to extract, serve, or execute. For a one-off attempt without a configuration entry, retry only that file:

```bash
gdrive-pull --path 'folder/trusted-backup.zip' --drive-acknowledge-abuse
```

To allow flagged downloads for one full sync, run `gdrive-sync --restart --drive-acknowledge-abuse`. The option also works with `--start` and `--run`, and reaches the background process. It does not change the rclone configuration or the persistent per-file list. Scheduled runs acknowledge only the configured files. [rclone documents this option](https://rclone.org/drive/#drive-acknowledge-abuse) as acknowledgement of the download risk. Google can still refuse access, for example because of ownership or permission restrictions. Acknowledgement does not scan, repair, or establish the safety of a file.

Offline regression checks: `bash configs/workspace/storage/tests/gdrive-sync-test.sh` (from the repository root). They use a mocked transport and notification command, with no Drive access or downloads.

### Compare the local copy

`--check` and `--diff` run `rclone check` with Google Drive as the source and the local folder as the destination. They scan both sides without changing their files. The target drive must be mounted and the local folder must exist. A comparison can take time, including reading local files to calculate checksums. If a sync is running, the command warns that files can change during the comparison.

| Marker | Meaning |
| --- | --- |
| `=` | Matching under rclone's size and available checksum checks. |
| `+` | Only on Google Drive; missing locally. |
| `-` | Only locally; missing on Google Drive. |
| `*` | Present on both sides, but different. |
| `!` | Could not read or check the file. |

Both commands show counts for all markers. `--diff` also lists paths with `+`, `-`, `*`, or `!`. Files without a common checksum have limited content verification. Duplicate names and Google document exports can also limit verification; review rclone's diagnostics. The comparison shows the current differences. Determining which side changed or deleted a file requires a saved baseline from an earlier comparison.

The commands return exit status 0 when rclone finds a match and a non-zero status for differences, unavailable prerequisites, or errors. A failed comparison can produce a partial report. Reports go to stdout, and diagnostics go to stderr.

### Schedule

The cron profile [`cron.yaml`](cron.yaml) runs `gdrive-sync.sh --run` every six hours and five minutes after boot. The main Dotbot profile includes it (see [`includes.yaml`](../../dotbot/includes.yaml)). To install only these two cron entries, run this from the repository root:

```bash
dotbot --base-directory "$PWD" --config-file configs/workspace/storage/cron.yaml
```

Before each sync and pull, the script checks that the configured `mountPoint` (`/mnt/storage`) is mounted as `ext4` and responds, and that the target folder is on that mount. A missing drive never fills the empty folder below the mount point; the sync fails with an error. When rclone or the remote is missing, or Google Drive cannot be reached, the sync is skipped with a warning, and the next run tries again.

### Logs

| Logfile | Content |
| --- | --- |
| `~/.logs/YYYYMMDD-gdrive-sync.log` | All rclone output: errors, notices (for example duplicate names or files that cannot be exported), and a progress line every 10 minutes. |
| `~/.logs/YYYYMMDD.log` (slug `gdrive/sync`) | Start, end, and a summary with the number of errors and notices and the first 20 of them. |

Until one sync has finished with rclone exit status 0, every sync logs each file (rclone `-v`), so that the first sync can be checked file by file. Later syncs log only notices, errors, and progress. Add `--verbose` to log each file again and to show the rclone output in the terminal. To find unusual events in a log, search for `ERROR` and `NOTICE`:

```bash
grep -E 'ERROR|NOTICE' ~/.logs/*-gdrive-sync.log | grep -v ' ETA '
```

`gdrive-sync --last-errors` reads the daily rclone logs within the start and end times saved for the last completed sync. It includes errors, warnings, and notices, excludes progress reports, and counts identical messages together, including repeated retry attempts. It supports runs across midnight and retained `.log.gz` files. It also works with state saved before these report commands were added. If a required logfile is missing or unreadable, it reports incomplete diagnostics and exits with a non-zero status. It shows the last completed run while a new sync is running.

## Cryptomator vault

On Anansi, Cryptomator unlocks the vault `protected` at login and mounts it with FUSE at `~/.local/share/Cryptomator/mnt/protected`. The encrypted vault folder is `~/.protected/protected/`. `protected/` in this repository is a Git-ignored link to the mount, so the protected Dotbot links (`~/.ssh`, `~/.gnupg`, `~/.env`, and others) point into the vault. Run `system-checkup --check 30-private-vault` to check the mount. For the Raspberry Pi encrypted replicas and their manual unlock and refresh procedures, see [Raspberry Pi maintenance](../../devices/raspberry-pi.md#protected-vault). The vault cannot hold sockets or hard links: keep sockets in `${XDG_RUNTIME_DIR}`, for example the SSH `ControlPath`.

The FUSE adapter of Cryptomator creates every new folder in the vault with the umask of the Cryptomator process, and ignores the mode that the program asks for. The GNOME session umask is `0002`, so new folders get `775`. SSH and GnuPG warn about, or refuse, folders that the group can write to. Both launchers therefore start Cryptomator with umask `077`:

| File | Dotbot link | Purpose |
| --- | --- | --- |
| [`cryptomator-autostart.desktop`](cryptomator-autostart.desktop) | `~/.config/autostart/Cryptomator.desktop` | Starts Cryptomator at login. |
| [`org.cryptomator.Cryptomator.desktop`](org.cryptomator.Cryptomator.desktop) | `~/.local/share/applications/org.cryptomator.Cryptomator.desktop` | Replaces the packaged launcher in the app menu and for `.cryptomator` files. |

A new umask takes effect only after you quit Cryptomator from its tray icon and start it again.

Do not change the autostart option in the Cryptomator settings. Cryptomator wrote the original autostart file itself. When you turn the option off, it deletes the link; when you turn it on, it can write its own `Exec=cryptomator` line through the link into this repository.

When a Cryptomator package update changes `/usr/share/applications/org.cryptomator.Cryptomator.desktop`, copy the changes into the repository file and keep the `Exec` line.

### SSH known hosts

`~/.ssh` is in the vault, but `known_hosts` must be outside it. OpenSSH opens the file in read and append mode to save a new host key, and the vault rejects that mode with `Input/output error`. SSH then asks to confirm the same host key at each connection. `ssh-keygen -R` also fails in the vault, because it makes its backup with a hard link.

The `Host *` block in `~/.ssh/config` therefore sets the location:

```sshconfig
UserKnownHostsFile ~/.local/state/ssh/known_hosts
```

On a new installation, create the folder before the first connection with `mkdir -p -m 700 ~/.local/state/ssh`. To remove a host key, name the file: `ssh-keygen -f ~/.local/state/ssh/known_hosts -R <host>`. A `known_hosts` file that remains in `~/.ssh` is not used.

## Vault backup

[`vault-backup.sh`](vault-backup.sh) backs up the **encrypted** vault folder `~/.protected/protected/`, never the decrypted mount, and refuses to read from a FUSE mount. It works the same whether the vault is locked or unlocked:

1. It mirrors the vault folder into `~/.local/state/vault-backup/staging/` with `rsync`. A second pass must find no change; if the vault changes during the copy, the script tries again, up to three times.
2. It archives the mirror as `vault-YYYY-MM-DD.tar`. The archive keeps the file modes.
3. It copies the archive to each destination and verifies the copy: `cmp` for the mounted folders, and a hash comparison (`rclone check`) for Dropbox. Only a verified copy counts. A mounted folder gets a copy only when its mount point is mounted with the expected file system type and responds, so a missing mount never fills the empty folder below it.
4. It removes old archives at that destination. It keeps all archives from the last seven days including today, Sunday archives from the last 28 days including today, and archives dated the first of the month from the current calendar month and the previous five months. These windows overlap. It also keeps the newest ordinary archive as a recovery safeguard after a long backup outage. Dates come from file names. Invalid dates, future dates, and unrecognised names are preserved for manual review.

| Destination | Location |
| --- | --- |
| `storage` | `/mnt/storage/Backup/Vault/` (the external Storage drive, `ext4`) |
| `gdrive` | `~/GoogleDrive/pkollitsch/Backup/Vault/` (the google-drive-ocamlfuse mount of the account `pkollitsch`) |
| `dropbox` | rclone remote `vault-dropbox:Backup/Vault` |

The `gdrive` check compares with the file through the mount. google-drive-ocamlfuse keeps a local cache, so this check does not prove that Google Drive stored the file. Only a restore test from Google Drive proves that.

`vault-backup.timer` runs the script 10 minutes after login and every 6 hours. The first run of a day creates the archive; later runs only retry the destinations that do not have it yet, with the same archive. Runs never overlap. A destination that fails produces a desktop notification and an entry in `~/.logs/YYYYMMDD.log` (slug `vault/backup`). A remote that is not set up yet is skipped with a warning. `system-checkup --check 31-vault-backup` fails when a destination has no verified archive from the last two days. Run `vault-backup.sh --status` to show the last verified archive of each destination.

### Keep a specific backup

Add `_keep` before `.tar` to keep an archive permanently, for example `vault-2026-12-14_keep.tar`. Rename the copy at each destination you want to protect. Protection applies to that destination only. Remove `_keep` to return the archive to normal retention. The backup job preserves protected copies, including with `--force`.

Offline retention and deletion checks use temporary folders and a mocked remote. Run `bash configs/workspace/storage/tests/vault-backup-test.sh` from the repository root.

### Set up the destinations

Run these steps once, in your own terminal. rclone stores the Dropbox sign-in token in `~/.config/rclone/rclone.conf`, outside the vault, so that backups also work while the vault is locked.

1. Install rclone: `sudo apt install rclone`.
2. Run `rclone config`, and add a remote with the name `vault-dropbox` and the storage type `dropbox`. Keep the default app, and sign in to Dropbox in the browser.
3. Mount Google Drive with `gdrive-mount --label pkollitsch` (see [Google Drive mounts](#google-drive-mounts)).
4. Run `~/.dotfiles/configs/workspace/storage/vault-backup.sh --verbose`, and check that all three destinations are verified.

### Restore

1. Get an archive: copy it from `/mnt/storage/Backup/Vault/` or `~/GoogleDrive/pkollitsch/Backup/Vault/`, download it from Google Drive in the browser, or download it with `rclone copy vault-dropbox:Backup/Vault/vault-YYYY-MM-DD.tar ./`.
2. Unpack it into a new, empty folder: `tar -xf vault-YYYY-MM-DD.tar -C <folder>`.
3. In Cryptomator, add the existing vault from `<folder>/vault.cryptomator`, and unlock it with the vault password or the recovery key. Both are in Enpass, outside the vault and the GNOME keyring.

## HAL 2025 backup

[`hal2025-backup.sh`](hal2025-backup.sh) copies the service data of [HAL 2025](../../devices/hal2025.md) to the Storage drive. It runs on Anansi and reads over SSH, so the Raspberry Pi needs no access to Anansi. Each day gets one folder, `/mnt/storage/Backup/Docker/HAL2025/daily/YYYY-MM-DD/`:

| File | Content |
| --- | --- |
| `services.tar.gz` | The folders of Uptime Kuma and OwnTracks. Both services stop for some seconds, so that the copy is consistent. |
| `paperless-*.zip` | The newest [recovery bundle](../../../containers/hal2025/paperless/README.md#create-a-backup) that Paperless made itself, at most 24 hours old. |

The script tests both files before it publishes the folder. The files contain private documents and credentials, so only the owner can read them.

It keeps the newest 14 backups, and the newest six from the first day of a month. Other folders in that location are not changed. It does not delete Paperless bundles on the Raspberry Pi.

`hal2025-backup.timer` runs the script 15 minutes after login and every three hours. The first successful run of a day makes the backup. If the Raspberry Pi is off, or the vault with the SSH key is locked, the next run tries again. `system-checkup --check 32-hal2025-backup` fails when the newest backup is more than two days old.

To restore Uptime Kuma or OwnTracks, stop its stack on the Raspberry Pi, unpack its folder from `services.tar.gz` into `containers/hal2025/`, and start the stack. For Paperless, follow [Recover from a backup](../../../containers/hal2025/paperless/README.md#recover-from-a-backup).

Run the offline test with `bash configs/workspace/storage/tests/hal2025-backup-test.sh` from the repository root.

## Paperless consumption directory

Anansi mounts HAL2025's Paperless inbox over the local network at `/mnt/storage/Paperless/consume`. The existing `~/Downloads/Paperless` symbolic link points to that location.

See the [Paperless consumption mount guide](paperless-nfs.md) for server and client setup, verification, troubleshooting, and the legacy reverse-mount conflict. The tracked [mount](mnt-storage-Paperless-consume.mount) and [automount](mnt-storage-Paperless-consume.automount) units are installed as system services on Anansi.

## Network share

Samba (SMB) shares the external Storage drive `/mnt/storage` of anansi as `storage`. Linux, Android, Windows, and macOS devices can use it. The definition is [`samba-storage.conf`](samba-storage.conf):

* Only the user `patrick` can connect, with the Samba password. Guests cannot connect.
* Only the local host, the LAN (`192.168.1.0/24`), and the Tailnet (`100.64.0.0/10` and `fd7a:115c:a1e0::/48`) can connect. Samba refuses all other addresses, for example Docker networks.
* When the drive is not mounted, Samba refuses the connection. `/mnt/storage` has the `fstab` option `nofail`, so without the drive it is an empty folder on the system disk.

This share replaces the NFS export of the i3 setup, which only Linux devices could use.

### Set up the share

Run this once, in your own terminal, as your normal user. The script uses `sudo` where it needs it:

```bash
~/.dotfiles/configs/workspace/storage/samba-storage.sh --apply
```

[`samba-storage.sh`](samba-storage.sh) installs the `samba` package, copies the share file to `/etc/samba/storage.conf`, and adds the line `include = /etc/samba/storage.conf` at the end of `/etc/samba/smb.conf`. It checks the configuration with `testparm`, and asks for the Samba password of `patrick` when there is none. Then it enables and reloads `smbd`. Each step is skipped when it is already done. To change the share, edit `samba-storage.conf` and run the script again. Use `--dry-run` to show the commands without a change.

The include line must stay the last line of `smb.conf`, because Samba reads the included `[storage]` section in place. When ufw is enabled, the script shows the commands that allow Samba from the LAN and the Tailnet.

To change the Samba password later, run `sudo smbpasswd patrick`.

### Connect

| Device | Address |
| --- | --- |
| GNOME Files | **Other Locations**: `smb://anansi.local/storage` (LAN) or `smb://anansi.trout-tortoise.ts.net/storage` (Tailnet). Samba announces itself through Avahi, so anansi also shows under **Networks**. |
| Android | An SMB client app, for example VLC or Kodi to play videos, or a file manager such as Material Files. Server `anansi.trout-tortoise.ts.net` (with Tailscale on) or `192.168.1.201`, share `storage`, user `patrick`. |
| Windows | `\\anansi.trout-tortoise.ts.net\storage` or `\\192.168.1.201\storage` |

Android cannot save downloads directly to the share. Download to the phone first, then move the files to the share with the file manager.
