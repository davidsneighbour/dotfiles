# GNOME Files bookmarks

GNOME Files uses `$XDG_CONFIG_HOME/gtk-3.0/bookmarks`, which defaults to `~/.config/gtk-3.0/bookmarks`. Keep this as a regular file so desktop applications can replace it when saving changes.

The main `dotfiles` profile runs `sync-bookmarks.py --apply`. Existing local contents take precedence, including an empty file. The script removes identical duplicate bookmarks, updates the managed `Accounting` bookmark, converts an existing symlink to a regular file, and copies the resulting contents into this directory's `bookmarks` file. If the local file is missing, it restores the repository copy and updates `Accounting`. An unreadable file or a dangling symlink causes an explicit error. Copies use atomic replacement, and concurrent script runs share a lock.

Add, remove, and reorder bookmarks in Files. Run `dotfiles` to refresh the repository copy, then review the Git diff. The copy updates when this profile runs. Changes made between runs stay in the local file until the next run.

The `Accounting` bookmark points to `~/GoogleDrive/pkollitsch/Drive/Accounting/Accountant Share/YYYY/MM-LONGMONTHNAME`, using the local date and English month names. For example, December 2026 uses `2026/12-December`. Each run updates the bookmark in its existing position, removes duplicate entries labelled `Accounting`, or appends it if missing. Run `dotfiles` when you need to move to the next month. The bookmark is written even when the mount or folder is unavailable, and becomes usable when the folder is available.

To copy bookmarks without applying other workstation settings, run this from the repository root.

```bash
bashrc/helpers/dnb-log --slug desktop/bookmarks --run -- /usr/bin/python3 configs/workspace/gtk-3.0/sync-bookmarks.py --apply
```

The profile records each run and any copy operations in the shared daily logfile, `~/.logs/YYYYMMDD.log`, with the slug `desktop/bookmarks`.

## Duplicate vault bookmarks

Turn off the quick access option in the Cryptomator settings, because this file already contains a permanent bookmark for the vault mount. With the option on, Cryptomator appends its own bookmark at each unlock without checking for an existing one, and removes all identical lines when it locks the vault. If the session ends without a clean lock, the added line stays, so the list grows with each login. After a clean lock, the permanent bookmark is also gone.

`sync-bookmarks.py` keeps the first of each set of identical lines. This cleans up existing duplicates, but does not stop Cryptomator from adding new ones.

## Previous resets

On 22 December 2026, the local bookmarks file was a regular file containing a GitHub bookmark that was absent from the repository copy. The old Dotbot configuration used `force` and `relink` to replace this file with a symlink to the repository copy. An isolated test with the installed Dotbot reproduced the loss of the extra bookmark. The application that replaced the earlier symlink has not been identified.

Run the regression checks with `python3 configs/workspace/gtk-3.0/test-sync-bookmarks.py`.
