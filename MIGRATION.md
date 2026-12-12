# Workstation migration to Ubuntu and Wayland

## Scope and status

Patrick will install Ubuntu Desktop with GNOME on Wayland on the workstation now named `locutus`. Canonical lists the installation image as Ubuntu 26.10 (Stonking Stingray). Record the installed version from `/etc/os-release` after boot. [Ubuntu release images](https://releases.ubuntu.com/releases/26.10/)

Use `anansi` as the hostname during installation, after the trickster and storyteller.

The first milestone is sharing the workstation's physical keyboard and mouse with `dionysus`, whose screen sits on the left. Install Codex once that works, then resume from this file. For the new desktop, retire i3, leave Polybar deferred with retirement likely, and evaluate Rofi when there's a specific launcher workflow to recover. Install other applications as needed. [Previous desktop setup](SESSION.md)

| Checkpoint | Status |
| --- | --- |
| Home disk identified, backup verified and old profile renamed | Pending |
| Fresh Ubuntu desktop booted with the preserved home disk and a new profile | Pending |
| Deskflow transfers mouse and keyboard to dionysus and back | Pending |
| Post-login restart behaviour verified and recorded | Pending |
| Codex installed and migration handed off | Pending |

## Before the install

1. Record the system disk and the separate home filesystem by UUID, filesystem type and mount point. Save the old `/etc/fstab`, Patrick's numeric user and group IDs, and the active Barrier screen layout outside the system disk. Check that a separate backup of the home disk is readable, including local Git changes and any private repositories or credentials you need later. Keep private details out of this public repository.
   `/home/patrick/fstab.old` matches the running system's `/etc/fstab`. It will move to `/home/patrick.pre-wayland/fstab.old` with the profile. The old user and primary group IDs are both `1000`. The home filesystem is ext4 on a whole separate NVMe device. Identify it by the saved UUID because device numbering can change when booting from USB. Use the new install's root, EFI and swap entries.

2. Note the existing Barrier client target on dionysus, `192.168.1.201`, and where its login command is configured. Reapply `192.168.1.201/24` on the new install's wired connection before starting Deskflow. The current default gateway is `192.168.1.1`. Use the LAN's DNS settings and make sure the router does not lease .201 to another device. Keep a direct keyboard and mouse available on dionysus.
3. Shut down the old session and boot the installer USB into the live desktop. Mount the identified home filesystem at a temporary mount point. If using `/mnt/old-home`, first verify that `findmnt --mountpoint /mnt/old-home` reports the expected filesystem. Check that the source is the real profile directory and that the destination does not exist. Rename the directory on that filesystem, before creating the new Patrick account. For a filesystem mounted directly at `/home`, the paths in the live desktop would be:

   ```bash
   sudo mv --no-clobber --no-target-directory -- /mnt/old-home/patrick /mnt/old-home/patrick.pre-wayland
   ```

   Verify that `patrick.pre-wayland` exists, contains the old files, and that the original `patrick` path is free. Use the actual subvolume or directory layout if it differs. Unmount the temporary mount before starting the installer.
4. Install on the system drive. In the partition summary verify that the preserved filesystem will mount at `/home` with formatting disabled, and that only intended system-drive partitions will be formatted. Create a fresh account named `patrick`. If the installer cannot reuse the filesystem without formatting, pause and resolve the mount layout before continuing.
5. From a terminal in the new GNOME session, verify the mount source, session type and ownership. Compare the new numeric user and group IDs with the recorded IDs before accessing old data. If they differ, resolve access selectively and preserve ownership on the archived profile.

   ```bash
   findmnt --mountpoint /home
   printf '%s\n' "${XDG_SESSION_TYPE:-unknown}" "${XDG_CURRENT_DESKTOP:-unknown}"
   id
   stat --format='%n %u:%g' -- /home/patrick /home/patrick.pre-wayland
   ```

   Expect `wayland` and two separate profile directories. Keep the old profile available for selective recovery. Leave Dotbot, dconf imports, old autostarts, and cron restoration until after the handoff.

## Bring up input sharing

| Machine | Role | Screen placement |
| --- | --- | --- |
| New workstation (`anansi`) | Deskflow server with the physical keyboard and mouse | Right |
| `dionysus` | Existing Barrier client for the first test | Left |

1. On Ubuntu 26.10 install Deskflow from Universe. If there is no candidate, check whether Universe is enabled. [Ubuntu package listing](https://packages.ubuntu.com/deskflow)

   ```bash
   sudo apt update
   sudo apt install deskflow
   ```

2. Open Deskflow in the active GNOME session. Select server mode and configure the server screen using the name displayed by Deskflow. Add a screen to its left matching the exact name sent by the Barrier client on dionysus. Start the server and approve GNOME's input-capture prompt. Deskflow needs the desktop's Input Capture portal for Wayland server mode. [Deskflow Wayland notes](https://github.com/deskflow/deskflow/discussions/7499)
3. Keep encrypted transport enabled and verify any new server fingerprint against the fingerprint shown on the workstation before trusting it on dionysus. Reconnect the existing Barrier client to the new server address, using TCP port `24800`. If the address is unchanged, restart the client only if it fails to reconnect. If a firewall blocks the connection, allow the Deskflow port from dionysus on the local network. Deskflow documents Barrier client interoperability. [Deskflow compatibility](https://github.com/deskflow/deskflow#is-deskflow-compatible-with-synergy-input-leap-or-barrier)
4. If the client cannot connect, inspect both logs. For a timeout, check the address, server listener and firewall. For rejection, check the screen name and TLS fingerprint. If it connects but the mouse won't cross, check GNOME's capture permission and confirm the left-hand placement. If the mixed pair still fails, test Deskflow on dionysus using its Xfce session and the [Flathub package](https://flathub.org/en/apps/org.deskflow.deskflow). Stop the Barrier client for that test and keep its configuration for recovery.
5. Move the pointer off the workstation's left edge. On dionysus, click, scroll, and type in a text editor. Move right to return and verify local input. Repeat after logging out and back into GNOME. Test lock and unlock and record any portal prompt or manual restart needed. Once manual operation works, test Deskflow's login startup if available. Treat working sharing after login with a documented manual start as sufficient for this milestone.

If sharing fails, use the directly attached input on dionysus while adjusting the setup. If home-disk recovery is needed, use the live USB to inspect the preserved profile and backup. A profile rename alone cannot recover the replaced system drive.

## Codex and chat history

ChatGPT conversations, including this project conversation, sync when you sign in to the same account and select the same workspace. Local Codex CLI sessions should be recovered from disk. The default state directory will be under `/home/patrick.pre-wayland/.codex` after the rename. If you set `CODEX_HOME` or a separate SQLite state location, record those paths before wiping the system drive and include them in the backup. Keep the saved state private. [ChatGPT history](https://help.openai.com/en/articles/20001723-using-the-new-experience-in-the-chatgpt-mobile-app) · [Codex resume](https://learn.chatgpt.com/docs/cli/reference#codex-resume)

Install Codex and sign in fresh. Start in a clean checkout of the dotfiles repo and ask it to read this file. If you need a specific old CLI thread, keep the archive intact and test recovery from a private copy of the old Codex state. Run `codex resume --all` if the thread was saved under a different working directory. Keep old authentication files and settings separate from the fresh profile.

## Handoff log

Update the checklist and add dated entries as each step is tested. Record the installed Ubuntu version, actual hostname, Deskflow and client versions, package sources, whether capture needed approval after login, and any remaining startup work.

* 2026-12-12 — Plan drafted. Installation and input sharing are pending.
* 2026-12-12 — Hostname confirmed as `anansi`. Reuse of the static LAN address confirmed. Saved fstab checked against the live mounts and account IDs recorded. Installer USB preparation underway. Backup verification, profile rename, and live input-sharing test are pending.
* Next phase — Review the host routing and profiles in [Dotbot](configs/dotbot/README.md). Add an explicit profile for the new hostname after auditing links, cron, and startup actions. Restore one workflow at a time and record its result here.
