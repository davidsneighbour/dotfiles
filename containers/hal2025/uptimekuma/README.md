# Uptime Kuma on HAL2025

The Compose service listens on `127.0.0.1:3020`. Tailscale Serve publishes it at `https://hal2025.trout-tortoise.ts.net:3020`. The service mounts `./data` at `/app/data`. Keep the Compose configuration in Git and the complete `data/` directory out of Git.

## Data and backups

With SQLite, `kuma.db` contains monitor configuration and monitoring history. It can also contain account credentials, authentication secrets, and notification settings. Treat the complete data directory and its backups as private. See the [database schema](https://github.com/louislam/uptime-kuma/blob/2.5.12/db/knex_init_db.js).

Back up the whole directory, including `kuma.db`, any SQLite journal files, `db-config.json` when present, and uploaded files. Do not copy only the live database file. The [upstream backup guidance](https://github.com/louislam/uptime-kuma/wiki/Migration-From-v1-To-v2) recommends stopping the service and backing up `data/`.

The existing [container backup helper](../../../bashrc/cronjobs/docker-backup.sh) stops each Compose stack, copies its complete directory with `rsync`, and starts it again. It does not exclude Git-ignored files, so ignoring `data/` does not exclude it from this backup. No separate database backup script is needed for that route.

The scheduled backup does not work at present, because its destination does not exist; see [HAL 2025](../../../configs/devices/hal2025.md#local-paperless-storage). When it works, a normal dated copy is stored under `/mnt/storage/Backup/Docker/HAL2025/uptimekuma/YYYYMMDD/data/`. Normal backups rotate according to the helper's retention setting; `--keep` copies are excluded from rotation. The running host's schedule and latest successful backup must be checked before relying on this path. Monitoring pauses while the stack is stopped.

Keep backup storage access restricted and retain another private copy on a separate device. Check database integrity and test a restore in an isolated instance before treating the backup as recoverable.

## Restore

Stop the service before replacing its data. Preserve the current directory, restore the complete backed-up `data/` with its original ownership and permissions, and start the service with the matching Compose image. Check its health, monitor configuration, and history before resuming normal use. Never run a second instance against the same live data directory.
