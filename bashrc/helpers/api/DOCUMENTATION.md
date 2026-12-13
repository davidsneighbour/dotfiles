# `api/` documentation

This file documents every file currently present in `bashrc/helpers/api`.

Parent documentation: [`../DOCUMENTATION.md`](../DOCUMENTATION.md).

## Files

### `api/porkbun-api.ts`

Porkbun API inspector. Lists domains or gathers metadata, nameservers, DNS, forwards, glue, and SSL information for one domain.

The raw JSON goes to `porkbun-dump-*.json` in the current directory, or in the directory given with `--output-dir`. The run is logged to `~/.logs/YYYYMMDD.log` with the slug `api/porkbun`.

CLI option notes:

* --domain DOMAIN — inspect one domain.
* --list-domains — list domains visible to the API key pair.
* --output-dir DIR: directory for the JSON dump (default: current directory).
* --verbose — additional logging.
* --help — show help.

Functions/methods defined:

* `timestampNow`
* `usage`
* `parseArgs`
* `gatherDomainInfo`
* `printSummary`
* `printDomainList`
* `writeRunArtifacts`
* `main`

Requirements:

* Node.js with ts-node for the current shebang, or an equivalent TypeScript runner.
* Environment: PORKBUN_APIKEY and PORKBUN_SECKEY.
* Network access to `https://api.porkbun.com`.
