# SlopTotal

Local [SlopTotal](https://github.com/pablocaeg/sloptotal) instance for `anansi`. It scores text, documents, and web pages for signs of AI-generated writing. All models run on the CPU of this machine, so scanned text does not leave it. The compose file turns off the usage telemetry of ONNX Runtime and the Hugging Face library.

## Access

Open [http://localhost:3100](http://localhost:3100). The port is bound to `127.0.0.1` only, because SlopTotal has no login: each person who can reach the port can start scans and use the API. It is not available on the local network or the Tailnet.

## Storage

| Path | Content |
| --- | --- |
| `data/models` | Downloaded models, about 10 GB. They can be downloaded again. |
| `data/reports` | SQLite database with the stored reports. SlopTotal keeps them until you delete them; set `SLOPTOTAL_RETENTION_DAYS` in `docker-compose.yaml` to delete them after a number of days. |

`bashrc/cronjobs/docker-backup.sh` copies this folder in full, including the models. Each dated backup thus uses about 10 GB more.

## First start

Create the folders before the first start. Otherwise, Docker creates them as `root` and the service cannot write to them.

```bash
mkdir -p data/{models,reports}
docker compose up -d
docker compose logs -f
```

The first start downloads the models. SlopTotal is ready when the log shows `Model preloading complete`. The health check reports `healthy` before that, because the web server starts first.

## Memory

The process shows about 10 GB of RAM while the container runs, also when it is idle. About 3 GB of this is fixed. The remainder is model files mapped from the disk, which Linux can release when other programs need memory. Stop the container to free the memory, and start it again when necessary:

```bash
docker compose stop
docker compose start
```

A stopped container stays stopped after a restart of the machine.

## API

```bash
curl --fail http://127.0.0.1:3100/health
curl --fail -X POST http://127.0.0.1:3100/api/analyze \
  -H "Content-Type: application/json" \
  -d '{"text": "Your text, 50 characters or more."}'
```

The API schema is at `http://localhost:3100/openapi.json`.

## Update

Read the [changelog](https://github.com/pablocaeg/sloptotal/blob/master/docs/CHANGELOG.md) first. Set the new version and digest in `docker-compose.yaml`, or merge the Renovate pull request, and then run:

```bash
docker compose pull
docker compose up -d
```
