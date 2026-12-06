# Send to accounting

`send-to-accounting` copies selected local regular files to `/home/patrick/GoogleDrive/pkollitsch/Drive/Accounting/Accountant Share/YYYY/MM-EnglishMonth`. It reads the local execution date once, with English month names regardless of the desktop language, and creates missing year/month directories. It retains originals and refuses existing target names, including symlinks. It rejects source symlinks, directories, and remote addresses. Copies preserve contents, but do not preserve source metadata. Failed copies remove their incomplete destination; concurrent copies cannot overwrite each other. An interrupted process can leave an incomplete file if it receives SIGKILL or the system loses power; inspect that file before removing or renaming it.

## Usage

```bash
~/.local/bin/send-to-accounting --file '/path/to/receipt with spaces.pdf'
~/.local/bin/send-to-accounting --file /path/one.pdf --file /path/two.pdf
ACCOUNTING_ROOT=/tmp/accounting ~/.local/bin/send-to-accounting --no-notify -- /tmp/receipt.pdf
~/.local/bin/send-to-accounting --root /tmp/accounting --verbose --file /tmp/receipt.pdf
```

`--root` overrides `ACCOUNTING_ROOT`; both require an absolute path. `--help` is safe and has no side effects. With no arguments or Nautilus selection, the command shows help. `--quiet` overrides `--verbose` and `DNB_VERBOSE=1`; it does not hide errors or disable desktop notifications. Successful target paths go to stdout. Diagnostics go to stderr and to the shared daily logfile `~/.logs/YYYYMMDD.log` with the slug `accounting`. Exit codes are 0 for success/help, 1 for copy or synchronous notification failure, and 2 for invalid arguments. A batch continues after an individual file fails.

Each file gets a dunst notification containing its name and complete destination path, or an error notification. With `dunstify`, server action support, and `xdg-open`, success notifications offer **Open folder**. The action listener runs in the background for up to 30 seconds; notification or folder-opening failures in that listener are logged asynchronously and cannot change the completed copy's exit status. Notifications expire after 12 seconds unless dunst overrides that timeout. Use dunst's action menu to select **Open folder**. `--no-notify` supports unattended tests. Dependencies are Bash, GNU `coreutils`, the repository's terminal UI libraries, and `notify-send` (`libnotify-bin`); folder actions also use `dunstify` (supplied with dunst) and `xdg-open`. The installed `notify-send` reports actions as unsupported despite dunst advertising them, so actions use dunst’s own client. Without it, notifications use `notify-send` without an action.

## File manager installation

The locutus Dotbot profile links this single executable to `~/.local/bin/send-to-accounting` and `~/.local/share/nautilus/scripts/Send to accounting`. The entries refuse to replace existing files or different symlinks. Apply them with `dotfiles host-locutus` during normal setup; that profile also runs other host setup tasks. The links were installed individually for the initial setup to avoid running unrelated tasks.

Thunar's existing managed `configs/session/thunar/uca.xml` adds **Send to accounting**, using `-- %F` to pass multiple selected paths safely. It does not replace the other actions. If Thunar is running, close all Thunar windows and reopen it if the new action does not appear. Do not replace an unmanaged `~/.config/Thunar` directory with the repository folder; merge the action into its `uca.xml` instead.

Nautilus exposes the link through **Scripts → Send to accounting**. The command reads `NAUTILUS_SCRIPT_SELECTED_FILE_PATHS` when there are no explicit files. Nautilus's newline-separated interface cannot represent filenames containing newlines; use CLI arguments or Thunar for those names. Explicit paths, including relative paths, remain separate arguments. Nautilus scripts operate on local selections.

## Validation

Run `bash tools/accounting/tests.sh` for isolated fixture tests, `shellcheck tools/accounting/send-to-accounting tools/accounting/tests.sh`, and `npm run check`. Tests create and remove a temporary root, never the real accounting folder. To check the desktop notification, use `--root` with a temporary folder and a fixture file, then remove that folder after inspecting the notification.
