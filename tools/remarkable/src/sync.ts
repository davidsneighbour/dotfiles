import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import {
  ANNOTATED,
  type LocalListing,
  listLocal,
  readState,
  removeEmptyFolder,
  retire,
  sha256,
  writeAtomic,
} from "./local.ts";
import {
  type Action,
  planDown,
  planUp,
  type RemoteDocument,
  type State,
} from "./plan.ts";
import { SyncError } from "./run.ts";
import type { Tablet, TabletListing, Upload } from "./tablet.ts";

export type Direction = "down" | "up";

export interface Plan {
  actions: Action[];
  direction: Direction;
  local: LocalListing;
  newFolders: string[];
  oldFolders: string[];
  /** Annotated copies whose document no longer exists or has no notes. */
  staleAnnotated: string[];
  state: State;
  tablet: TabletListing;
}

export interface Settings {
  folder: string;
  /** Converts the handwriting in a `.rmdoc` archive to a PDF. */
  notes: (archive: string, target: string) => void;
  render: (source: string, target: string) => void;
  /** Folder for the sync state and the replaced local files. */
  stateFolder: string;
  tablet: Tablet;
}

/** The local copies that a document with handwriting gets. */
function copyPaths(key: string, document: RemoteDocument): string[] {
  const path = join(ANNOTATED, key);
  if (document.kind === "notebook") return [`${path}.pdf`];
  return document.annotated ? [`${path}.pdf`, `${path}.rmdoc`] : [];
}

export function makePlan(
  settings: Settings,
  direction: Direction,
  force: boolean,
): Plan {
  const local = listLocal(settings.folder);
  const tablet = settings.tablet.list();
  const state = readState(join(settings.stateFolder, "state.json"));
  const tabletFolders = [...tablet.folders.keys()].filter((key) => key !== "");
  const [from, to] =
    direction === "up"
      ? [local.folders, tabletFolders]
      : [tabletFolders, local.folders];
  const actions = (direction === "up" ? planUp : planDown)(
    local.files,
    tablet.documents,
    state,
    force,
  );
  const wanted = new Set<string>();
  if (direction === "down") {
    for (const [key, document] of tablet.documents) {
      const paths = copyPaths(key, document);
      for (const path of paths) wanted.add(path);
      const action = actions.find((item) => item.key === key);
      if (
        action?.type === "same" &&
        paths.some((path) => !existsSync(join(settings.folder, path)))
      ) {
        action.type = "annotate";
      }
    }
  }
  return {
    actions,
    direction,
    local,
    newFolders: from.filter((path) => !to.includes(path)),
    oldFolders: to.filter((path) => !from.includes(path)),
    staleAnnotated:
      direction === "down"
        ? local.annotated.filter((path) => !wanted.has(path))
        : [],
    state,
    tablet,
  };
}

/** True if the plan changes files or folders on the target side. */
export function hasChanges(plan: Plan): boolean {
  return (
    plan.newFolders.length +
      plan.oldFolders.length +
      plan.staleAnnotated.length >
      0 ||
    plan.actions.some(({ type }) =>
      ["annotate", "create", "delete", "update"].includes(type),
    )
  );
}

/** Apply the plan and return warnings about copies that were not made. */
export function applyPlan(settings: Settings, plan: Plan): string[] {
  if (plan.direction === "down") return applyDown(settings, plan);
  applyUp(settings, plan);
  return [];
}

function saveState(settings: Settings, state: State): void {
  writeAtomic(
    join(settings.stateFolder, "state.json"),
    `${JSON.stringify(state, null, 2)}\n`,
  );
}

