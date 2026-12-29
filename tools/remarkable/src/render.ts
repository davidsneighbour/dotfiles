import {
  existsSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import MarkdownIt from "markdown-it";
import { must, run, SyncError } from "./run.ts";

// The page has the size of the reMarkable 2 screen: 1404 x 1872 at 226 dpi.
const STYLE = `
@page { size: 157.8mm 210.4mm; margin: 14mm 12mm 14mm 16mm; }
body { font: 11.5pt/1.5 "Noto Serif", Georgia, serif; color: #000; margin: 0; }
h1, h2, h3, h4 { font-family: "Noto Sans", sans-serif; line-height: 1.25; break-after: avoid; }
h1 { font-size: 19pt; } h2 { font-size: 15pt; } h3 { font-size: 12.5pt; }
a { color: #000; }
code, pre { font-family: "Noto Sans Mono", monospace; font-size: 9pt; }
pre { border: 0.5pt solid #000; padding: 2mm; white-space: pre-wrap; overflow-wrap: anywhere; }
blockquote { border-left: 1.5pt solid #000; margin-left: 0; padding-left: 4mm; }
table { border-collapse: collapse; width: 100%; font-size: 10pt; }
th, td { border: 0.5pt solid #000; padding: 1mm 2mm; text-align: left; vertical-align: top; }
img { max-width: 100%; } tr, img { break-inside: avoid; }
`;

function escapeHtml(text: string): string {
  return text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll('"', "&quot;");
}

/** Convert Markdown to an HTML page. Raw HTML in the source stays text. */
export function markdownToHtml(source: string, path: string): string {
  const body = source.replace(/^---\r?\n[\s\S]*?\r?\n---\r?\n/, "");
  const base = escapeHtml(`${pathToFileURL(dirname(path)).href}/`);
  const html = new MarkdownIt({ linkify: true, typographer: true }).render(
    body,
  );
  return `<!doctype html><html><head><meta charset="utf-8"><base href="${base}"><title>${escapeHtml(basename(path, ".md"))}</title><style>${STYLE}</style></head><body>${html}</body></html>`;
}

/** Render a Markdown file as a PDF with headless Chrome. */
export function markdownToPdf(path: string, target: string): void {
  const folder = mkdtempSync(join(tmpdir(), "remarkable-sync-"));
  try {
    const page = join(folder, "page.html");
    writeFileSync(page, markdownToHtml(readFileSync(path, "utf8"), path));
    must(
      "google-chrome",
      [
        "--headless=new",
        "--disable-gpu",
        "--no-first-run",
        `--user-data-dir=${join(folder, "profile")}`,
        "--no-pdf-header-footer",
        `--print-to-pdf=${target}`,
        pathToFileURL(page).href,
      ],
      { timeout: 60_000 },
    );
    if (!existsSync(target)) {
      throw new SyncError(`Chrome did not create a PDF for ${path}.`);
    }
  } finally {
    rmSync(folder, {
      force: true,
      maxRetries: 5,
      recursive: true,
      retryDelay: 200,
    });
  }
}

const NOTES_SCRIPT = fileURLToPath(
  new URL("handwriting-to-pdf.py", import.meta.url),
);

/** Convert the handwriting in a `.rmdoc` archive to a PDF. */
export function notesToPdf(archive: string, target: string): void {
  const result = run(
    "uv",
    [
      "run",
      "--quiet",
      "--script",
      NOTES_SCRIPT,
      "--input",
      archive,
      "--output",
      target,
    ],
    { timeout: 180_000 },
  );
  if (result.status !== 0 || !existsSync(target)) {
    throw new SyncError(result.stderr.split("\n").at(-1) ?? "unknown error");
  }
}
