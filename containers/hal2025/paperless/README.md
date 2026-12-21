# Paperless on HAL2025

This Compose stack runs Paperless with SQLite and the `broker`, `gotenberg`, and `tika` helper services. The web interface is available at `https://hal2025.trout-tortoise.ts.net:3010` when the host is reachable through the private network.

## Storage and backups

* The SQLite database and other Paperless data is in the named `data` volume. The `broker` service keeps its data in the named `redisdata` volume.
* Media files are in `./media`, and export output is in `./export`.
* Paperless consumes documents from `/mnt/storage/Paperless/consume`. Dotbot links `./consume` to that folder.
* The [`backup`](backup) helper creates a verified recovery bundle on the local NVMe drive. The existing host-specific cron job runs it every two hours.

### Ownership

Both `patrick` on HAL2025 and the Paperless container user use UID and GID
`1000:1000`, as configured by `USERMAP_UID` and `USERMAP_GID` in
`docker-compose.env`. The data, media, export and consumption directories must
be writable by that identity. The export and backup directories have mode
`0700`. Do not change ownership of the Redis volume.

### LAN consumption share

HAL2025 exports only its local consumption directory to Anansi using NFSv4 over the LAN. Keep `/mnt/storage/Paperless/consume` on the local NVMe filesystem. Do not restore the old reverse mount from Anansi over `/mnt/storage`.

The [NFS server configuration](nfs-server.conf) and [export definition](nfs.exports) are tracked here. See the [Paperless consumption mount guide](../../../configs/workspace/storage/paperless-nfs.md) for both hosts' installation, verification, troubleshooting and legacy mount recovery.

### Create a backup

Run as `patrick`, from any working directory:

```bash
~/.dotfiles/containers/hal2025/paperless/backup
```

The script uses Paperless's [document exporter](https://docs.paperless-ngx.com/administration/#document-exporter)
with fast DEFLATE compression, including originals, archive versions, thumbnails
and database metadata. It checks the inner ZIP and the recovery bundle before
publishing `backups/paperless-YYYYMMDDTHHMMSSZ.zip` atomically. No partial
archive appears under that name. A lock prevents overlapping runs. The script
logs success or failure to the shared daily log under `paperless/backup`.
Use `--verbose` for additional exporter diagnostics.

The recovery bundle contains:

* `documents.zip`: the native Paperless export, including the version metadata.
* `docker-compose.yaml` and `docker-compose.env`: the pinned deployment configuration.
* `.env`: the actual private deployment settings and secret key.
* `media/logo/`: the local branding files, if present.

The outer ZIP is stored without recompressing the native ZIP. Both ZIPs are
unencrypted; the export can contain confidential documents and credentials.
Keep the backup directory private and each bundle at mode `0600`. Do not
commit or share them. The old ZIP exports in `export/` are not modified
except for restricting their permissions.

The script no longer accepts custom service, target, prefix or timestamp
options because the recovery bundle has a fixed layout and destination.
It does not remove completed backups. Monitor space until Anansi has a
verified off-host copy and a retention policy is agreed. The existing schedule
is unchanged; no Anansi cron job has been installed.

### Recover from a backup

Use a fresh, empty installation with the exact Paperless version recorded in
the bundle. Never import into the running production database.

1. Extract the outer ZIP into a private directory (set `umask 077` first).
   Restore the archived Compose files and `.env` (mode `0600`). Review host
   paths, ports, canonical URLs and network configuration for the recovery host.
2. Create empty data and media storage, an empty consumption directory and an
   export directory owned by `1000:1000`. Restore `media/logo/` if included,
   and copy `documents.zip` into the new installation's `export/` directory.
3. Start the matching Compose stack with no access to production storage or
   mail services. Do not create a new administrator or consume documents before
   importing.
4. Import the data and verify documents, counts, users, metadata and search:

   ```bash
   docker compose exec -T webserver document_importer /usr/src/paperless/export/documents.zip --no-progress-bar
   ```

5. Regenerate API tokens (the native exporter does not include them), check
   mail settings and workflows before reconnecting external services, and
   restore the private HTTPS configuration separately if needed.

This is a logical recovery of Paperless, not a disk image. Redis task queues,
unconsumed inbox files, runtime logs, derived caches and the host proxy settings
are not part of the export. Search is rebuilt by the importer. Allow pending
ingestion to finish before a planned migration.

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

## Local AI suggestions and retrieval

Paperless uses Anansi's [shared Ollama service](../../../configs/ai-tooling/ollama/README.md) for AI suggestions. The tracked environment enables the native Ollama backend with the shared model alias `default` (currently `qwen3.5:4b`) at `http://192.168.1.201:11434`; no cloud key or separate inference container is needed. The retrieval-augmented generation (RAG) index uses `qwen3-embedding:0.6b` on the same LAN endpoint. Anansi performs model inference; the vector index remains in the local Paperless data volume on HAL2025.

Before recreating the web server, verify the LAN endpoint from HAL2025 and confirm the model is installed. Validate the Compose configuration and recreate only the web server as described below. From the web server container, check connectivity with:

```bash
docker compose exec -T webserver python -c 'import urllib.request; print(urllib.request.urlopen("http://192.168.1.201:11434/api/tags", timeout=10).read().decode())'
```

Review the settings under Application Configuration in the Paperless administration interface: database settings can override the environment. Test AI suggestions on a sample document before accepting them. If Anansi is unavailable, the AI request will fail; regular document consumption and classification remain independent of the language model.

### LLM index

Install the embedding model on Anansi as documented in the [Ollama model setup](../../../configs/ai-tooling/ollama/README.md). Unlike the generation model, the embedding model is explicitly named because changing it requires rebuilding the vector index. The chunk size is 1024 and the index updates daily at 03:10 local time, between the two-hour backup runs. Keep Anansi awake for the scheduled update.

The scheduler may start the initial index build immediately after enabling the embedding backend. Check the web server logs first and let any active indexing task finish. If the index is missing, or after changing the embedding model, build the index from HAL2025 during a maintenance window:

```bash
docker compose exec -T webserver document_llmindex rebuild --no-progress-bar
```

For a manual incremental update without rebuilding existing entries:

```bash
docker compose exec -T webserver document_llmindex update --no-progress-bar
```

Use a maintenance window for a full rebuild because it creates CPU load on Anansi and uses memory on HAL2025. The derived LLM index is not needed in the logical recovery ZIP; rebuild it after restoring Paperless. Check the web server logs if indexing fails. This enables similar documents and document chat with sources; verify answers against the original documents. See [Paperless AI features](https://docs.paperless-ngx.com/advanced_usage/#the-llm-index-rag-and-similar-documents).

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
