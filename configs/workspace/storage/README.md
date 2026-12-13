# Storage

<!-- markdownlint-disable-next-line dnb-title-case-style -->
## Google Drive mounts

[`gdrive-mounts.sh`](gdrive-mounts.sh) mounts the Google Drive accounts `pkollitsch` and `davidsneighbour` with `google-drive-ocamlfuse` at `~/GoogleDrive/<label>`. The GNOME setup enables `gdrive-monitor.timer` through Dotbot. The timer runs two minutes after the user service manager starts and every six hours thereafter. It mounts signed-in accounts that are not mounted, checks that both mounts respond, and sends a desktop notification on failure. It does not unmount a hanging mount automatically.

The script waits for each mount. When a mount fails, it shows a desktop notification. It logs to the shared daily logfile `~/.logs/YYYYMMDD.log` (slug `gdrive`), with the `google-drive-ocamlfuse` output of each mount or sign-in as one entry.

The [`gdrive-mount`](../../../bin/gdrive-mount) wrapper is available on `PATH`. Run `gdrive-mount --verbose` to mount all configured labels, or `gdrive-mount --label pkollitsch` to mount one account. With no arguments, the wrapper shows help.

Run `gdrive-mount --list-profiles` to list available profiles without mounting or starting sign-in. Help also shows this list. Profiles are directory names with a `config` file under `${XDG_CONFIG_HOME:-~/.config}/gdfuse/` or `~/.gdfuse/`; duplicate names appear once. Discovery does not change the default mount list (`pkollitsch` and `davidsneighbour`).

### Expired or revoked sign-in

When Google rejects the stored refresh token (`Invalid refresh token. Quitting.` in the log), re-authorise the affected account by hand:

```bash
gdrive-mount --reauth --label pkollitsch
```

`--reauth` moves the label's `state` file (it holds the refresh token) to `state.bak-YYYYMMDD-HHMMSS`, runs `google-drive-ocamlfuse -label <label>` without a mount point so that it only does the browser sign-in, and then mounts the drive. If the sign-in fails, the old state file is restored.

google-drive-ocamlfuse waits for its browser command to exit before it reads the sign-in code from its local server on `127.0.0.1:8080`. When Chrome is not already running, `xdg-open` stays in the foreground until the last Chrome window closes, so the sign-in seemed to stop after the browser part. `--reauth` therefore passes `-browser` with a command that starts `xdg-open` detached through `setsid -f`. After the browser shows "Success!", the terminal continues within about 5 seconds. If `setsid` or `xdg-open` is missing, the script uses the default browser command and logs a warning; in that case, close the browser after the sign-in.

The `state` file is in `~/.local/share/gdfuse/<label>/` when `~/.config/gdfuse/<label>/config` exists, else in `~/.gdfuse/<label>/`.

Both labels use a custom OAuth client (`client_id` in the label's `config`). If that Google Cloud project's OAuth consent screen has the publishing status "Testing", Google expires its refresh tokens after 7 days, and the sign-in fails again each week. Set the publishing status to "In production" to stop this.

Run `gdrive-mount --help` for all options.

## Cryptomator vault

Cryptomator unlocks the vault `protected` at login and mounts it with FUSE at `~/.local/share/Cryptomator/mnt/protected`. Run `system-checkup --check 30-private-vault` to check the mount.

The FUSE adapter of Cryptomator creates every new folder in the vault with the umask of the Cryptomator process, and ignores the mode that the program asks for. The GNOME session umask is `0002`, so new folders get `775`. SSH and GnuPG warn about, or refuse, folders that the group can write to. Both launchers therefore start Cryptomator with umask `077`:

| File | Dotbot link | Purpose |
| --- | --- | --- |
| [`cryptomator-autostart.desktop`](cryptomator-autostart.desktop) | `~/.config/autostart/Cryptomator.desktop` | Starts Cryptomator at login. |
| [`org.cryptomator.Cryptomator.desktop`](org.cryptomator.Cryptomator.desktop) | `~/.local/share/applications/org.cryptomator.Cryptomator.desktop` | Replaces the packaged launcher in the app menu and for `.cryptomator` files. |

A new umask takes effect only after you quit Cryptomator from its tray icon and start it again.

Do not change the autostart option in the Cryptomator settings. Cryptomator wrote the original autostart file itself. When you turn the option off, it deletes the link; when you turn it on, it can write its own `Exec=cryptomator` line through the link into this repository.

When a Cryptomator package update changes `/usr/share/applications/org.cryptomator.Cryptomator.desktop`, copy the changes into the repository file and keep the `Exec` line.
