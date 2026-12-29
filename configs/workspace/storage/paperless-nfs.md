# Paperless consumption mount

Anansi submits files to the Paperless inbox on HAL2025 over Network File System (NFS) version 4.2 on the local network. No Tailscale mount, synchronisation job, or connection to Anansi's Samba share is required.

## Layout

| Component | Location |
| --- | --- |
| HAL2025 NFS server | `192.168.1.21:2049` |
| Allowed Anansi client | `192.168.1.201` |
| HAL2025 export | `/mnt/storage/Paperless/consume` (local NVMe drive) |
| Paperless container inbox | `/usr/src/paperless/consume` |
| Anansi mount point | `/mnt/storage/Paperless/consume` |
| Anansi Downloads shortcut | `~/Downloads/Paperless` (symbolic link to the mount point) |
| User and group IDs on both hosts | `1000:1000` (`patrick`) |

The matching paths on the two machines are distinct directories until NFS is mounted. The HAL2025 directory is authoritative. Paperless reads files from it through its [Compose bind mount](../../../containers/hal2025/paperless/docker-compose.yaml).

The share is restricted to Anansi's LAN address, uses synchronous writes and root squashing, and listens only on HAL2025's LAN address. NFS uses numeric identities and does not encrypt traffic or authenticate it cryptographically. Use only the trusted LAN, and do not forward port 2049 to the internet.

Reserve the two LAN addresses in the router or maintain equivalent static configuration. If either changes, update the relevant repository configuration and reinstall it.

## Configuration files

| Repository file | Installed location |
| --- | --- |
| [Server configuration](../../../containers/hal2025/paperless/nfs-server.conf) | HAL2025: `/etc/nfs.conf.d/paperless.conf` |
| [Export definition](../../../containers/hal2025/paperless/nfs.exports) | HAL2025: `/etc/exports.d/paperless.exports` |
| [Mount unit](mnt-storage-Paperless-consume.mount) | Anansi: `/etc/systemd/system/mnt-storage-Paperless-consume.mount` |
| [Automount unit](mnt-storage-Paperless-consume.automount) | Anansi: `/etc/systemd/system/mnt-storage-Paperless-consume.automount` |

These are system-level configuration files, installed manually with `sudo`, not user services or Dotbot links.

## Set up HAL2025

Run the following commands on HAL2025. Check the hostname, local storage and existing exports before installing anything:

```bash
hostname
findmnt --target /mnt/storage/Paperless/consume
grep -nE '^[^#]*[[:space:]]/mnt/storage[[:space:]]' /etc/fstab
ip -4 -brief address
```

The target must be on HAL2025's local NVMe filesystem, not an NFS mount from Anansi. If the old reverse mount is still configured, follow the [legacy mount recovery procedure](#legacy-reverse-mount) before starting the server. Do not unmount an active filesystem without checking its users and preserving pending files.

On a fresh installation, create the inbox with the correct ownership only after verifying local storage:

```bash
sudo install -d -o 1000 -g 1000 -m 0755 /mnt/storage/Paperless/consume
```

Apply the tracked server configuration. If replacing a configuration already in use, review the existing exports and arrange a suitable maintenance window before restarting the NFS service.

```bash
cd ~/.dotfiles/containers/hal2025/paperless

sudo install -d -m 0755 /etc/nfs.conf.d /etc/exports.d
sudo install -m 0644 nfs-server.conf /etc/nfs.conf.d/paperless.conf
sudo apt install nfs-kernel-server
sudo install -m 0644 nfs.exports /etc/exports.d/paperless.exports
sudo systemctl daemon-reload
sudo systemctl enable nfs-server.service
sudo systemctl restart nfs-server.service
```

Verify the server:

```bash
systemctl is-active nfs-server.service
systemctl is-enabled nfs-server.service
sudo exportfs -v
sudo cat /proc/fs/nfsd/versions
ss -lnt | grep ':2049'
stat -c '%a %u:%g %n' /mnt/storage/Paperless/consume
docker compose ps
```

