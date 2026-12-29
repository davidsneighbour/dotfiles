# Sync a reMarkable tablet

`remarkable-sync` syncs the top-level folder `Transfer` on the reMarkable 2 with `~/Documents/Remarkable` over SSH. Documents outside `Transfer` are never changed. To sync a document, move it into `Transfer` on the tablet; to keep it on the tablet only, move it out again.

SSH access is a requirement. See the [device page](../../configs/devices/remarkable.md).

## Usage

```bash
remarkable-sync up --dry-run   # show what changes on the tablet
remarkable-sync up             # make the tablet match the local folder
remarkable-sync down           # make the local folder match the tablet
```

Each command shows a preview and asks before it changes anything. `--yes` skips the question. Run `remarkable-sync --help` for all options.

The tablet goes to sleep after some time. If it does not answer, the command asks if it is on, and tries again after you confirm. Without a terminal, it stops with an error.

## Mirror rules

The target side becomes a copy of the source side: missing documents are created, changed documents are replaced, and documents that do not exist on the source side are removed.

* **Removed or replaced on the tablet:** the document moves to the tablet Trash. You can restore it there until you empty the Trash.
* **Removed or replaced locally:** the file moves to `replaced/<date>/` below `~/.local/state/remarkable-sync/`. The tool never empties this folder.
* **Conflicts:** a document that changed on the target side since the last sync is not overwritten. The command lists it as `CONFLICT` and ends with exit code 1. Sync the other direction first, or use `--force`.

A document that exists only on the target side is removed, also when it was never synced. The preview marks it as `never downloaded` or `never uploaded`. Run `down` before `up` if you added documents on the tablet.

An upload stops the user interface of the tablet for a few seconds. Do not write on the tablet during an upload.

## File types

| Local file | On the tablet | Sync down |
| --- | --- | --- |
| `.pdf`, `.epub` | The same document | The original file |
| `.md` | A PDF in the size of the tablet screen | The Markdown file stays unchanged |
| `.rmdoc` | A notebook with editable handwriting | The notebook as an `.rmdoc` archive |
| Other types | Not uploaded, listed as `skipped` | Not changed |

Handwritten notes on a PDF, an EPUB, or a PDF from Markdown are saved as an `.rmdoc` copy in `_annotated/`. This folder is not uploaded.

Two files in one folder cannot have the same name with different extensions, for example `note.md` and `note.pdf`, because the tablet does not show extensions.

Google Chrome renders the Markdown files. Front matter is removed, and raw HTML is shown as text. An image that changes does not cause a new upload; change the Markdown file too.

Handwriting is not converted to PDF or Markdown yet.

## Files

| Path | Purpose |
| --- | --- |
| `src/cli.ts` | Command, preview, and confirmation |
| `src/plan.ts` | Decides what to do with each document |
| `src/sync.ts` | Applies a plan and saves the sync state |
| `src/tablet.ts` | Reads and changes the tablet over SSH |
| `src/local.ts` | Reads and changes the local folder |
| `src/render.ts` | Converts Markdown to PDF |

The sync state is in `~/.local/state/remarkable-sync/`. If you delete it, documents that exist on both sides become conflicts, except identical PDF and EPUB files.

`npm run test:remarkable` runs the tests. They use temporary folders and a local shell, and do not contact the tablet.
