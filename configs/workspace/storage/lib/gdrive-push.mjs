// Internal manifest planner. The Bash entry point owns locking and confirmation.
import { spawnSync } from "node:child_process";
import { lstatSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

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

export function entries(items) {
  const result = Object.create(null);
  for (const item of items) {
    safePath(item.Path, true);
    if (Object.hasOwn(result, item.Path))
      throw new Error(`Duplicate name: ${JSON.stringify(item.Path)}`);
    if (item.IsLink || (item.OrigID && item.OrigID !== item.ID)) {
      throw new Error(
        `Shortcut or symbolic link: ${JSON.stringify(item.Path)}`,
      );
    }
    if (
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
      md5: item.IsDir ? "" : item.Hashes.md5,
      id: item.ID || "",
      modified: item.IsDir ? "" : item.ModTime,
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
  return entries(items);
}

export function buildPlan(local, remote) {
  const operations = [];
  for (const [path, source] of Object.entries(local)) {
    const target = Object.hasOwn(remote, path) ? remote[path] : undefined;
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
      run(["lsjson", "--original", "--", `${remoteRoot}${parent}`]),
    );
    const matching = siblings.filter((item) => item.Path === name);
    if (matching.length > 1)
      throw new Error(
        "The remote path has duplicate names. Resolve them in Google Drive first.",
      );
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
  const remote = snapshot(remotePath(relative), run);
  return {
    localPath,
    relative,
    parents,
    local,
    remote,
    operations: buildPlan(local, remote),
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

function main() {
  const [action, file, localPath, relative] = process.argv.slice(2);
  if (action === "plan") {
    const saved = plan(resolve(localPath), relative);
    writeFileSync(file, JSON.stringify(saved), { mode: 0o600 });
    for (const op of saved.operations) {
      console.log(
        `${op.action.padEnd(6)} ${op.dir ? "folder" : "file  "} ${JSON.stringify(`${relative}${op.path ? `/${op.path}` : ""}`)}`,
      );
    }
    console.log(`Changes: ${saved.operations.length}`);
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
    main();
  } catch (error) {
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
  }
}
