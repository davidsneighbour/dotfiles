import { createHash } from "node:crypto";
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  renameSync,
  rmdirSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { dirname, extname, join } from "node:path";
import type { LocalFile, LocalKind, State } from "./plan.ts";
import { SyncError } from "./run.ts";

/** Local folder for annotated copies; never uploaded. */
export const ANNOTATED = "_annotated";

const KINDS: Record<string, LocalKind> = {
  ".epub": "epub",
  ".md": "md",
  ".pdf": "pdf",
  ".rmdoc": "rmdoc",
};

export interface LocalListing {
  annotated: string[];
  files: Map<string, LocalFile>;
  folders: string[];
  skipped: string[];
}

export function sha256(data: Buffer | string): string {
  return createHash("sha256").update(data).digest("hex");
}

/** List the supported files; the key is the path without its extension. */
export function listLocal(root: string): LocalListing {
  const listing: LocalListing = {
    annotated: [],
    files: new Map(),
    folders: [],
    skipped: [],
  };
  const walk = (folder: string, annotated: boolean): void => {
    for (const item of readdirSync(join(root, folder), {
      withFileTypes: true,
    })) {
      const path = join(folder, item.name);
      if (item.name.startsWith(".")) continue;
      if (item.isDirectory()) {
        const inside = annotated || path === ANNOTATED;
        if (!inside) listing.folders.push(path);
        walk(path, inside);
        continue;
      }
      if (annotated) {
        listing.annotated.push(path);
        continue;
      }
      const extension = extname(item.name);
      const kind = KINDS[extension.toLowerCase()];
      if (!item.isFile() || kind === undefined) {
        listing.skipped.push(path);
        continue;
      }
      const key = path.slice(0, -extension.length);
      const other = listing.files.get(key);
      if (other !== undefined) {
        throw new SyncError(
          `Two files get the same name on the tablet: ${other.file} and ${path}. Rename one of them.`,
        );
      }
      const hash = sha256(readFileSync(join(root, path)));
      listing.files.set(key, { file: path, hash, kind });
    }
  };
  walk("", false);
  return listing;
}

/** Copy a file to the backup folder, then remove it. */
export function retire(root: string, file: string, backup: string): void {
  const source = join(root, file);
  if (!existsSync(source)) return;
  const target = join(backup, file);
  mkdirSync(dirname(target), { recursive: true });
  copyFileSync(source, target);
  rmSync(source);
}

/** Write a file through a temporary name, so that it is never half written. */
export function writeAtomic(path: string, data: Buffer | string): void {
  mkdirSync(dirname(path), { recursive: true });
  const temporary = join(dirname(path), `.remarkable-sync-${process.pid}`);
  writeFileSync(temporary, data);
  renameSync(temporary, path);
}

/** Remove the folder if it is empty. */
export function removeEmptyFolder(path: string): boolean {
  if (!existsSync(path) || readdirSync(path).length > 0) return false;
  rmdirSync(path);
  return true;
}

export function readState(path: string): State {
  if (!existsSync(path)) return {};
  try {
    return JSON.parse(readFileSync(path, "utf8")) as State;
  } catch (error) {
    throw new SyncError(
      `Cannot read the sync state ${path}: ${(error as Error).message}`,
    );
  }
}
