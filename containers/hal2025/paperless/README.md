# Paperless on HAL2025

This Compose stack runs Paperless with SQLite and the `broker`, `gotenberg`, and `tika` helper services. The web interface is available at `https://hal2025.trout-tortoise.ts.net:3010` when the host is reachable through the private network.

## Storage and backups

* The SQLite database and other Paperless data is in the named `data` volume. The `broker` service keeps its data in the named `redisdata` volume.
* Media files are in `./media`, and export output is in `./export`.
* Paperless consumes documents from `/mnt/storage/Paperless/consume`. Dotbot links `./consume` to that folder.
* The [`backup`](backup) helper backs up the stack. The host-specific Dotbot configuration runs it every two hours.

The images are pinned by digest, and `docker compose pull` fetches only the pinned digest. Merge the Renovate pull request and pull the repository before you run [`update.sh`](update.sh).

Gotenberg stays on 8.40.0, the latest compatible version verified on 21 December 2026. Paperless 3.6.2 locks its Gotenberg client to version 1.0.0 and ships a Gotenberg 8 Compose configuration. [Gotenberg 9 changes the conversion API](https://github.com/gotenberg/gotenberg/releases/tag/v9.0.0); verify Paperless client support before upgrading to that major version.

## Private HTTPS

Run [`https.sh`](https.sh) on HAL2025 to configure trusted HTTPS and check the result:

```bash
./https.sh --apply
./https.sh --check
```

The script requires access to `docker` and permission to run `sudo -n tailscale`; run `sudo -v` first if needed. It recreates only the Paperless web server, waits for its health check, and maps three private HTTPS endpoints to `http://127.0.0.1:3010`:

* `https://hal2025.trout-tortoise.ts.net:3010/dashboard`
* `https://paperless-ng.trout-tortoise.ts.net/dashboard`
* `https://paperless-ng.trout-tortoise.ts.net:3010/dashboard`

Clients must be connected to the same private network and permitted to access these endpoints. The existing `svc:paperless-ng` service must be approved in the admin console. The script preserves unrelated service mappings and saves the original proxy configuration once in the Git-ignored `data/https-serve-before.json`. Its messages use the shared daily log, with slug `paperless/https`. Use `--verbose` for extra diagnostics.

The [private HTTPS proxy](https://tailscale.com/docs/features/tailscale-serve) provisions browser-trusted certificates and renews them automatically. No self-signed certificate, local trust-store change, certificate export, or renewal cron job is required. Re-run `--apply` to recreate the proxy mappings; `--check` verifies the endpoints with the normal system trust store. The service remains private to the network; the script does not configure public access.

The tracked `docker-compose.env` sets the canonical HTTPS URL, accepted hostnames, additional trusted origins, and forwarded HTTPS header. The container binds HTTP port `3010` only on `127.0.0.1` and the existing LAN address `192.168.1.21`, leaving the mesh addresses free for HTTPS on the same port. Direct HTTP access on the existing LAN address remains available. Paperless uses HTTP locally; HTTPS terminates at the proxy. Update the explicit LAN binding and accepted host if the host's LAN address changes.

## Secret key

Paperless requires a persistent `PAPERLESS_SECRET_KEY`. Keep the value in the Git-ignored `.env` beside `docker-compose.yaml`, with file mode `0600`. Compose passes this one setting to the web server explicitly; `docker-compose.env` contains the shared non-secret settings. Compose stops with an actionable error when the key is empty or missing.

For a new installation, copy `.env.template` to `.env` and set a long, random key with a local secrets generator. For an existing installation, preserve its existing key. Never commit the real `.env` or print its contents. Back up this file privately with the application data, and retain the same key across container updates.

When replacing an old built-in default with a new key, existing login sessions and signed tokens become invalid. Users must sign in again. See the [Paperless v3 migration guide](https://docs.paperless-ngx.com/migration-v3/).

## Start and check

Run these commands from this directory on HAL2025:

```bash
docker compose config --quiet
docker compose up -d --no-deps webserver
docker compose ps
docker compose logs --tail 100 webserver
```

Use `config --quiet` to validate configuration without printing resolved secrets. A plain `docker compose restart` does not apply changed environment settings; recreate the web server with `up -d`.

See [troubleshooting](TROUBLESHOOTING.md) for export permission issues.
