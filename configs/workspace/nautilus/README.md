# GNOME Files scripts

GNOME Files (Nautilus) shows each executable file in `~/.local/share/nautilus/scripts/` in the **Scripts** submenu of the context menu. The filename is the menu label. The submenu appears only when the folder contains at least one script.

| Menu entry | Source | Action |
| --- | --- | --- |
| **Open terminal here** | [`open-terminal-here`](open-terminal-here) | Opens the default terminal in the selected folder, or in the parent folder of the selected file. |
| **Path from root** | [`path-from-root`](path-from-root) | Copies the absolute path of each selected item to the clipboard. |
| **Send to accounting** | [`send-to-accounting`](../../../tools/accounting/README.md) | Copies the selected files to the accounting folder of the current month. It refuses folders. |
| **Send to reMarkable** | [`send-to-remarkable`](../../../tools/remarkable/README.md#copy-files-from-the-file-manager) | Copies the selected files to the local sync folder of the tablet. It does not start a sync. |

The main [Dotbot profile](../../dotbot/README.md) links the scripts. Run `dotfiles` to apply changes. Other applications, such as Claude, can add their own files to the same folder; Dotbot does not change them.

## Open terminal here

The script starts the terminal with `xdg-terminal-exec`, so it uses the default terminal of the desktop. If more than one item is selected, only the first item counts. If nothing is selected, the script uses the displayed folder. Remote locations without a local path cause an error notification.

You can also run it from the command line.

```bash
configs/workspace/nautilus/open-terminal-here --path ~/Downloads
```

## Path from root

The script copies the full path, for example `/home/patrick/Downloads/file.pdf`, with `wl-copy` from the `wl-clipboard` package. If more than one item is selected, each path is on its own line. If nothing is selected, the script copies the path of the displayed folder. It does not resolve symbolic links or add a final newline. Remote locations without a local path cause an error notification. Names that contain control characters, such as a newline, are also refused, because a paste into a terminal could run them as a command.

You can also run it from the command line.

```bash
configs/workspace/nautilus/path-from-root --path ~/Downloads
```

## Add a script

1. Add an executable script to this folder, or use an existing tool.
2. Add a link to `~/.local/share/nautilus/scripts/` in [`config.yaml`](../../dotbot/config.yaml). Use the menu label as the filename.
3. Run `dotfiles`.

GNOME Files supplies the selection in `NAUTILUS_SCRIPT_SELECTED_FILE_PATHS`, with one path on each line.

## Validation

Run the tests after a change. They use replacements for `xdg-terminal-exec` and `wl-copy`, so they do not open a terminal or change the clipboard.

```bash
bash configs/workspace/nautilus/test-open-terminal-here.sh
bash configs/workspace/nautilus/test-path-from-root.sh
```
