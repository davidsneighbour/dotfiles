# Gradia

[Gradia](https://github.com/AlexanderVanhee/Gradia) is a GNOME screenshot editor installed as a user Flatpak from Flathub. The installer adds the user remote only if it does not already exist and preserves existing GNOME shortcuts.

Run from the repository root in the GNOME session:

```bash
bash configs/installs/50-gradia.sh
```

Press Ctrl+Print to capture a screenshot interactively and open it in Gradia. The normal Print shortcut retains its GNOME behaviour. The custom shortcut uses the following command:

```bash
flatpak run --user be.alexandervanhee.gradia --screenshot=INTERACTIVE
```

Dotbot restores the shortcut if Gradia is installed for the current user. Run the installer again to restore it manually. Registration fails if another custom shortcut uses the combination or GNOME does not save it. The installer does not remove an existing Gradia installation.

Update the application and its runtimes with `upgrade flatpak`, or run `upgrade flatpak --check` to check for updates without installing them.

Test shortcut registration without changing GNOME settings:

```bash
python3 -m unittest discover -s configs/workspace/gradia -p 'test_*.py'
```
