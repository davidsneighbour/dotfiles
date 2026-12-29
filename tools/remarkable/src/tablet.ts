import { randomUUID } from "node:crypto";
import {
  cpSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { ANNOTATED, sha256 } from "./local.ts";
import type { RemoteDocument, RemoteKind } from "./plan.ts";
import { must, type RunResult, run, SyncError } from "./run.ts";

const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
/** Name endings of the files that make up a document; "" is its folder. */
const PARTS = [".content", ".metadata", ".pagedata", ".pdf", ".epub", ""];
const RECORD = "\u001e";
const FIELD = "\u001f";

/** Runs a shell script on the tablet. */
export type Shell = (
  script: string,
  input?: Buffer,
  /** File descriptor for the output; without it, the output is returned. */
  output?: number,
) => RunResult;

interface Metadata {
  [name: string]: unknown;
  deleted?: boolean;
  parent: string;
  type: string;
  visibleName: string;
}

interface Item {
  metadata: Metadata;
  raw: string;
}

export interface TabletListing {
  documents: Map<string, RemoteDocument>;
  /** Folder path to identifier; the sync folder itself is "". */
  folders: Map<string, string>;
  items: Map<string, Item>;
}

export interface Upload {
  /** Path on the tablet without an extension. */
  key: string;
  kind: "epub" | "pdf" | "rmdoc";
  /** Local file to send. */
  source: string;
}

export function sshShell(host: string): Shell {
  return (script, input, output) =>
    run(
      "ssh",
      ["-o", "BatchMode=yes", "-o", "ConnectTimeout=10", host, script],
      {
        ...(input === undefined ? {} : { input }),
        ...(output === undefined ? {} : { output }),
      },
    );
}

function records(text: string): [string, string][] {
  return text
    .split(RECORD)
    .slice(1)
    .map((record) => {
      const cut = record.indexOf(FIELD);
      return [record.slice(0, cut), record.slice(cut + 1)];
    });
}

export class Tablet {
  readonly #folder: string;
  readonly #shell: Shell;
  readonly #store: string;

  constructor(
    shell: Shell,
    folder: string,
    store = "/home/root/.local/share/remarkable/xochitl",
  ) {
    this.#shell = shell;
    this.#folder = folder;
    this.#store = store;
  }

  #run(script: string, input?: Buffer, output?: number): Buffer {
    const result = this.#shell(
      `cd '${this.#store}' || exit 1\n${script}`,
      input,
      output,
    );
    if (result.status === 0) return result.stdout;
    if (result.status === 255) {
      throw new SyncError(
        `Cannot connect to the tablet. Wake it and check \`ssh remarkable\`. ${result.stderr}`,
      );
    }
    if (result.status === 3) {
      throw new SyncError(
        "The tablet content changed after the preview. Nothing was changed; run the command again.",
      );
    }
    throw new SyncError(
      `The tablet reported an error (${result.status}): ${result.stderr}`,
    );
  }

  /**
   * Check the connection. Returns false if the tablet does not answer, which
   * usually means that it is asleep. Other SSH errors stop the program.
   */
  reachable(): boolean {
    const result = this.#shell("true");
    if (result.status !== 255) return true;
    if (
      /timed? ?out|no route|unreachable|host is down|refused|reset|closed/i.test(
        result.stderr,
      )
    ) {
      return false;
    }
    throw new SyncError(`SSH cannot log in to the tablet: ${result.stderr}`);
  }

  list(): TabletListing {
    const items = new Map<string, Item>();
    const text = this.#run(
      `for f in *.metadata; do [ -f "$f" ] || continue; printf '\\036%s\\037' "\${f%.metadata}"; cat "$f"; done`,
    ).toString();
    for (const [id, raw] of records(text)) {
      if (!UUID.test(id)) continue;
      const metadata = JSON.parse(raw) as Metadata;
      if (metadata.deleted !== true) items.set(id, { metadata, raw });
    }

    const roots = [...items].filter(
      ([, { metadata }]) =>
        metadata.type === "CollectionType" &&
        metadata.parent === "" &&
        metadata.visibleName === this.#folder,
    );
    const root = roots[0];
    if (root === undefined || roots.length > 1) {
      throw new SyncError(
        `The tablet must have exactly one top-level folder "${this.#folder}"; found ${roots.length}.`,
      );
    }

    const folders = new Map([["", root[0]]]);
    const paths = new Map<string, string>();
    // The local folder for annotated copies must not mix with a tablet folder.
    const used = new Set<string>([ANNOTATED]);
    const walk = (parent: string, path: string): void => {
      const children = [...items]
        .filter(([, { metadata }]) => metadata.parent === parent)
        .sort(([a], [b]) => a.localeCompare(b));
      for (const [id, { metadata }] of children) {
        // A slash, control character, or leading dot is not usable locally.
        const name =
          metadata.visibleName
            .replace(/[/\p{Cc}]/gu, "_")
            .trim()
            // After the trim, so that " .." cannot leave the sync folder.
            .replace(/^\.+/, "_") || "Untitled";
        let key = join(path, name);
        for (let count = 2; used.has(key); count += 1) {
          key = join(path, `${name} (${count})`);
        }
        used.add(key);
        if (metadata.type === "CollectionType") {
          folders.set(key, id);
          walk(id, key);
        } else if (metadata.type === "DocumentType") {
          paths.set(id, key);
        }
      }
    };
    walk(root[0], "");
    return { documents: this.#inspect(paths), folders, items };
  }

  #inspect(paths: Map<string, string>): Map<string, RemoteDocument> {
    const documents = new Map<string, RemoteDocument>();
    if (paths.size === 0) return documents;
    const text = this.#run(
      `for u in ${[...paths.keys()].join(" ")}; do
        printf '\\036%s\\037' "$u"
        find "$u" "$u.pdf" "$u.epub" -type f 2>/dev/null | sort | while read -r f; do sha256sum "$f"; done
        printf '\\037'
        cat "$u.content"
      done`,
    ).toString();
    for (const [id, body] of records(text)) {
      const key = paths.get(id);
      if (key === undefined) continue;
      const cut = body.indexOf(FIELD);
      const content = JSON.parse(body.slice(cut + 1)) as {
        cPages?: {
          pages?: {
            deleted?: unknown;
            id: string;
            redir?: { value?: number };
          }[];
        };
        fileType?: string;
        pages?: string[];
      };
      const kind: RemoteKind =
        content.fileType === "pdf" || content.fileType === "epub"
          ? content.fileType
          : "notebook";
      const files = body
        .slice(0, cut)
        .split("\n")
        .filter((line) => line !== "")
        .map((line) => ({
          hash: line.slice(0, 64),
          name: line.slice(66).replace(id, ""),
        }))
        // An EPUB also has a PDF that the tablet generates again as needed.
        .filter(({ name }) => name.endsWith(".rm") || name === `.${kind}`);
      const strokes = files.some(({ name }) => name.endsWith(".rm"));
      const live = content.cPages?.pages?.filter(
        (page) => page.deleted === undefined,
      );
      // The tablet can write the page list later than the strokes, so it is a
      // part of the fingerprint for annotated documents too.
      const pages =
        kind === "notebook"
          ? (live?.map((page) => page.id) ?? content.pages ?? [])
          : strokes
            ? (live?.map((page) => [page.id, page.redir?.value ?? null]) ??
              content.pages ??
              [])
            : [];
      documents.set(key, {
        annotated: kind !== "notebook" && strokes,
        hash: sha256(JSON.stringify([files, pages])),
        id,
        kind,
        sourceHash: files.find(({ name }) => name === `.${kind}`)?.hash ?? "",
      });
    }
    return documents;
  }

  /**
   * Write all documents of the tablet, not only the sync folder, as a tar
   * archive. With `safe`, the user interface stops during the copy.
   */
  backup(output: number, safe: boolean): void {
    const stop = `trap '' HUP PIPE
      trap 'systemctl reset-failed xochitl; systemctl start xochitl' EXIT
      systemctl stop xochitl || exit 1\n`;
    this.#run(
      `${safe ? stop : ""}tar -cf - -C .. "$(basename "$PWD")"`,
      undefined,
      output,
    );
  }

  /** Read the PDF or EPUB source file of a document. */
  source(document: RemoteDocument): Buffer {
    return this.#run(`cat '${document.id}.${document.kind}'`);
  }

  /** Pack a document as a `.rmdoc` archive, including its handwriting. */
  archive(id: string): Buffer {
    const folder = mkdtempSync(join(tmpdir(), "remarkable-sync-"));
    try {
      const data = this.#run(
        `set --; for f in '${id}.content' '${id}.metadata' '${id}.pagedata' '${id}.pdf' '${id}.epub' '${id}'; do [ -e "$f" ] && set -- "$@" "$f"; done; tar -cf - "$@"`,
      );
      must("tar", ["-xf", "-", "-C", folder], { input: data });
      const target = join(folder, "document.rmdoc");
      refuseLinks(folder);
      const names = PARTS.map((part) => `${id}${part}`);
      must(
        "zip",
        [
          "-qrXy",
          target,
          "--",
          ...names.filter((name) => existsSync(join(folder, name))),
        ],
        { cwd: folder },
      );
      return readFileSync(target);
    } finally {
      rmSync(folder, { force: true, recursive: true });
    }
  }

  /**
   * Add documents and folders, and move others to the tablet Trash. The user
   * interface stops only for the final step, and starts again in all cases.
   */
  apply(
    listing: TabletListing,
    change: { folders: string[]; trash: string[]; uploads: Upload[] },
  ): void {
    const stage = mkdtempSync(join(tmpdir(), "remarkable-sync-"));
    const now = Date.now().toString();
    const put = (name: string, value: unknown): void => {
      writeFileSync(join(stage, name), `${JSON.stringify(value, null, 4)}\n`);
    };
    const metadata = (key: string, type: string): Record<string, unknown> => ({
      createdTime: now,
      lastModified: now,
      ...(type === "DocumentType"
        ? { lastOpened: "0", lastOpenedPage: 0 }
        : {}),
      new: false,
      parent: parentOf(key),
      pinned: false,
      source: "",
      type,
      visibleName: basename(key),
    });
    const folders = new Map(listing.folders);
    const parentOf = (key: string): string => {
      const parent = dirname(key);
      const id = folders.get(parent === "." ? "" : parent);
      if (id === undefined) throw new SyncError(`No tablet folder for ${key}.`);
      return id;
    };

    try {
      for (const folder of [...change.folders].sort()) {
        const id = randomUUID();
        put(`${id}.metadata`, metadata(folder, "CollectionType"));
        put(`${id}.content`, { tags: [] });
        folders.set(folder, id);
      }
      for (const { key, kind, source } of change.uploads) {
        const id = randomUUID();
        if (kind === "rmdoc") unpack(source, stage, id);
        else {
          cpSync(source, join(stage, `${id}.${kind}`));
          put(`${id}.content`, {
            coverPageNumber: 0,
            documentMetadata: {},
            extraMetadata: {},
            fileType: kind,
            fontName: "",
            lineHeight: -1,
            margins: 125,
            orientation: "portrait",
            pageCount: 0,
            pageTags: [],
            tags: [],
            textAlignment: "justify",
            textScale: 1,
            zoomMode: "bestFit",
          });
        }
        put(`${id}.metadata`, metadata(key, "DocumentType"));
      }
      const checks: string[] = [];
      for (const id of change.trash) {
        const item = listing.items.get(id);
        if (item === undefined) throw new SyncError(`Unknown document ${id}.`);
        checks.push(`${sha256(item.raw)}  ${id}.metadata`);
        put(`${id}.metadata`, {
          ...item.metadata,
          lastModified: now,
          parent: "trash",
        });
      }
      writeFileSync(
        join(stage, "checks"),
        checks.map((c) => `${c}\n`).join(""),
      );

      const remote = `../.remarkable-sync-${randomUUID()}`;
      const input = must("tar", [
        "--owner=0",
        "--group=0",
        "-C",
        stage,
        "-cf",
        "-",
        ".",
      ]);
      this.#run(
        `mkdir '${remote}' && tar -xf - -C '${remote}' || { rm -rf '${remote}'; exit 1; }`,
        input,
      );
      // The counter reset is needed: systemd treats more than 4 starts in 10
      // minutes as a failure and then runs the tablet's failure handler.
      this.#run(
        `trap '' HUP PIPE
        trap 'rm -rf "${remote}"; systemctl reset-failed xochitl; systemctl start xochitl' EXIT
        systemctl stop xochitl || exit 1
        [ -f '${listing.folders.get("")}.metadata' ] || exit 3
        if [ -s '${remote}/checks' ]; then sha256sum -c '${remote}/checks' >/dev/null 2>&1 || exit 3; fi
        rm '${remote}/checks'
        for f in '${remote}'/*; do [ -e "$f" ] || continue; case "$f" in *.metadata) ;; *) mv -f "$f" . || exit 1 ;; esac; done
        for f in '${remote}'/*.metadata; do [ -e "$f" ] || continue; mv -f "$f" . || exit 1; done
        sync`,
      );
    } finally {
      rmSync(stage, { force: true, recursive: true });
    }
  }
}

