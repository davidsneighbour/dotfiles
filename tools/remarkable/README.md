# Sync a reMarkable tablet

`remarkable-sync` syncs the top-level folder `Transfer` on the reMarkable 2 with `~/Documents/Remarkable` over SSH. Documents outside `Transfer` are never changed. To sync a document, move it into `Transfer` on the tablet; to keep it on the tablet only, move it out again.

SSH access is a requirement. See the [device page](../../configs/devices/remarkable.md).

## Usage

```bash
remarkable-sync up --dry-run   # show what changes on the tablet
remarkable-sync up             # make the tablet match the local folder
remarkable-sync down           # make the local folder match the tablet
remarkable-sync backup         # save all documents of the tablet
```

`up` and `down` show a preview and ask before they change anything. `--yes` skips the question. Run `remarkable-sync --help` for all options.

The tablet goes to sleep after some time. If it does not answer, the command asks if it is on, and tries again after you confirm. Without a terminal, it stops with an error.

## Copy files from the file manager

In GNOME Files, select files and use **Scripts > Send to reMarkable**. The script copies them to `~/Documents/Remarkable`. It does not send them to the tablet; run `remarkable-sync up` for that. The command line version is `send-to-remarkable --file <path>`.

The script accepts PDF, EPUB, Markdown, and `.rmdoc` files. It refuses folders, links, and names that are already in use, also with a different extension. Only the file itself is copied, so images that a Markdown file links to with a relative path are missing in the PDF.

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
| `.rmdoc` | A notebook with editable handwriting | The notebook as an `.rmdoc` archive, and a PDF in `_annotated/` |
| Other types | Not uploaded, listed as `skipped` | Not changed |

The folder `_annotated/` has readable copies of all handwriting. It is not uploaded.

* A notebook gets a PDF.
* A PDF, an EPUB, or a PDF from Markdown with handwritten notes gets a PDF with the notes on the pages, and an `.rmdoc` archive that keeps the notes editable. The original file stays unchanged.

Two files in one folder cannot have the same name with different extensions, for example `note.md` and `note.pdf`, because the tablet does not show extensions.

Google Chrome renders the Markdown files. Front matter is removed, and raw HTML is shown as text. An image that changes does not cause a new upload; change the Markdown file too.

## Handwriting

[`rmdocs`](https://github.com/Seb-sti1/rmdocs) draws the handwriting. `uv` runs it and downloads it at the first use, with fixed versions. The position of the strokes was compared with the page thumbnails of the tablet. Page templates, for example lines or grids, are not drawn.

If the PDF cannot be made, the command shows a warning and ends with exit code 1. The `.rmdoc` archive is still saved, and the next `down` tries the PDF again. A document that is open on the tablet can cause this, because the tablet saves the page list only when you close it.

Handwriting is not converted to text or Markdown.

## Back up the tablet

`remarkable-sync backup` saves all documents, also those outside `Transfer`, to a tar archive in `~/.local/state/remarkable-sync/backups/`. Use it before a system update of the tablet. `--safe` stops the tablet interface during the copy, so that no document changes while it is read. `--output <path>` selects another folder. Old backups are not deleted.

The archive has the internal file layout of the tablet. There is no restore command.

## Files

| Path | Purpose |
| --- | --- |
| `send-to-remarkable` | Copies files from GNOME Files to the local folder |
| `src/cli.ts` | Command, preview, and confirmation |
| `src/plan.ts` | Decides what to do with each document |
| `src/sync.ts` | Applies a plan and saves the sync state |
| `src/tablet.ts` | Reads and changes the tablet over SSH |
| `src/local.ts` | Reads and changes the local folder |
| `src/render.ts` | Converts Markdown to PDF, and starts the handwriting converter |
| `src/handwriting-to-pdf.py` | Converts an `.rmdoc` archive to a PDF |

The sync state is in `~/.local/state/remarkable-sync/`. If you delete it, documents that exist on both sides become conflicts, except identical PDF and EPUB files.

`npm run test:remarkable` runs the tests. They use temporary folders and a local shell, and do not contact the tablet.
