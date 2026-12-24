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

Each file gets a desktop notification containing its name and destination, or an error. Success notifications offer **Open folder** when `xdg-open` is available. The listener runs in the background for up to 30 seconds. Use `--no-notify` for unattended use. The command needs Bash, GNU `coreutils`, the terminal UI libraries, and `notify-send`.

## File manager installation

Run `dotfiles` to create the links for the CLI and for [GNOME Files](../../configs/workspace/nautilus/README.md). Nautilus exposes the link through **Scripts → Send to accounting**. The command reads `NAUTILUS_SCRIPT_SELECTED_URIS` when there are no explicit files. This variable encodes newlines, so a crafted file or folder name cannot add another path to the selection. If this variable is empty, the command reads `NAUTILUS_SCRIPT_SELECTED_FILE_PATHS`, which cannot represent names containing newlines. Explicit paths, including relative paths, remain separate arguments. Nautilus scripts operate on local selections.

## Validation

Run `bash tools/accounting/tests.sh` for isolated fixture tests, `shellcheck tools/accounting/send-to-accounting tools/accounting/tests.sh`, and `npm run check`. Tests create and remove a temporary root, never the real accounting folder. To check the desktop notification, use `--root` with a temporary folder and a fixture file, then remove that folder after inspecting the notification.
