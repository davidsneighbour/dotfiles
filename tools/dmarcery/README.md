# DMARC report import

`import.sh` runs [dmarcery](https://github.com/davidsneighbour/dmarcery) to import new DMARC reports from Gmail, and posts a summary to Discord.

```bash
tools/dmarcery/import.sh --dry-run   # validate only: no import, no Discord message
tools/dmarcery/import.sh --run       # import, and post the summary
```

## Requirements

* A built dmarcery checkout in `~/github.com/davidsneighbour/dmarcery` (`npm run build`), or `DMARCERY_CLI` with the path of `dist/cli.js`.
* The mailbox settings in [`dmarcery.toml`](../../configs/workspace/dmarcery.toml), and one sign-in with `dmarc gmail-auth`.
* `curl`, `flock`, `jq`, and Node.js 24 or later. The script uses Node from `PATH`, then the nvm default. Set `DMARCERY_NODE_BIN` to use a fixed executable.
* `DISCORD_WEBHOOK_URL_NOTIFICATIONS` in `~/.env`. Without it, the import runs and no message is posted.

## Messages

A message is posted only when there are new reports or when the import fails. It shows the number of new reports, the passed and failed messages for each domain, and the import errors. If Discord does not accept a message, the script exits with status 1 and does not send that message again. The output of each run is in the daily log in `~/.logs` (slug `dmarcery/import`).

Repeated runs are safe: dmarcery skips reports that it already has. The import finds archived messages too, so reports do not need to stay in the inbox. It does not find messages in Spam or Trash. If `trash_imported` is `true` for a mailbox, the scheduled import also moves its imported messages to Trash.

## Schedule

The cron profile [`cron.yaml`](cron.yaml) runs the import two minutes after boot and every twelve hours. The startup job waits up to 30 minutes for a connection to Gmail; without a connection, the import is skipped. The main Dotbot profile includes it (see [`includes.yaml`](../../configs/dotbot/includes.yaml)). To install only these two cron entries, run this from the repository root:

```bash
dotbot --base-directory "$PWD" --config-file tools/dmarcery/cron.yaml
```

## Tests

`bash tools/dmarcery/tests/import-test.sh` uses a fake CLI and a fake `curl`. It is part of `npm run test:shell`.
