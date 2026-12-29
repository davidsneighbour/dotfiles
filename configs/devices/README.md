# Devices

This directory records the supported devices and their maintenance procedures. Compressed setup bundles are used when a device is set up or rebuilt, so they are kept as archives rather than extracted files.

## Machine inventory

Patrick confirmed the following inventory on 19 December 2026. This records the intended machine roles and constraints; it is not a runtime probe of each device.

| Machine | Role and constraints |
| --- | --- |
| `anansi` | Main station and current computer. Uses GNOME on Wayland, rather than i3. |
| `dionysus` | Side station and media computer, running Ubuntu 22.04 LTS on an old Mac. Do not upgrade to a later Ubuntu release. |
| [`hal2025`](hal2025.md) | Pi 5 infrastructure node, Debian 12, 4 GB RAM, NVMe storage. |
| [`hal2026`](hal2026.md) | Pi 4 in an Argon ONE V2 case, Debian 13, 8 GB RAM, microSD storage. |
| [`remarkable`](remarkable.md) | reMarkable 2 tablet, SSH over Wi-Fi. Added on 29 December 2026. |

The two Raspberry Pi identities and their hardware were verified on 21 December 2026. Read the [shared Raspberry Pi maintenance guide](raspberry-pi.md) and the relevant machine record before updating either Pi.

### Legacy installation

`locutus` is a retired legacy installation. It no longer exists and is not a supported target. Do not optimise, provision, or test for it. Legacy Dotbot backups in a `legacy/` folder may be retained as historical records; no such Dotbot folder is present in this checkout as of 19 December 2026.

Remove other obsolete references and configuration. Transforming any legacy configuration for Anansi requires Patrick's explicit decision; never infer a hostname replacement or restore i3 settings on the GNOME workstation.

## Archives

| Archive | Device | Contents |
| --- | --- | --- |
| `hal2026-argon-one-v2-scripts.tar.gz` | `hal2026` (Raspberry Pi 4 in an Argon ONE V2 case) | Vendored Argon ONE V2 scripts, configuration, systemd units, and `install.sh` restorer. Read the `README.md` inside the archive before installation. |

## Usage

Copy the archive to the device, extract it, and follow the `README.md` inside the extracted folder:

```bash
tar -xzf hal2026-argon-one-v2-scripts.tar.gz
cd hal2026-argon-one-v2
./install.sh --install
```

## Update an archive

Extract the archive, make the changes, and create it again with fixed ordering, ownership, and timestamps, so that the same content always gives the same archive:

```bash
tar --sort=name --mtime='2026-09-09T09:29:22+07:00' \
  --owner=0 --group=0 --numeric-owner \
  -cf - hal2026-argon-one-v2 | gzip -9n > hal2026-argon-one-v2-scripts.tar.gz
```

Set `--mtime` to the date of the change. Keep the symbolic links in `rootfs/usr/bin/`; `install.sh` restores them with `cp -a`.

Git cannot show line differences inside an archive. Before you replace an archive, compare the old and new content with `diff -r --no-dereference`.
