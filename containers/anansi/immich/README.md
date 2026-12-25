# Immich

Local [Immich](https://immich.app/) photo and video library for `anansi`. The web UI is available only on this machine, at [http://localhost:3090](http://localhost:3090).

The compose file is based on `docker-compose.rootless.yml` of the Immich release. All services run as the local user (`1000:1000`), so the files stay readable for this user.

## Storage

| Path | Content |
| --- | --- |
| `/mnt/storage/Pictures` | Photos, videos, thumbnails, and the automatic database dumps (`backups/`) |
| `data/postgres` | PostgreSQL database |
| `data/models` | Downloaded machine-learning models |
| `data/cache` | Downloaded server data |
| `data/redis` | Job queue |

Immich manages the folders in `/mnt/storage/Pictures`. Do not move, rename, or delete files in them by hand. Immich does not import files that you copy into this folder; add photos through the web UI, the mobile app, or the Immich CLI.

The server does not start if `/mnt/storage/Pictures` does not exist. This prevents writes to the system disk when `/mnt/storage` is not mounted.

## First start

Create the folders before the first start. Otherwise, Docker creates the `data` folders as `root` and the services cannot write to them.

```bash
cp .env.template .env && chmod 600 .env   # then set DB_PASSWORD
mkdir -p data/{cache,models,redis,postgres} /mnt/storage/Pictures
docker compose up -d
```

Open [http://localhost:3090](http://localhost:3090). The first account that you register is the administrator.

PostgreSQL uses `DB_PASSWORD` only when it creates the database. A later change in `.env` does not change the password in the database.

## Update

Read the [release notes](https://github.com/immich-app/immich/releases) for breaking changes first. Keep the server and machine-learning images on the same version. Set the new versions and digests in `docker-compose.yaml`, or merge the Renovate pull request, and then run:

```bash
docker compose pull
docker compose up -d
```

## Status and logs

```bash
docker compose ps
docker compose logs -f immich-server
curl --fail http://127.0.0.1:3090/api/server/ping
```

## Backup

Back up `/mnt/storage/Pictures` and the database together. `bashrc/cronjobs/docker-backup.sh` copies this folder, including the database, but not `/mnt/storage/Pictures`.
