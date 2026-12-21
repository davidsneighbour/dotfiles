// Duplicate names need explicit per-group decisions, never an age/hash rule.
import { spawnSync } from "node:child_process";

export function duplicateGroups(items) {
  const names = new Map();
  for (const item of items) {
    const copies = names.get(item.Path) || [];
    copies.push({
      id: item.ID || "",
      size: item.Size,
      md5: item.Hashes?.md5 || "",
      modified: item.ModTime || "",
      dir: item.IsDir,
      native:
        item.MimeType?.startsWith("application/vnd.google-apps.") || false,
    });
    names.set(item.Path, copies);
  }
  return [...names]
    .filter(([, copies]) => copies.length > 1)
    .map(([path, copies]) => ({ path, copies }));
}

export class DuplicateError extends Error {
  constructor(groups, base = "") {
    super(
      "Duplicate names require your decision. No push changes have been applied.",
    );
    this.groups = groups.map((group) => ({
      ...group,
      path: base ? `${base}/${group.path}` : group.path,
    }));
  }
}

// rclone refreshes its own token. Read only this connection's configuration,
// entirely in-process; neither configuration nor token enters diagnostics.
export function driveClient() {
  const refreshed = spawnSync("rclone", ["about", "gdrive-push:", "--json"], {
    encoding: "utf8",
  });
  if (refreshed.status !== 0)
    throw new Error(
      "Cannot refresh gdrive-push authorisation. Reconnect the write remote and retry.",
    );
  const config = spawnSync("rclone", ["config", "show", "gdrive-push"], {
    encoding: "utf8",
  });
  let token;
  try {
    if (config.status !== 0) throw new Error();
    token = JSON.parse(
      config.stdout.match(/^token\s*=\s*(.+)$/m)?.[1],
    ).access_token;
    if (!token) throw new Error();
  } catch {
    throw new Error(
      "Cannot read the gdrive-push token from rclone configuration.",
    );
  }
  return async (id, trash = false, etag = "") => {
    if (!/^[A-Za-z0-9_-]+$/.test(id))
      throw new Error("Invalid Drive object ID.");
    const params = new URLSearchParams({
      supportsAllDrives: "true",
      fields: "id,name,mimeType,size,md5Checksum,modifiedTime,parents,trashed",
    });
    const response = await fetch(
      `https://www.googleapis.com/drive/v3/files/${id}?${params}`,
      {
        method: trash ? "PATCH" : "GET",
        headers: {
          Authorization: `Bearer ${token}`,
          "Content-Type": "application/json",
          ...(etag ? { "If-Match": etag } : {}),
        },
        ...(trash ? { body: JSON.stringify({ trashed: true }) } : {}),
        signal: AbortSignal.timeout(30000),
      },
    );
    if (!response.ok)
      throw new Error(
        `Drive ${trash ? "trash" : "read"} failed for ${id} (HTTP ${response.status}).`,
      );
    return {
      ...(await response.json()),
      etag: response.headers.get("etag") || "",
    };
  };
}

function unchanged(copy, actual) {
  return (
    actual.id === copy.id &&
    !actual.trashed &&
    actual.mimeType !== "application/vnd.google-apps.folder" &&
    (copy.size < 0 || String(actual.size) === String(copy.size)) &&
    (actual.md5Checksum || "") === copy.md5 &&
    Date.parse(actual.modifiedTime) === Date.parse(copy.modified)
  );
}

export async function resolveDuplicate(group, keepId, request = driveClient()) {
  if (
    group.copies.length < 2 ||
    group.copies.some((copy) => copy.dir || !copy.id) ||
    new Set(group.copies.map((copy) => copy.id)).size !== group.copies.length ||
    !group.copies.some((copy) => copy.id === keepId)
  ) {
    throw new Error(
      "Choose one verified file ID to keep. Duplicate folders need manual review.",
    );
  }
  const current = await Promise.all(
    group.copies.map((copy) => request(copy.id)),
  );
  const keep = current.find((copy) => copy.id === keepId);
  const expectedName = group.path.split("/").at(-1);
  for (const [index, actual] of current.entries()) {
    if (
      !unchanged(group.copies[index], actual) ||
      actual.name !== expectedName ||
      JSON.stringify([...(actual.parents || [])].sort()) !==
        JSON.stringify([...(keep.parents || [])].sort())
    ) {
      throw new Error(
        "Duplicate metadata changed after the review. Nothing removed; review the group again.",
      );
    }
  }
  for (const copy of group.copies.filter((copy) => copy.id !== keepId)) {
    const survivor = await request(keepId);
    const latest = await request(copy.id);
    if (
      !unchanged(
        group.copies.find((item) => item.id === keepId),
        survivor,
      ) ||
      !unchanged(copy, latest) ||
      JSON.stringify(latest.parents) !== JSON.stringify(keep.parents) ||
      latest.name !== expectedName
    ) {
      throw new Error(
        "A duplicate changed during cleanup. Stopped; earlier approved removals may have finished.",
      );
    }
    const result = await request(copy.id, true, latest.etag);
    if (!result.trashed || !(await request(copy.id)).trashed)
      throw new Error(`Could not verify Trash for ${copy.id}.`);
  }
  if (
    !unchanged(
      group.copies.find((copy) => copy.id === keepId),
      await request(keepId),
    )
  ) {
    throw new Error("Cannot verify the retained copy after duplicate cleanup.");
  }
}
