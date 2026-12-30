# Dotbot configurations

Run `dotfiles` to apply `config.yaml`, followed by the protected and AI configurations listed in `includes.yaml`. The wrapper also accepts a named configuration or an absolute YAML path; use `dotfiles --help` for the supported forms.

| File | Purpose |
| --- | --- |
| `config.yaml` | Workstation links, desktop shortcuts, GNOME settings, and user services. |
| `config.protected.yaml` | Links into the Cryptomator vault (`protected/`), and the copy of the licensed fonts. |
| `config.ai.yaml` | AI configuration and third-party skill restoration. |
| `includes.yaml` | Ordered extra configurations for each primary configuration. |

The primary configuration runs first, followed by each configured include. The wrapper stops if an included file is missing. Relative include paths resolve from `configs/dotbot/`; absolute paths and home-directory expressions are also supported.

Vault application settings are not managed by the protected profile. Keep the operating configuration outside any vault that the application must unlock.

Links in the default profiles use Dotbot's `create`, `relink`, and `force` options. Review destination files before running the setup on another system. The AI profile calls the independent installer with the hostname profile; see [AI tooling selection](../ai-tooling/README.md).

The main profile sets the top bar clock format of the Panel Date Format GNOME extension (`panel-date-format@keiii.github.com`) with `dconf`. It does not install the extension; [`configs/installs/50-gnome-extensions.sh`](../installs/DOCUMENTATION.md#50-gnome-extensionssh) does. To change the format, edit the `dconf write` step in `config.yaml` and run `dotfiles` again.

The main profile also hides the trash icon and the mounted drives (USB, network, and external disks) in the GNOME dock. It sets `show-trash` and `show-mounts` of `org.gnome.shell.extensions.dash-to-dock` to `false` with `gsettings`.

The main profile sets `icon-saturation` of `org.gnome.shell.extensions.appindicator` to `1.0` with `gsettings`, displaying third-party tray icons in greyscale rather than colour.

The main profile restores the [Gradia screenshot shortcut](../workspace/gradia/README.md) if the Flatpak is installed for the current user.

The main profile also [repairs Discord's autostart command](../workspace/autostart/README.md) so it starts minimised to the tray, including after Discord removes the startup flag.

The main profile preserves the local [GNOME Files bookmarks](../workspace/gtk-3.0/README.md) as a regular file, updates `Accounting` to the current month's Google Drive folder, and refreshes their repository copy on each run.

The main profile also includes the [msgvault cron profile](../../tools/msgvault/cron.yaml), which restores mailbox sync every two minutes and backup every three hours.

It also includes the [Google Drive sync cron profile](../workspace/storage/cron.yaml), which syncs Google Drive down to the Storage drive every six hours and five minutes after boot.

It also includes the [mailbox monitor cron profile](../../bashrc/helpers/mailbox-monitor/cron.yaml), which checks the Pair mailbox quotas every eight hours and five minutes after boot.

It also includes the [DMARC import cron profile](../../tools/dmarcery/cron.yaml), which imports DMARC reports from Gmail every twelve hours and two minutes after boot.

The local cron plugin supports managed entries with stable IDs. Validate changes with `npm run test:dotbot-crontab`; this test does not alter the installed cron jobs.
