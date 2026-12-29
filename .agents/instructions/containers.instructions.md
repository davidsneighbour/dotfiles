---
applyTo: "containers/**"
---

# Docker and containers

Containers are managed via **Docker Compose**.

Rules:

* Volumes should be local to the compose file where possible
* Paths must be explicit
* No hidden bind mounts
* No reliance on Docker Desktop features
* Compose files must be readable without external context

The repository prefers *few well-structured containers* over many small ones.

Each host has its own folder below `containers/` (`anansi`, `hal2025`, `hal2026`), with one subfolder per Compose stack. Put a stack's operational notes in its `README.md`, or as comments in its compose file.

## Port allocation

* Use the `3000-3999` host-port row for locally hosted web containers whenever possible.
* Use clean `10` or `100` steps, such as `3020`, `3100`, or `3300`. Do not use in-between ports such as `3006` or `3038` without a clear operational reason.
* The compose files are the record of used ports. Before you add a stack, list the ports in use on its host, for example with `grep -rhE "^\s*- [\"']?([0-9.]+:)?[0-9]{4,5}:[0-9]+" containers/<host>/*/*compose.yaml`, and pick a clean port that is not in that list.
* On `anansi`, port `3070` is also in use, by a Tasks instance that is managed outside this repository.

## Image updates

Compose images are pinned by digest. Renovate opens pull requests for new digests and tags. `docker compose pull` fetches only the pinned digest, so merge the Renovate pull request and pull the repository before you update a stack on its host.

## Hosts

* `hal2025`: the host-specific Dotbot configuration schedules daily and weekly backups of the `containers/hal2025` stacks into `/mnt/storage/Backup/Docker/HAL2025`. This folder does not exist at present, so the backups fail until a new destination is set.
* `hal2026`: a Raspberry Pi 4 (8 GiB RAM, arm64, 4 KiB memory pages) with a 32 GB SD card. Every image must publish a `linux/arm64` variant. Check free disk space with `df -h /` before you add a stack. No backup cronjob exists for this host yet.
