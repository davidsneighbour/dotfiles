# Paperless on HAL2025

This Compose stack runs Paperless with SQLite and the `broker`, `gotenberg`, and `tika` helper services. The web interface is available at `http://hal2025.trout-tortoise.ts.net:3010` when the host is reachable through the private network. Storage paths and images are listed in the [host index](../INDEX.md).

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
