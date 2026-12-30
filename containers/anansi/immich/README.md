# Immich

Local [Immich](https://immich.app/) photo and video library for `anansi`. It is private: it is available on this machine, on the local network, and on the Tailnet, but not on the public internet.

The compose file is based on `docker-compose.rootless.yml` of the Immich release. All services run as the local user (`1000:1000`), so the files stay readable for this user.

## Access

| From | Address | HTTPS by |
| --- | --- | --- |
| This machine | `http://localhost:3090` | None |
| Local network | `https://192.168.1.201:3090` or `https://anansi.local:3090` | Caddy (`proxy` service) with a `mkcert` certificate |
| Tailnet | `https://anansi.trout-tortoise.ts.net:3090` | Tailscale Serve with a publicly trusted certificate |

Prefer the Tailnet address, also at home and in the mobile app. It works from every network, and devices trust its certificate without setup.

### Tailnet

Run this once. Tailscale keeps the setting after a restart, and renews the certificate.

```bash
sudo tailscale serve --bg --https=3090 http://127.0.0.1:3090
tailscale serve status
```

To stop it, run `sudo tailscale serve --https=3090 off`. Do not use `tailscale funnel`, because it publishes the service on the public internet.

### Local network certificate

The certificate is in `data/certs`, and is signed by the `mkcert` authority of this machine. Create or renew it (it is valid for about 27 months):

```bash
mkcert -install   # once per machine, adds the authority to the trust stores
mkdir -p data/certs
mkcert -cert-file data/certs/cert.crt -key-file data/certs/cert.key 192.168.1.201 anansi.local
chmod 600 data/certs/cert.key
docker compose restart proxy
```

On another device, import `"$(mkcert -CAROOT)/rootCA.pem"` as a trusted certificate authority. Never copy `rootCA-key.pem` or `cert.key`.

If the LAN address changes, update `docker-compose.yaml` and `Caddyfile`, and then create a new certificate.

## Storage

| Path | Content |
| --- | --- |
| `/mnt/storage/Pictures` | Photos, videos, thumbnails, and the automatic database dumps (`backups/`) |
| `data/postgres` | PostgreSQL database |
| `data/models` | Downloaded machine-learning models |
| `data/cache` | Downloaded server data |
| `data/redis` | Job queue |
| `data/certs` | Certificate and key for the local network |

Immich manages the folders in `/mnt/storage/Pictures`. Do not move, rename, or delete files in them by hand. Immich does not import files that you copy into this folder; add photos through the web UI, the mobile app, or the Immich CLI.

The server does not start if `/mnt/storage/Pictures` does not exist. This prevents writes to the system disk when `/mnt/storage` is not mounted.

## First start

Create the folders before the first start. Otherwise, Docker creates the `data` folders as `root` and the services cannot write to them.

```bash
cp .env.template .env && chmod 600 .env   # then set DB_PASSWORD
mkdir -p data/{cache,certs,models,redis,postgres} /mnt/storage/Pictures
# create the local network certificate, see above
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

Immich dumps its database to `/mnt/storage/Pictures/backups` every day at 12:00 and keeps the last 14 dumps.

## Scheduled jobs

By default, Immich runs its scheduled jobs between 00:00 and 03:00. This machine is usually off at that time, and Immich does not make up for a missed run. The jobs therefore run at midday, with the database backup first:

| Job | Default | Setting |
| --- | --- | --- |
| Database backup | 02:00 | `0 12 * * *` |
| External library scan | 00:00 | `10 12 * * *` |
| Nightly tasks (clean-up, memories, quota, missing thumbnails, and faces) | 00:00 | `12:15` |
| Integrity checks (missing files, untracked files, and checksums) | 03:00 | `30 12 * * *` |

The schedule is stored in the Immich database, not in this repository. After a new installation, set these times again in the Immich administration page.
