# Troubleshooting

## Consumption directory is unavailable

See the [Paperless consumption mount guide](../../../configs/workspace/storage/paperless-nfs.md#troubleshooting) for checks on Anansi and HAL2025, including the legacy reverse mount and file ownership.

## Data export is failing

Run the [backup helper](backup) as `patrick` on HAL2025 with `--verbose`.
It resolves its own Compose directory, so cron does not depend on a working
directory. Check the shared daily log for `paperless/backup`.

Check the mapped identity and storage permissions:

```bash
docker compose exec -T webserver id paperless
docker compose exec -T --user 1000:1000 webserver stat -c '%a %u:%g %n' /usr/src/paperless/data /usr/src/paperless/media /usr/src/paperless/export /usr/src/paperless/consume
```

The mapped user must be able to write to all four directories. Do not delete
existing data or exports to work around a permissions issue. The ZIP exporter
does not accept `--compare-checksums`; that flag is for directory exports only.
See the [backup and recovery procedure](README.md#create-a-backup).