Expected results: active and enabled NFS server, one Paperless export restricted to `192.168.1.201` with `rw`, `sync` and `root_squash`, NFSv3 disabled and NFSv4.2 enabled, listener at `192.168.1.21:2049`, inbox ownership `1000:1000`, and a healthy Paperless web server.

## Set up Anansi

The mount units depend on the local Storage drive at `/mnt/storage`. The automount requests NFS on access rather than at boot and releases an idle mount after five minutes. It uses a hard mount, so an interrupted connection can block I/O until the server returns rather than silently losing writes. The initial mount operation has a 15-second timeout.

Run from a normal terminal on Anansi. Verify that Storage is mounted and inspect the existing target before overlaying it:

```bash
hostname
findmnt --mountpoint /mnt/storage
findmnt --mountpoint /mnt/storage/Paperless/consume
ls -la /mnt/storage/Paperless/consume
readlink ~/Downloads/Paperless
ip route get 192.168.1.21
```

If the target is already an NFS mount, use the [verification steps](#verify-the-mount) instead of creating directories or reinstalling unnecessarily. Otherwise, preserve any files in the local consume directory before continuing; an NFS mount would hide them. The route to HAL2025 must use Anansi's LAN address `192.168.1.201`.

Provided the local Storage drive is mounted and the inbox is not already mounted, create the mount point if missing, then install and enable the units:

```bash
cd ~/.dotfiles

mkdir -p /mnt/storage/Paperless/consume
sudo apt install nfs-common
sudo install -m 0644 configs/workspace/storage/mnt-storage-Paperless-consume.{mount,automount} /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now mnt-storage-Paperless-consume.automount
```

If the Downloads shortcut does not already exist, recreate it without replacing existing files or directories:

```bash
ln -s /mnt/storage/Paperless/consume ~/Downloads/Paperless
```

## Verify the mount

On Anansi, accessing the shortcut should trigger the automount:

```bash
systemctl is-enabled mnt-storage-Paperless-consume.automount
systemctl is-active mnt-storage-Paperless-consume.automount
ls -ld ~/Downloads/Paperless/
findmnt --mountpoint /mnt/storage/Paperless/consume -o TARGET,SOURCE,FSTYPE,OPTIONS
stat -Lc '%a %u:%g %n' ~/Downloads/Paperless/
```

The source must be `192.168.1.21:/mnt/storage/Paperless/consume` and the filesystem type must be `nfs4` (or `nfs` with `vers=4.2`). A separate `autofs` row is expected; it alone does not establish a working NFS connection. The directory must belong to `1000:1000`. Never submit documents when only the underlying local directory is present.

To check write access without importing a document, create and remove an empty temporary directory as `patrick` in a normal terminal, after verifying the NFS source:

```bash
test_dir="$(mktemp -d ~/Downloads/Paperless/.mount-check.XXXXXXXX)" &&
  rmdir -- "${test_dir}"
```

A restricted agent session can see a read-only view of an otherwise writable mount. If that happens, check from a normal terminal; do not remount the filesystem just to work around the agent restriction.

## Troubleshooting

### No mount or connection timeout on Anansi

```bash
findmnt --mountpoint /mnt/storage
ip route get 192.168.1.21
timeout 3 bash -c '</dev/tcp/192.168.1.21/2049'
systemctl status mnt-storage-Paperless-consume.{automount,mount} --no-pager
journalctl -b -u mnt-storage-Paperless-consume.automount -u mnt-storage-Paperless-consume.mount --no-pager
```

* If Storage is not mounted, reconnect the local drive first. Do not create the inbox on the system disk.
* If the route or port check fails, check that HAL2025 is online on the LAN and that its NFS service is running. Check the listener and firewall before changing any configuration.
* If only the automount is active, access the directory to trigger the NFS mount. An inactive mount after five idle minutes is normal.
* If the server refuses access, compare Anansi's LAN source address with the export definition on HAL2025. Do not broaden the export to the entire LAN as a workaround.
* If the mount hangs after a connection loss, restore connectivity before attempting an unmount. Do not use a forced or lazy unmount while writes are outstanding.

After resolving the cause, retry the failed mount:

```bash
sudo systemctl reset-failed mnt-storage-Paperless-consume.mount
sudo systemctl start mnt-storage-Paperless-consume.automount
ls -ld ~/Downloads/Paperless/
```

### Permission denied or files not consumed

Check the mounted source and permissions on Anansi. Then on HAL2025, compare the host owner with Paperless's mapped user:

```bash
cd ~/.dotfiles/containers/hal2025/paperless
stat -c '%a %u:%g %n' /mnt/storage/Paperless/consume
docker compose exec -T webserver id paperless
docker compose exec -T --user 1000:1000 webserver stat -c '%a %u:%g %n' /usr/src/paperless/consume
docker compose logs --tail 100 webserver
```

Confirm the client is writing to the NFS export, not a local directory. Both identities must be `1000:1000`; do not use mode `0777` or disable root squashing to fix ownership. If a file disappears immediately, check Paperless's task history: successful ingestion removes the input file, as does rejection of an exact duplicate when `PAPERLESS_CONSUMER_DELETE_DUPLICATES=true` is active.

### Legacy reverse mount

On 21 December 2026, HAL2025 still had this obsolete client entry in its `/etc/fstab`:

```fstab
192.168.1.201:/mnt/storage /mnt/storage nfs defaults,_netdev 0 0
```

It had failed since 11 December. The NFS server's systemd generator then created an ordering cycle because the server both needed the exported local folder and was ordered before the legacy NFS client mount.

The entry is now commented out, and the old file was preserved as `/etc/fstab.before-paperless-20261220T223716Z`. If this problem returns after a rebuild, inspect the active mount and existing entry first. Confirm the legacy filesystem is not mounted and back up `fstab`. Use `sudoedit /etc/fstab` to comment out only the reverse mount entry. Reload systemd and restart NFS:

```bash
sudo systemctl daemon-reload
sudo systemctl reset-failed mnt-storage.mount
sudo systemctl enable nfs-server.service
sudo systemctl restart nfs-server.service
systemctl status nfs-server.service --no-pager
sudo exportfs -v
```

If `reset-failed` reports that the obsolete unit no longer exists, it has already been removed. Do not restore the legacy entry while this NFS export is in use. The older generic Docker backup cron jobs referencing `/mnt/storage/Backup/Docker/HAL2025` still need a separate destination review.

### Stop or reinstall the client mount

Close file-manager windows and ensure pending copies have finished. On Anansi:

```bash
sudo systemctl stop mnt-storage-Paperless-consume.automount mnt-storage-Paperless-consume.mount
sudo systemctl disable mnt-storage-Paperless-consume.automount
findmnt --mountpoint /mnt/storage/Paperless/consume
```

The final command should show no mount. The underlying local directory is retained. To reinstall or update the units, follow [Anansi setup](#set-up-anansi). If permanently removing the mount, do not leave the Downloads shortcut in use as though it were a live Paperless inbox.

### The server does not start after a restart

`error starting threads: errno 12 (Cannot allocate memory)` in the journal of `nfs-server.service` means that the free kernel memory of the Pi is too fragmented. Stop the remaining threads, compact the memory, and start the server again:

```bash
sudo rpc.nfsd 0
sudo sysctl vm.drop_caches=1 vm.compact_memory=1
sudo systemctl reset-failed nfs-server.service
sudo systemctl start nfs-server.service
```

The message `unable to interpret port name n` also appears when the server starts normally.

## Verification record

On 21 December 2026, HAL2025's legacy mount was disabled, its NFS service restarted successfully and enabled at boot, and the Paperless web server remained healthy. Anansi's installed systemd units were subsequently confirmed to match the repository, the automount was enabled and active, and the live NFSv4.2 mount resolved the Downloads link to the server with UID and GID `1000:1000`. A write test from the restricted agent session was not performed.
