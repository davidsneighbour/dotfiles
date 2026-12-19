# Autostart

GNOME starts the applications in `~/.config/autostart/` when you log in. Dotbot links these launchers from [`configs/dotbot/config.yaml`](../../dotbot/config.yaml):

| File | Link | Purpose |
| --- | --- | --- |
| [`discord.desktop`](discord.desktop) | `~/.config/autostart/discord.desktop` | Starts Discord minimised to the tray (`--start-minimized`). |
| [`signal-desktop.desktop`](signal-desktop.desktop) | `~/.config/autostart/signal-desktop.desktop` | Starts Signal in the tray (`--start-in-tray`). |

Both launchers use the paths of the `.deb` packages: `/usr/bin/discord` and `/opt/Signal/signal-desktop`. The tray icons need the enabled `ubuntu-appindicators@ubuntu.com` GNOME Shell extension.

`--start-in-tray` also turns on the Signal tray icon for that session, whatever the tray option in the Signal settings is. When you close the window, Signal then stays in the tray.

Keep Discord's startup options managed here. Changing them in Discord can replace the linked launcher's `Exec` line and remove `--start-minimized`, or create a separate `discord-stable.desktop` file that starts Discord twice.

The Cryptomator launcher has its own entry; see [storage](../storage/README.md#cryptomator-vault).

To stop an application from starting at login, remove its link from `configs/dotbot/config.yaml` and delete the link in `~/.config/autostart/`.
