# Argos plugins

[Argos](https://github.com/p-e-w/argos) is a GNOME Shell extension that shows the output of executable scripts in the top bar. Argos runs each executable file in `~/.config/argos/` and reads the panel button and its menu from stdout. The filename sets the position and the interval: `NAME.POSITION.INTERVAL[+].EXTENSION`. A `+` after the interval also runs the plugin each time the menu opens.

## Installation

1. Install the extension with [`configs/installs/50-argos.sh`](../../installs/DOCUMENTATION.md#50-argossh). It checks out a reviewed Argos commit and links it into `~/.local/share/gnome-shell/extensions/`.
2. Run `dotfiles` to link the plugins into `~/.config/argos/` (see [`configs/dotbot/config.yaml`](../../dotbot/config.yaml)).
3. On Wayland, log out and in again, then run `gnome-extensions enable argos@pew.worldwidemann.com`.
4. For the Clockify part of the work menu, clone [`davidsneighbour/time`](https://github.com/davidsneighbour/time) next to this repository, and run `npm install` and `npm run build` there.

If Argos starts before `~/.config/argos/` exists, it creates the folder with an example `argos.sh`. Delete that file; Argos removes its button automatically.

## Work menu

`clockify.r.30s+.sh` replaces the retired `polybar` Clockify module. It provides the shared work menu on the right side of the top bar, with the [Lucide](../../fonts/System/README.md) `sparkles` icon (`U+E412`). Its filename stays the same so existing Argos links continue to work. The icon colour still shows the local [Clockify tool](https://github.com/davidsneighbour/time) state. The tool lives in the sibling repository `../time` (on Anansi, `/home/patrick/github.com/davidsneighbour/time`); this repository contains only the menu.

### Clockify

| Colour | State | Meaning |
| --- | --- | --- |
| Green | `healthy` | No timer is running, by the local tracking state. |
| Red | `running` | A timer is running, by the local tracking state. |
| Yellow | `nudge` | No timer is running, and active desktop time exceeded the nudge threshold. |
| Purple | `error` | Missing token, missing Node.js, or another local problem. The menu shows the reason. |

A click on the icon opens a flat menu with two bold, non-interactive headings:

* **Clockify** contains the current status, **Track time** (the local form), and **Open Clockify website** (`https://app.clockify.me/tracker`).
* **Tasks** contains **Open Tasks**, which starts the local app if needed and opens it in the default browser.

The last item, `clockify.r.30s+.sh` in smaller text, comes from Argos itself. Argos adds it to every plugin menu, and a plugin cannot hide it. A click opens the script in the default application for shell scripts; it does not run the script.

Argos cannot run an action from the panel button itself or tell a left click from a right click: a click always opens the menu. That is why both actions are menu items.

### Status and reminder

The plugin runs `dnb-clockify status --json --remind` every 30 seconds and each time the menu opens. The status reads only the local tracking state and sends no Clockify API requests; see [API rate limits](https://github.com/davidsneighbour/time#api-rate-limits).

`--remind` sends a desktop notification at the full hour when no timer is running, the latest entry ended at least one hour ago, and no entry was changed through the local tool in the past hour. It repeats at the next full hours while these conditions hold. The reminder sends at most once per hour and only during the first minute of the hour. A click on the notification opens the form. The click works for one hour; after that, the notification stays in the message list but does nothing. Argos starts the next interval only after a run ends, so a 60-second interval drifts and can miss that minute; 30 seconds cannot.

### Form and refresh

**Track time** runs the plugin with `--open-form` in the background. The form command waits until the form is submitted, and then Argos runs the plugin again, so the icon changes immediately. If the form window is closed without a submit, the form server keeps running and the next click opens the same form. Changes from other Clockify clients show after the next online check, for example when you open the form.

If the form cannot start, the plugin sends a desktop notification and writes the error to the daily logfile in `~/.logs/` with the slug `work/argos`. Errors from the status command also go to that logfile.

### Keyboard shortcut

Ctrl+Shift+Alt+T opens the same form as **Track time**. `dotfiles` registers the shortcut in GNOME with `install_shortcut.py`; you can also run that script directly. After a submit through the shortcut, the icon changes at the next 30-second run. The terminal `ptyxis` uses the same keys for "undo close tab"; the GNOME shortcut is global and takes precedence.

### Tasks startup

Tasks lives in the sibling repository `../tasks` (on Anansi, `/home/patrick/github.com/davidsneighbour/tasks`). It needs its existing npm dependencies, Node.js 26 or later, and its own Google credentials configured through that app's documented `.env` loader. The menu does not copy or source credentials.

**Open Tasks** first checks `/health`, `/api/status`, and the frontend HTML at `http://127.0.0.1:3070/`. If the app is already serving these, it opens it directly. Otherwise, it starts the transient systemd user service `dotfiles-tasks.service`. This builds the client and server, runs the app's database migrations, and runs `npm start` with `NODE_ENV=production`, `HOST=127.0.0.1`, and `PORT=3070`. These explicit host and port settings take precedence over the app's `.env` values for this service.

The browser opens only after the server and frontend respond. Google synchronisation can continue in the app; its success is separate from local server readiness. Repeated clicks are serialised with a runtime lock, and systemd keeps one service. Startup has a 120-second readiness deadline. An early exit or timeout sends a desktop notification; build, migration, and server output go to the shared daily logfile under `work/tasks`. Launcher errors use `work/argos`. A timeout stops only this service; a later click can retry. An unrelated process on port 3070 is never killed.

The service remains in the background after the browser closes and stops at the end of the user session. It is not enabled at login. To stop it manually, run `systemctl --user stop dotfiles-tasks.service`; the next menu click starts it again. To rebuild after changes to Tasks, stop it before opening it again.

### Node.js and token

Argos runs plugins with the GNOME Shell environment, which has no nvm `PATH`. The plugin uses `node` from `PATH` first and then the last match of `~/.nvm/versions/node/*/bin/node` in sort order. The Clockify tool reads `CLOCKIFY_TOKEN` from the environment or from `~/.env`; the plugin stores no secrets.

### Commands

```bash
configs/workspace/argos/clockify.r.30s+.sh             # print the Argos output
configs/workspace/argos/clockify.r.30s+.sh --open-form # open the form and wait
configs/workspace/argos/clockify.r.30s+.sh --open-tasks # start if needed and open Tasks
configs/workspace/argos/clockify.r.30s+.sh --help
```

Run the isolated launcher regression checks with `python3 configs/workspace/argos/test_work_menu.py`. They check an already running server, simultaneous clicks, launch failure, early server exit, and retry without starting real services or opening a browser.
