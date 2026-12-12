---
applyTo: "configs/workspace/rofi/**,configs/dotbot/config.yaml"
---

# GNOME keyboard shortcuts

Read [the GNOME shortcut reference](../../references/gnome-keybindings.md) when adding or changing a desktop shortcut, including when its registration is outside these paths. The workstation uses GNOME on Wayland. `SESSION.md` describes the previous i3 setup and is historical.

* Check existing GNOME and custom shortcuts before assigning a key combination. Preserve unrelated custom bindings.
* Keep the launcher and its shortcut registration reproducible in the repository. Follow the existing workspace picker and its Dotbot registration when appropriate.
* Use GNOME accelerator syntax, such as `<Primary><Shift>w` for Ctrl+Shift+W. Do not assume i3 modifier syntax applies.
* Verify the registered name, command, and binding with `gsettings`. Run registration twice and confirm it does not create duplicate entries.
* Test the actual key combination in the GNOME session, including menu focus, navigation, selection, and dismissal when relevant. Report any part that could not be tested.