function applyUp(settings: Settings, plan: Plan): void {
  const { actions, local, tablet } = plan;
  const done = actions.filter(({ type }) => type !== "conflict");
  if (hasChanges(plan)) {
    const work = mkdtempSync(join(tmpdir(), "remarkable-sync-"));
    try {
      const uploads: Upload[] = [];
      const trash = plan.oldFolders.map(
        (path) => tablet.folders.get(path) ?? "",
      );
      for (const { key, type } of actions) {
        const document = tablet.documents.get(key);
        if ((type === "update" || type === "delete") && document) {
          trash.push(document.id);
        }
        const file = local.files.get(key);
        if ((type !== "create" && type !== "update") || !file) continue;
        const source = join(settings.folder, file.file);
        if (sha256(readFileSync(source)) !== file.hash) {
          throw new SyncError(
            `${file.file} changed after the preview. Nothing was changed; run the command again.`,
          );
        }
        if (file.kind === "md") {
          const target = join(work, `${uploads.length}.pdf`);
          settings.render(source, target);
          uploads.push({ key, kind: "pdf", source: target });
        } else uploads.push({ key, kind: file.kind, source });
      }
      settings.tablet.apply(tablet, {
        folders: plan.newFolders,
        trash,
        uploads,
      });
    } finally {
      rmSync(work, { force: true, recursive: true });
    }
  }

  const after = hasChanges(plan) ? settings.tablet.list() : tablet;
  const state = { ...plan.state };
  for (const { key, type } of done) {
    const file = local.files.get(key);
    const document = after.documents.get(key);
    if (type === "delete" || !file) delete state[key];
    else if (!document) {
      throw new SyncError(`The tablet does not list ${key} after the upload.`);
    } else if (type !== "same") {
      state[key] = {
        file: file.file,
        id: document.id,
        localHash: file.hash,
        remoteHash: document.hash,
      };
    }
  }
  saveState(settings, state);
}

function applyDown(settings: Settings, plan: Plan): string[] {
  const warnings: string[] = [];
  const { folder } = settings;
  const { local, tablet } = plan;
  const stamp = new Date().toISOString().replace(/[-:]/g, "").slice(0, 15);
  const backup = join(settings.stateFolder, "replaced", stamp);
  const state = { ...plan.state };

  for (const path of plan.newFolders) {
    mkdirSync(join(folder, path), { recursive: true });
  }
  for (const { key, type } of plan.actions) {
    const file = local.files.get(key);
    const document = tablet.documents.get(key);
    if (type === "conflict" || type === "same") continue;
    if (type === "delete") {
      if (file) retire(folder, file.file, backup);
      delete state[key];
    } else if (document) {
      let entry = { file: file?.file ?? "", localHash: file?.hash ?? "" };
      if (type === "create" || type === "update") {
        const notebook = document.kind === "notebook";
        const data = notebook
          ? settings.tablet.archive(document.id)
          : settings.tablet.source(document);
        const path = `${key}.${notebook ? "rmdoc" : document.kind}`;
        if (file) retire(folder, file.file, backup);
        // Do not replace a skipped item that has the same name.
        if (existsSync(join(folder, path))) {
          throw new SyncError(`${path} already exists locally.`);
        }
        writeAtomic(join(folder, path), data);
        entry = { file: path, localHash: sha256(data) };
      }
      const paths = copyPaths(key, document);
      if (paths.length > 0) {
        const work = mkdtempSync(join(tmpdir(), "remarkable-sync-"));
        try {
          const archive = join(work, "document.rmdoc");
          const pdf = join(work, "document.pdf");
          writeFileSync(archive, settings.tablet.archive(document.id));
          try {
            settings.notes(archive, pdf);
          } catch (error) {
            // The archive has all notes, so a missing PDF is only a warning.
            warnings.push(`No PDF for ${key}: ${(error as Error).message}`);
          }
          for (const path of paths) {
            const source = path.endsWith(".pdf") ? pdf : archive;
            retire(folder, path, backup);
            if (existsSync(source)) {
              writeAtomic(join(folder, path), readFileSync(source));
            }
          }
        } finally {
          rmSync(work, { force: true, recursive: true });
        }
      }
      state[key] = { ...entry, id: document.id, remoteHash: document.hash };
    }
    // Save after each document, so that an interruption loses nothing.
    saveState(settings, state);
  }
  for (const path of plan.staleAnnotated) {
    retire(folder, path, backup);
    let parent = dirname(path);
    while (parent !== "." && removeEmptyFolder(join(folder, parent))) {
      parent = dirname(parent);
    }
  }
  for (const path of [...plan.oldFolders].sort().reverse()) {
    removeEmptyFolder(join(folder, path));
  }
  saveState(settings, state);
  return warnings;
}
