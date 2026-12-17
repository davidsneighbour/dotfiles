# Desktop pickers

GNOME on Wayland launches these Rofi pickers through X11 compatibility. Dotbot registers their shortcuts.

## Project picker

Press Ctrl+Shift+W to choose a project from `~/github.com/<owner>/` or `~/gitlab.com/<owner>/`. A selection opens its first alphabetically sorted `.code-workspace` file, or its project folder, in a new VS Code window.

The last 20 distinct selections appear first, most recent first. The remaining projects follow in alphabetical order. Selecting a project again moves it to the top. Cancelled selections and failed VS Code launches do not change the history. History starts with the first selection after this feature is installed.

History is stored in `$XDG_STATE_HOME/dotfiles/workspaces-recent.json`, or `~/.local/state/dotfiles/workspaces-recent.json` when `XDG_STATE_HOME` is unset or empty. Delete this file to reset the order. Missing projects are omitted from the menu. Unreadable or invalid history produces a warning and falls back to alphabetical order; a write failure produces a warning without preventing VS Code from opening. The history length is set by `RECENT_LIMIT` in `workspaces.py`.

Run the history regression tests without opening a desktop window:

```bash
python3 -m unittest discover -s configs/workspace/rofi -p 'test_*.py'
```

## Browser picker

Press Ctrl+Shift+Alt+B to choose an existing Chrome profile and open it in a new window on the current workspace. The picker sorts profiles by the number at the start of their name, for example `1. Work`. Profiles without a number come last, in Chrome's own order. The test command in the workspace section also tests this order. The first ten profiles have number key shortcuts.

Both pickers use `theme.rasi`. Register their shortcuts with `workspaces.py --install-shortcut` and `browsers.py --install-shortcut`.
