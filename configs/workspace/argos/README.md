# Argos plugins

[Argos](https://github.com/p-e-w/argos) is a GNOME Shell extension that shows the output of executable scripts in the top bar. Argos runs each executable file in `~/.config/argos/` and reads the panel button and its menu from stdout. The filename sets the position and the interval: `NAME.POSITION.INTERVAL[+].EXTENSION`. A `+` after the interval also runs the plugin each time the menu opens.

## Installation

1. Install the extension with [`configs/installs/50-argos.sh`](../../installs/DOCUMENTATION.md#50-argossh). It checks out a reviewed Argos commit and links it into `~/.local/share/gnome-shell/extensions/`.
2. Run `dotfiles` to link the plugins into `~/.config/argos/` (see [`configs/dotbot/config.yaml`](../../dotbot/config.yaml)).
3. On Wayland, log out and in again, then run `gnome-extensions enable argos@pew.worldwidemann.com`.

If Argos starts before `~/.config/argos/` exists, it creates the folder with an example `argos.sh`. Delete that file; Argos removes its button automatically.

## Clockify

`clockify.r.30s+.sh` replaces the retired `polybar` Clockify module. It shows a coloured [Lucide](../../fonts/System/README.md) icon on the right side of the top bar and calls the [Clockify tool](../../../tools/clockify/README.md).

| Icon | State | Meaning |
| --- | --- | --- |
| Green `clock-plus` (`U+E667`) | `healthy` | No timer is running, by the local tracking state. |
| Red `clock-arrow-down` (`U+E600`) | `running` | A timer is running, by the local tracking state. |
| Yellow `clipboard-clock` (`U+E688`) | `nudge` | No timer is running, and active desktop time exceeded the nudge threshold. |
| Purple `U+E4B1` | `error` | Missing token, missing Node.js, or another local problem. The menu shows the reason. |

A click on the icon opens a menu:

* The first line shows the status, for example the running entry and its start time.
* **Track time** opens the local Clockify form, the same as a left click on the `polybar` module did.
* **Open Clockify website** opens `https://app.clockify.me/tracker` in the default browser, the same as a right click on the `polybar` module did.
* The last item, `clockify.r.30s+.sh` in smaller text, comes from Argos itself. Argos adds it to every plugin menu, and a plugin cannot hide it. A click opens the script in the default application for shell scripts; it does not run the script.

Argos cannot run an action from the panel button itself or tell a left click from a right click: a click always opens the menu. That is why both actions are menu items.

### Status and reminder

The plugin runs `dnb-clockify status --json --remind` every 30 seconds and each time the menu opens. The status reads only the local tracking state and sends no Clockify API requests; see [API rate limits](../../../tools/clockify/README.md#api-rate-limits).

`--remind` sends a desktop notification at the full hour when no timer is running, the latest entry ended at least one hour ago, and no entry was changed through the local tool in the past hour. It repeats at the next full hours while these conditions hold. The reminder sends at most once per hour and only during the first minute of the hour. A click on the notification opens the form. The click works for one hour; after that, the notification stays in the message list but does nothing. Argos starts the next interval only after a run ends, so a 60-second interval drifts and can miss that minute; 30 seconds cannot.

### Form and refresh

**Track time** runs the plugin with `--open-form` in the background. The form command waits until the form is submitted, and then Argos runs the plugin again, so the icon changes immediately. If the form window is closed without a submit, the form server keeps running and the next click opens the same form. Changes from other Clockify clients show after the next online check, for example when you open the form.

If the form cannot start, the plugin sends a desktop notification and writes the error to the daily logfile in `~/.logs/` with the slug `clockify/argos`. Errors from the status command also go to that logfile.

### Node.js and token

Argos runs plugins with the GNOME Shell environment, which has no nvm `PATH`. The plugin uses `node` from `PATH` first and then the last match of `~/.nvm/versions/node/*/bin/node` in sort order. The Clockify tool reads `CLOCKIFY_TOKEN` from the environment or from `~/.env`; the plugin stores no secrets.

### Commands

```bash
configs/workspace/argos/clockify.r.30s+.sh             # print the Argos output
configs/workspace/argos/clockify.r.30s+.sh --open-form # open the form and wait
configs/workspace/argos/clockify.r.30s+.sh --help
```