/** Stop if an extracted archive has anything but regular files and folders. */
function refuseLinks(folder: string): void {
  for (const item of readdirSync(folder, {
    recursive: true,
    withFileTypes: true,
  })) {
    if (!item.isFile() && !item.isDirectory()) {
      throw new SyncError(
        `The document archive contains a link or special file: ${item.name}`,
      );
    }
  }
}

/** Unpack a `.rmdoc` archive into the stage under a new identifier. */
function unpack(source: string, stage: string, id: string): void {
  const names = must("unzip", ["-Z1", source]).toString().trim().split("\n");
  const content = names.filter((name) => name.endsWith(".content"));
  const old = content[0]?.slice(0, -".content".length) ?? "";
  if (content.length !== 1 || !UUID.test(old)) {
    throw new SyncError(`${source} is not a reMarkable document archive.`);
  }
  const folder = mkdtempSync(join(tmpdir(), "remarkable-sync-"));
  try {
    must("unzip", ["-q", source, "-d", folder]);
    refuseLinks(folder);
    for (const extension of PARTS.filter((part) => part !== ".metadata")) {
      const path = join(folder, `${old}${extension}`);
      if (existsSync(path)) {
        cpSync(path, join(stage, `${id}${extension}`), { recursive: true });
      }
    }
    mkdirSync(join(stage, id), { recursive: true });
  } finally {
    rmSync(folder, { force: true, recursive: true });
  }
}
