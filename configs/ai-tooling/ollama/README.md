# Shared Ollama service

Anansi is the designated inference host for HAL2025 (`192.168.1.21`) and HAL2026 (`192.168.1.8`) at `http://192.168.1.201:11434`. Do not install models or inference servers on the Pis. The LAN addresses and endpoint were verified from both Pi hosts on 21 December 2026. The socket was installed with administrator privileges on Anansi; on a rebuild, repeat the installation below.

The native Ollama service remains on `127.0.0.1:11434` so local applications keep their existing endpoint. The [socket](ollama-lan.socket) accepts connections only on Anansi's designated LAN address and restricts remote source addresses to the two Pis and Anansi itself. The [proxy](ollama-lan.service) forwards to Ollama on loopback. This avoids a wildcard listener, exposing the API on Tailscale or changing local CLI defaults. Ollama's local API has no authentication; keep it private. No router port forwarding or cloud credentials are required.

## Install on Anansi

Install Ollama using the existing [installer](../../installs/50-ollama.sh) if missing. Confirm that the native service listens on loopback and that the host's systemd supports IP address filtering using cgroup BPF. Do not start the LAN socket if that filtering is unavailable; systemd can otherwise ignore the restrictions. Use a host firewall allowlist instead if necessary.

From this directory on Anansi, run:

```bash
sudo install -m 0644 ollama-lan.socket ollama-lan.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now ollama-lan.socket
```

Check the socket and journal for unsupported IP filtering or startup errors:

```bash
systemctl status ollama-lan.socket
sudo journalctl --unit=ollama-lan.socket --unit=ollama-lan.service --no-pager
ss -ltn '( sport = :11434 )'
curl --fail --show-error http://192.168.1.201:11434/api/version
```

If an active host firewall blocks the clients, allow TCP port 11434 from the two verified Pi addresses to `192.168.1.201` only; do not enable or replace the firewall without reviewing its other rules. A connection from Anansi’s non-allowlisted secondary LAN address timed out during verification. Test that an unrelated LAN host cannot connect after changes. If the restrictions are not effective, stop the socket immediately.

## Models and clients

Use `qwen3.5:4b` as the default model for short text tasks, categorisation and extraction. The installed quantised model is about 3.3 GB, supports vision inputs, and has an Apache 2.0 licence. On Anansi, a synthetic extraction test covering English, German and Thai documents returned all three correct records at 15.8 generated tokens per second, with about 3.4 GB of loaded memory at an 8K context and no GPU allocation. The older `qwen3:4b` returned two of three correct records at 17.2 tokens per second in the same test. These timings are illustrative rather than a comprehensive benchmark.

Ollama requires a model name per request; the local alias `default` is the stable model name for our clients, including Paperless. On a server rebuild, install the model and recreate the alias:

```bash
OLLAMA_HOST=http://127.0.0.1:11434 ollama pull qwen3.5:4b
OLLAMA_HOST=http://127.0.0.1:11434 ollama cp qwen3.5:4b default
```

Paperless also uses the separate multilingual embedding model `qwen3-embedding:0.6b` for its retrieval index. Install it alongside the generation model:

```bash
OLLAMA_HOST=http://127.0.0.1:11434 ollama pull qwen3-embedding:0.6b
```

Do not assign it to the `default` alias: the embedding and generation models serve different purposes. Paperless stores its vector index on HAL2025 and requires a rebuild after changing the embedding model. The index update runs at 03:10 Asia/Bangkok.

The alias shares the model's existing blobs. Clients can run `ollama run default` or set the API request model to `default`. To change the standard model later, pull and test a replacement before repointing the alias. Existing named models are retained so callers can choose them explicitly.

On either Pi, test the shared server and list its installed models:

```bash
curl --fail --show-error --max-time 10 http://192.168.1.201:11434/api/version
curl --fail --show-error --max-time 10 http://192.168.1.201:11434/api/tags
```

The [Bash environment partial](../../../bashrc/partials/_programs/140-ollama.sh) exports `OLLAMA_HOST` automatically on hosts using the dotfiles: Anansi uses `http://127.0.0.1:11434`; all other hosts default to `http://192.168.1.201:11434`. Login and interactive shells, and Bash SSH command sessions that source `~/.bashrc`, receive the setting. Existing non-empty overrides are preserved. No server is started by shell initialisation.

Open a new shell after updating the dotfiles, or source the partial directly in an existing session:

```bash
source ~/.dotfiles/bashrc/partials/_programs/140-ollama.sh
printf '%s\n' "$OLLAMA_HOST"
ollama list
```

The CLI must be installed if you want to use it; the Pis do not need the CLI to call the HTTP API. Use the same URL explicitly in API applications, containers and services that do not inherit the Bash environment. The socket still admits only the approved client addresses. A new host, including Dionysus, needs its verified LAN address added to the allowlist before it can connect. Keep document processing local and use model names without the cloud suffix.

See [Paperless on HAL2025](../../../containers/hal2025/paperless/README.md) for its application configuration. HAL2026 has no running AI workload at inspection; configure each future application with the shared URL.

HAL2025’s orphaned `posterboy-ollama-1` container, empty model volume, unused Ollama image and obsolete user configuration were removed on 21 December 2026 after verifying the shared endpoint. No other Posterboy containers or data volumes were removed. HAL2025 no longer listens on port 11434.

## Troubleshooting and rollback

If Anansi is shut down or suspended, the Pis cannot use its models. A refused connection indicates an unavailable listener; a timeout can indicate filtering or a network failure. Check the socket, the loopback service, the source addresses and the model list. Keep the Pi workloads independent of the workstation's availability except when performing AI requests.

Disable the LAN socket without affecting the local Ollama installation:

```bash
sudo systemctl disable --now ollama-lan.socket
sudo systemctl stop ollama-lan.service
```
