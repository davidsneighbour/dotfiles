// Internal manifest planner. The Bash entry point owns locking and confirmation.
import { spawnSync } from "node:child_process";
import { lstatSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import {
  DuplicateError,
  duplicateGroups,
  resolveDuplicate,
} from "./gdrive-duplicates.mjs";

const remoteRoot = "gdrive-push:";
const flags = [
  "--drive-show-all-gdocs",
  "--drive-skip-gdocs=false",
  "--drive-skip-shortcuts=false",
  "--drive-use-trash=true",
  "--drive-import-formats=",
  "--drive-trashed-only=false",
  "--contimeout",
  "60s",
  "--timeout",
  "5m",
  "--retries",
  "1",
];

export function rclone(args, missing = false) {
  const result = spawnSync("rclone", [args[0], ...flags, ...args.slice(1)], {
    env: Object.fromEntries(
      Object.entries(process.env).filter(
        ([key]) =>
          !key.startsWith("RCLONE_") ||
          [
            "RCLONE_CONFIG",
            "RCLONE_CONFIG_PASS",
            "RCLONE_PASSWORD_COMMAND",
          ].includes(key),
      ),
    ),
    encoding: "utf8",
    maxBuffer: 128 * 1024 * 1024,
    // Do not inherit locks into the transport process.
    stdio: ["ignore", "pipe", "pipe"],
  });
  if (result.error) throw result.error;
  if (missing && [3, 4].includes(result.status)) return null;
  if (result.status !== 0) {
    throw new Error(
      `rclone ${args[0]} failed (${result.status}): ${JSON.stringify(result.stderr)}`,
    );
  }
  if (result.stderr) process.stderr.write(`${JSON.stringify(result.stderr)}\n`);
  return result.stdout;
}

function safePath(path, root = false) {
  if (root && path === "") return;
  if (
    typeof path !== "string" ||
    !path ||
    path.split("/").some((p) => !p || p === "." || p === "..") ||
    Array.from(path).some(
      (char) =>
        char.charCodeAt(0) < 32 || char.charCodeAt(0) === 127 || char === "\\",
    )
  ) {
    throw new Error(`Unsupported path: ${JSON.stringify(path)}`);
  }
}

function isNative(item) {
  return (
    !item.IsDir &&
    item.MimeType?.startsWith("application/vnd.google-apps.") &&
    item.MimeType !== "application/vnd.google-apps.shortcut"
  );
}

export function entries(items, allowNative = false) {
  const duplicates = duplicateGroups(items);
  if (duplicates.length) throw new DuplicateError(duplicates);
  const result = Object.create(null);
  for (const item of items) {
    safePath(item.Path, true);
    if (item.IsLink || (item.OrigID && item.OrigID !== item.ID)) {
      throw new Error(
        `Shortcut or symbolic link: ${JSON.stringify(item.Path)}`,
      );
    }
    const native = allowNative && isNative(item);
    if (
      !native &&
      !item.IsDir &&
      (item.MimeType?.startsWith("application/vnd.google-apps.") ||
        item.Size < 0 ||
        !item.Hashes?.md5)
    ) {
      throw new Error(
        `Native Google document or file without an MD5 checksum: ${JSON.stringify(item.Path)}. Select ordinary files or a folder without these items.`,
      );
    }
    result[item.Path] = {
      dir: item.IsDir,
      size: item.IsDir ? 0 : item.Size,
      md5: item.IsDir || native ? "" : item.Hashes.md5,
      id: item.ID || "",
      modified: item.IsDir ? "" : item.ModTime,
      ...(native ? { native: true, mime: item.MimeType } : {}),
    };
  }
  return Object.fromEntries(
    Object.entries(result).sort(([a], [b]) => a.localeCompare(b)),
  );
}

function rejectLinks(path) {
  const stat = lstatSync(path);
  if (stat.isSymbolicLink() || (!stat.isFile() && !stat.isDirectory())) {
    throw new Error(`Unsupported local item: ${JSON.stringify(path)}`);
  }
  if (stat.isDirectory())
    for (const child of readdirSync(path)) rejectLinks(join(path, child));
}

function stat(path, run) {
  const output = run(
    ["lsjson", "--stat", "--hash-type", "MD5", "--original", "--", path],
    true,
  );
  return output === null ? null : JSON.parse(output);
}

export function snapshot(path, run = rclone, local = false) {
  if (local) rejectLinks(path);
  const root = stat(path, run);
  if (!root) return {};
  const items = [{ ...root, Path: "" }];
  if (root.IsDir) {
    items.push(
      ...JSON.parse(
        run([
          "lsjson",
          "--recursive",
          "--hash-type",
          "MD5",
          "--original",
          "--",
          path,
        ]),
      ),
    );
  }
  return entries(items, !local);
}

export function buildPlan(local, remote, ignoredLocal = []) {
  const operations = [];
  const ignored = new Set(ignoredLocal);
  const nativePaths = Object.entries(remote)
    .filter(([, item]) => item.native)
    .map(([path]) => path);
  for (const [path, source] of Object.entries(local)) {
    if (ignored.has(path)) continue;
    const target = Object.hasOwn(remote, path) ? remote[path] : undefined;
    if (target?.native && !source.dir) continue;
    if (target && source.dir !== target.dir)
      throw new Error(`File/folder conflict: ${JSON.stringify(path)}`);
    if (!target) operations.push({ action: "create", path, dir: source.dir });
    else if (
      !source.dir &&
      (source.size !== target.size || source.md5 !== target.md5)
    ) {
      operations.push({ action: "update", path, dir: false });
    }
  }
  for (const [path, target] of Object.entries(remote)) {
    if (
      target.native ||
      (target.dir &&
        nativePaths.some(
          (nativePath) => path === "" || nativePath.startsWith(`${path}/`),
        ))
    )
      continue;
    if (!Object.hasOwn(local, path))
      operations.push({ action: "delete", path, dir: target.dir });
  }
  // Create parents first; upload before deleting; remove directories last.
  const rank = (op) =>
    op.action === "delete" ? (op.dir ? 3 : 2) : op.dir ? 0 : 1;
  return operations.sort(
    (a, b) =>
      rank(a) - rank(b) ||
      (a.dir && b.dir
        ? a.action === "delete"
          ? b.path.length - a.path.length
          : a.path.length - b.path.length
        : 0) ||
      a.path.localeCompare(b.path),
  );
}

function remotePath(relative, child = "") {
  return `${remoteRoot}${relative}${child ? `/${child}` : ""}`;
}

// Native objects are not round-trip files. Match their actual export names by
// object ID, and protect the .desktop links used by the mounted Drive too.
function preservation(relative, local, remote, siblings, run) {
  const directory = local[""].dir;
  const candidates = directory
    ? Object.entries(remote)
        .filter(([, item]) => item.native)
        .map(([path, item]) => ({ path, id: item.id }))
    : siblings
        .filter(isNative)
        .map((item) => ({ path: item.Path, id: item.ID }));
  if (!candidates.length) return { ignoredLocal: [], preserved: [] };
  const parent = relative.includes("/")
    ? relative.slice(0, relative.lastIndexOf("/"))
    : "";
  const base = directory ? relative : parent;
  const exported = JSON.parse(
    run([
      "lsjson",
      ...(directory ? ["--recursive"] : []),
      "--drive-show-all-gdocs=false",
      "--original",
      "--",
      `${remoteRoot}${base}`,
    ]),
  );
  const ignoredLocal = new Set();
  const preserved = [];
  for (const item of candidates) {
    safePath(item.path, directory);
    const aliases = new Set([
      `${item.path}.desktop`,
      ...exported
        .filter((entry) => entry.ID === item.id && item.id)
        .map((entry) => entry.Path),
    ]);
    const localPaths = [];
    for (const alias of aliases) {
      safePath(alias);
      const path = directory
        ? alias
        : alias === relative.split("/").at(-1)
          ? ""
          : null;
      if (path === null || !Object.hasOwn(local, path)) continue;
      if (
        local[path].dir ||
        (Object.hasOwn(remote, path) && !remote[path].native)
      ) {
        throw new Error(
          `Native document export conflicts with an ordinary item: ${JSON.stringify(alias)}`,
        );
      }
      ignoredLocal.add(path);
      localPaths.push(path);
    }
    if (
      directory ||
      localPaths.length ||
      item.path === relative.split("/").at(-1)
    ) {
      preserved.push({
        path: `${base}${base && item.path ? "/" : ""}${item.path}`,
        localPaths,
      });
    }
  }
  return { ignoredLocal: [...ignoredLocal].sort(), preserved };
}

export function plan(localPath, relative, run = rclone) {
  safePath(relative);
  const local = snapshot(localPath, run, true);
  if (!local[""])
    throw new Error(
      "The local source is missing. Push its parent folder to remove a remote item.",
    );
  // Walk each ancestor by listing its parent, so duplicate folder names
  // cannot silently select a different tree.
  const components = relative.split("/");
  const parents = [];
  let parent = "";
  let siblings;
  for (const [index, name] of components.entries()) {
    siblings = JSON.parse(
      run([
        "lsjson",
        "--hash-type",
        "MD5",
        "--original",
        "--",
        `${remoteRoot}${parent}`,
      ]),
    );
    const matching = siblings.filter((item) => item.Path === name);
    if (matching.length > 1)
      throw new DuplicateError(duplicateGroups(matching), parent);
    if (index < components.length - 1) {
      const folder = matching[0];
      if (!folder?.IsDir || (folder.OrigID && folder.OrigID !== folder.ID)) {
        throw new Error(
          "The remote parent must be an existing ordinary folder. Push an existing parent folder first.",
        );
      }
      parent = parent ? `${parent}/${name}` : name;
      parents.push({ path: parent, id: folder.ID || "" });
    }
  }
  let remote;
  try {
    remote = snapshot(remotePath(relative), run);
  } catch (error) {
    if (error instanceof DuplicateError)
      throw new DuplicateError(error.groups, relative);
    throw error;
  }
  const { ignoredLocal, preserved } = preservation(
    relative,
    local,
    remote,
    siblings,
    run,
  );
  return {
    localPath,
    relative,
    parents,
    local,
    remote,
    preserved,
    operations: buildPlan(local, remote, ignoredLocal),
  };
}

export function apply(saved, run = rclone, notify = () => {}) {
  const current = plan(saved.localPath, saved.relative, run);
  if (JSON.stringify(current) !== JSON.stringify(saved)) {
    throw new Error(
      "Files changed after the preview. Nothing applied; run gdrive-push again to review a new plan.",
    );
  }
  for (const op of saved.operations) {
    const destination = remotePath(saved.relative, op.path);
    const source = op.path ? join(saved.localPath, op.path) : saved.localPath;
    // Check the individual target again just before touching it.
    const actual = stat(destination, run);
    const expected = Object.hasOwn(saved.remote, op.path)
      ? saved.remote[op.path]
      : undefined;
    const actualEntry = actual
      ? entries([{ ...actual, Path: op.path }])[op.path]
      : undefined;
    if (JSON.stringify(actualEntry) !== JSON.stringify(expected)) {
      throw new Error(
        `Remote item changed during the push: ${JSON.stringify(destination)}. Stopped; earlier operations may have finished.`,
      );
    }
    notify(op);
    if (op.action === "delete") {
      if (op.dir) {
        // Never trash a folder that acquired new children during the push.
        const children = JSON.parse(run(["lsjson", "--", destination]));
        if (children.length)
          throw new Error(
            `Folder is no longer empty: ${JSON.stringify(destination)}`,
          );
      }
      run([op.dir ? "rmdir" : "deletefile", "--", destination]);
    } else if (op.dir) run(["mkdir", "--", destination]);
    else {
      rejectLinks(source);
      const sourceEntry = entries([{ ...stat(source, run), Path: op.path }])[
        op.path
      ];
      if (
        JSON.stringify(sourceEntry) !== JSON.stringify(saved.local[op.path])
      ) {
        throw new Error(
          `Local file changed during the push: ${JSON.stringify(source)}`,
        );
      }
      run(["copyto", "--checksum", "--", source, destination]);
    }
  }
}

async function main() {
  const [action, file, localPath, relative] = process.argv.slice(2);
  if (action === "plan") {
    const saved = plan(resolve(localPath), relative);
    writeFileSync(file, JSON.stringify(saved), { mode: 0o600 });
    for (const item of saved.preserved) {
      console.log(`preserve native ${JSON.stringify(item.path)}`);
      for (const path of item.localPaths) {
        console.log(
          `skip local      ${JSON.stringify(`${relative}${path ? `/${path}` : ""}`)}`,
        );
      }
    }
    for (const op of saved.operations) {
      console.log(
        `${op.action.padEnd(6)} ${op.dir ? "folder" : "file  "} ${JSON.stringify(`${relative}${op.path ? `/${op.path}` : ""}`)}`,
      );
    }
    console.log(`Changes: ${saved.operations.length}`);
  } else if (action === "resolve-duplicate") {
    const { group, keepId } = JSON.parse(readFileSync(file, "utf8"));
    await resolveDuplicate(group, keepId);
    console.log(`Kept ${keepId}; other approved copies moved to Trash.`);
  } else if (action === "apply") {
    apply(JSON.parse(readFileSync(file, "utf8")), rclone, (op) => {
      process.stderr.write(
        `${op.action} ${op.dir ? "folder" : "file"} ${JSON.stringify(op.path || relative || "(selected item)")}\n`,
      );
    });
  } else
    throw new Error(
      "Internal usage: gdrive-push.mjs plan|apply <manifest> [<local-path> <relative-path>]",
    );
}

if (
  process.argv[1] &&
  import.meta.url === pathToFileURL(resolve(process.argv[1])).href
) {
  try {
    await main();
  } catch (error) {
    if (error instanceof DuplicateError && process.argv[2] === "plan") {
      writeFileSync(
        `${process.argv[3]}.duplicates.json`,
        JSON.stringify(error.groups),
        { mode: 0o600 },
      );
      for (const group of error.groups) {
        console.log(
          `Duplicate path in the same folder: ${JSON.stringify(group.path)}`,
        );
        for (const copy of group.copies) {
          console.log(
            `  ID: ${copy.id || "unavailable"} | size: ${copy.size} bytes | MD5: ${copy.md5 || "unavailable"} | modified: ${copy.modified || "unavailable"} | ${copy.dir ? "folder" : "file"}`,
          );
        }
      }
    }
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
  }
}
