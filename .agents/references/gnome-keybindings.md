# GNOME keyboard shortcuts

The workstation uses GNOME on Wayland. The current example is the VS Code project picker in `configs/workspace/rofi/workspaces.py`, registered by `configs/dotbot/config.yaml`.

## Existing workspace picker

Ctrl+Shift+W is registered as `<Primary><Shift>w` at `/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/dotfiles-vscode-workspaces/`. The `--install-shortcut` option adds the path to GNOME's custom-keybindings list and sets its name, command, and binding. It preserves other entries and checks for a conflicting custom shortcut.

The picker uses Rofi through the X11 compatibility layer with `-normal-window`, `-steal-focus`, and `-click-to-exit`. Its theme is in `configs/workspace/rofi/`. A selection opens VS Code with `--new-window`.

Ctrl+Shift+Alt+B opens the Chrome profile picker in `configs/workspace/rofi/browsers.py`. It lists existing local Chrome profiles and opens the selected profile in a new window on the current workspace. Dotbot registers the shortcut.

Ctrl+Shift+Alt+T opens the Clockify form through `configs/workspace/argos/clockify.r.30s+.sh --open-form`. Dotbot registers it with `configs/workspace/argos/install_shortcut.py`.

## Inspect and verify

List registered custom shortcuts:

```bash
gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings
```

Inspect each path in that list using the relocatable schema:

```bash
gsettings list-recursively org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/dotfiles-vscode-workspaces/
```

Before assigning a combination, inspect existing custom entries and GNOME's built-in shortcut schemas, including `org.gnome.desktop.wm.keybindings`, `org.gnome.shell.keybindings`, and `org.gnome.settings-daemon.plugins.media-keys`. Check for equivalent modifier order and names. The picker checks custom entries only, so this does not establish that a combination is free in every schema or application.

Run the registration command twice and confirm that the custom-keybindings list contains the path once. Verify the command and binding, then press the shortcut in a GNOME session. For a picker, check arrow keys, Escape, outside-click dismissal, selection, and the resulting application window. A successful `gsettings` command alone does not prove that GNOME can activate the shortcut or that the launched menu receives focus.
