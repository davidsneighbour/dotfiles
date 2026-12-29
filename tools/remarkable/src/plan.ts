// Pure sync planning: compares both sides with the state of the last sync.

export type LocalKind = "epub" | "md" | "pdf" | "rmdoc";
export type RemoteKind = "epub" | "notebook" | "pdf";

export interface LocalFile {
  /** Path below the sync folder, with extension. */
  file: string;
  hash: string;
  kind: LocalKind;
}

export interface RemoteDocument {
  annotated: boolean;
  /** Covers the source file, the handwriting, and the notebook page order. */
  hash: string;
  id: string;
  kind: RemoteKind;
  /** Hash of the PDF or EPUB file, empty for notebooks. */
  sourceHash: string;
}

export interface StateEntry {
  file: string;
  id: string;
  localHash: string;
  remoteHash: string;
}

export type State = Record<string, StateEntry>;

export type ActionType =
  "adopt" | "annotate" | "conflict" | "create" | "delete" | "same" | "update";

export interface Action {
  key: string;
  reason: string;
  type: ActionType;
}

export type Side<T> = Map<string, T>;

function describe(
  key: string,
  local: LocalFile,
  remote: RemoteDocument,
  state: State,
): { known: boolean; localChanged: boolean; remoteChanged: boolean } {
  const entry = state[key];
  const known =
    entry !== undefined && entry.id === remote.id && entry.file === local.file;
  return {
    known,
    localChanged: known && entry.localHash !== local.hash,
    remoteChanged: known && entry.remoteHash !== remote.hash,
  };
}

function identical(local: LocalFile, remote: RemoteDocument): boolean {
  return (
    local.kind === remote.kind &&
    !remote.annotated &&
    local.hash === remote.sourceHash
  );
}

function sorted(actions: Action[]): Action[] {
  return actions.sort((a, b) => a.key.localeCompare(b.key));
}

/** Plan the changes that make the tablet folder match the local folder. */
export function planUp(
  local: Side<LocalFile>,
  remote: Side<RemoteDocument>,
  state: State,
  force: boolean,
): Action[] {
  const actions: Action[] = [];
  const add = (key: string, type: ActionType, reason = ""): void => {
    actions.push({ key, reason, type });
  };
  const clash = (key: string, reason: string): void => {
    add(key, force ? "update" : "conflict", reason);
  };

  for (const [key, file] of local) {
    const document = remote.get(key);
    if (document === undefined) {
      add(key, "create");
      continue;
    }
    const change = describe(key, file, document, state);
    if (!change.known) {
      if (identical(file, document)) add(key, "adopt");
      else clash(key, "exists on both sides, but was never synced");
    } else if (change.remoteChanged) {
      clash(key, "changed on the tablet since the last sync");
    } else {
      add(key, change.localChanged ? "update" : "same");
    }
  }
  for (const [key, document] of remote) {
    if (local.has(key)) continue;
    const entry = state[key];
    let reason = "";
    if (entry === undefined || entry.id !== document.id) {
      reason = "never downloaded";
    } else if (entry.remoteHash !== document.hash) {
      reason = "changed on the tablet since the last sync";
    }
    add(key, "delete", reason);
  }
  return sorted(actions);
}

/** Plan the changes that make the local folder match the tablet folder. */
export function planDown(
  local: Side<LocalFile>,
  remote: Side<RemoteDocument>,
  state: State,
  force: boolean,
): Action[] {
  const actions: Action[] = [];
  const add = (key: string, type: ActionType, reason = ""): void => {
    actions.push({ key, reason, type });
  };

  for (const [key, document] of remote) {
    const file = local.get(key);
    if (file === undefined) {
      add(key, "create");
      continue;
    }
    // Markdown cannot be rebuilt from its PDF, so it is never overwritten.
    const clash = (reason: string): void => {
      const locked = file.kind === "md";
      add(
        key,
        force && !locked ? "update" : "conflict",
        locked ? `${reason}; Markdown is never overwritten` : reason,
      );
    };
    const change = describe(key, file, document, state);
    if (!change.known) {
      if (identical(file, document)) add(key, "adopt");
      else clash("exists on both sides, but was never synced");
    } else if (change.localChanged) {
      clash("changed locally since the last sync");
    } else if (change.remoteChanged) {
      // The source file of a PDF or EPUB does not change; only its notes do.
      add(key, document.kind === "notebook" ? "update" : "annotate");
    } else {
      add(key, "same");
    }
  }
  for (const [key, file] of local) {
    if (remote.has(key)) continue;
    const entry = state[key];
    let reason = "";
    if (entry === undefined || entry.file !== file.file) {
      reason = "never uploaded";
    } else if (entry.localHash !== file.hash) {
      reason = "changed locally since the last sync";
    }
    add(key, "delete", reason);
  }
  return sorted(actions);
}
