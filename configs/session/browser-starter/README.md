# Browser starter

> [!IMPORTANT]
> This describes the old i3 browser starter. The GNOME shortcut uses `configs/workspace/rofi/browsers.py` and reads the Chrome profiles on the current workstation.

`Ctrl+Shift+Alt+B` opens a Rofi menu with one row for each Chrome profile. Press `1` to `9` or `0` to start row 1 to 10 at once, or select a row with the arrow keys, by typing part of its name, or with the mouse, and press `Enter`. The profile opens in a new Chrome window on its own, new i3 workspace, with the profile icon as the workspace icon. `Ctrl+Shift+Alt+B` again, `Escape`, or 15 seconds without input closes the menu.

## Files

| Path | Purpose |
| --- | --- |
| `browser-starter.toml` | Configuration: the profile rows. |
| `browser-starter.ts` | Controller. Reads the configuration, shows the Rofi menu, and starts Chrome on a new workspace. Run `browser-starter.ts --help` for the commands. |
| `tests/browser-starter.test.ts` | Tests for configuration checks, menu rows, Rofi arguments, and the launch command (`npm run test:browser-starter`). |

## Chrome profiles

The rows use the existing Chrome profiles in `~/.config/google-chrome`. A row runs `google-chrome-stable --profile-directory=<directory>`, so logins, sync, extensions, and history stay in the profile, and all profiles share one Chrome process. When Chrome already runs, it opens a new window of that profile.

`directory` is the profile folder name, for example `Default` or `Profile 3`, not the name that Chrome shows. Chrome never renames these folders. To see the folders and their names:

```bash
configs/session/browser-starter/browser-starter.ts --list-profiles
```

The menu shows the Chrome name of each profile after its label, when the two are different.

If a configured folder does not exist, Chrome creates a new, empty profile with that folder name on the first start. `--check` and the log show a warning for each such folder.

## Configuration

Edit `browser-starter.toml`, then check it:

```bash
configs/session/browser-starter/browser-starter.ts --check
```

`--check` validates the file and prints the menu rows (Pango markup). Unknown keys are errors.

Each `[[profiles]]` entry has these keys:

| Key | Required | Value |
| --- | --- | --- |
| `label` | yes | Row text, 1 to 24 characters. |
| `directory` | yes | Chrome profile folder name. |
| `icon` | yes | One icon character, written as an escape such as `""`. It is also the icon of the new workspace. |
| `font` | no | `lucide` (default), `nerd`, or `brands`. |
| `colour` | no | Icon colour in the menu: `#RRGGBB`, or a name from `configs/session/polybar/configs/01-colours.ini` such as `cyan`. Default: `foreground`. |

Lucide code points are in `~/.fonts/System/lucide/codepoints.json`. For example, `"user": 57759` is `` (57759 in hexadecimal is E19F).

The rows are in the order of the file. Only the first 10 rows have a number key.

## How it works

1. `browser-starter.ts --menu` reads the configuration, the colours from `configs/session/polybar/configs/01-colours.ini`, and the profile names from Chrome's `Local State` file.
2. It starts `rofi -dmenu` with the shared configuration `configs/session/rofi/config.rasi`, so the menu has the same theme, header image, centred position, and 15-second timeout as the other Rofi menus. The arguments bind `kb-select-1` to `kb-select-10` to the keys `1` to `9` and `0`, which select and accept that row. They also add `Control+Alt+B` to the cancel keys: Rofi reads `Shift+b` as `B`, so this matches `Ctrl+Shift+Alt+B`. While the menu is open, Rofi holds the keyboard, so i3 does not see the key and does not start a second menu.
3. For the selected row, it runs `configs/session/i3/workspaces/workspaces.py launch-command --icon <icon> -- google-chrome-stable --profile-directory=<directory>`. That creates the next dynamic workspace (10 or higher) with the profile icon, switches to it, and starts Chrome there.

The new Chrome window opens on the workspace that has focus when the window appears. If you change the workspace before that, the window opens there, and i3 removes the empty new workspace when you leave it.

`--launch <directory>` does step 3 without the menu. `--browser <label>` selects an exact, case-sensitive configured label instead. Unknown or duplicate labels are errors. Both commands accept `--url <http-or-https-url>` as one argument; no shell interprets the URL. The menu and shortcut are unchanged.

For example, open the Posterboy Testing profile by its stable label:

```bash
~/.dotfiles/configs/session/browser-starter/browser-starter.ts --browser Poster --url 'https://example.com/'
```

Posthaste can use this script as its optional browser launcher with `--browser "{browser}" --url "{url}"`.

## Logs and errors

Each run with `--menu` or `--launch` logs its steps to the shared daily logfile `~/.logs/YYYYMMDD.log` (slug `browser-starter`). Configuration errors and failed starts also show a desktop notification, because the key binding has no terminal.

## Validation

```bash
configs/session/browser-starter/browser-starter.ts --check
npm run test:browser-starter
i3 -C -c configs/session/i3/config
```

To test the menu without a real Chrome window, put a fake `google-chrome-stable` first on `PATH` before you run `--menu`. The new workspace is still created.
