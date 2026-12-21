import assert from "node:assert/strict";
import { test } from "node:test";
import {
  duplicateGroups,
  resolveDuplicate,
} from "../lib/gdrive-duplicates.mjs";

const copies = [
  {
    id: "older",
    size: 378413,
    md5: "same",
    modified: "2020-02-27T05:27:58.000Z",
    dir: false,
  },
  {
    id: "newer",
    size: 378413,
    md5: "same",
    modified: "2020-03-31T02:40:57.000Z",
    dir: false,
  },
];
const group = { path: "folder/duplicate.pdf", copies };
function fixture() {
  const state = new Map(
    copies.map((copy) => [
      copy.id,
      {
        id: copy.id,
        name: "duplicate.pdf",
        size: String(copy.size),
        md5Checksum: copy.md5,
        modifiedTime: copy.modified,
        mimeType: "application/pdf",
        parents: ["parent"],
        trashed: false,
        etag: `revision-${copy.id}`,
      },
    ]),
  );
  const mutations = [];
  const request = async (id, trash = false, etag = "") => {
    const item = state.get(id);
    if (trash) {
      assert.equal(etag, item.etag);
      mutations.push(id);
      item.trashed = true;
    }
    return structuredClone(item);
  };
  return { state, mutations, request };
}

test("duplicate reports include every copy's size, checksum, ID, and modification time", () => {
  const report = duplicateGroups(
    copies.map((copy) => ({
      Path: "duplicate.pdf",
      ID: copy.id,
      Size: copy.size,
      Hashes: { md5: copy.md5 },
      ModTime: copy.modified,
      IsDir: false,
    })),
  );
  assert.equal(report.length, 1);
  assert.deepEqual(
    report[0].copies.map((copy) => [
      copy.id,
      copy.size,
      copy.md5,
      copy.modified,
    ]),
    copies.map((copy) => [copy.id, copy.size, copy.md5, copy.modified]),
  );
  assert.equal(duplicateGroups([{ Path: "one" }, { Path: "two" }]).length, 0);
});

test("only the chosen IDs are trashed; identical content does not decide which to keep", async () => {
  for (const keepId of ["older", "newer"]) {
    const { request, mutations, state } = fixture();
    await resolveDuplicate(group, keepId, request);
    assert.deepEqual(mutations, [keepId === "older" ? "newer" : "older"]);
    assert.equal(state.get(keepId).trashed, false);
  }
});

test("changed size, checksum, date, parent, or name prevents all removal", async () => {
  for (const [key, value] of [
    ["size", "1"],
    ["md5Checksum", "changed"],
    ["modifiedTime", "2026-01-01T00:00:00Z"],
    ["parents", ["different"]],
    ["name", "renamed.pdf"],
  ]) {
    const { state, request, mutations } = fixture();
    state.get("newer")[key] = value;
    await assert.rejects(
      resolveDuplicate(group, "older", request),
      /metadata changed/,
    );
    assert.deepEqual(mutations, []);
  }
});

test("invalid keep IDs, folder duplicates, and repeated IDs cannot delete anything", async () => {
  const { request, mutations } = fixture();
  await assert.rejects(
    resolveDuplicate(group, "missing", request),
    /Choose one verified/,
  );
  await assert.rejects(
    resolveDuplicate(
      { ...group, copies: copies.map((copy) => ({ ...copy, dir: true })) },
      "older",
      request,
    ),
    /manual review/,
  );
  await assert.rejects(
    resolveDuplicate(
      { ...group, copies: [copies[0], copies[0]] },
      "older",
      request,
    ),
    /Choose one verified/,
  );
  assert.deepEqual(mutations, []);
});

test("a change immediately before deletion aborts cleanup", async () => {
  const { state, request, mutations } = fixture();
  let reads = 0;
  const racing = async (...args) => {
    if (args[0] === "newer" && !args[1] && ++reads === 2)
      state.get("newer").md5Checksum = "changed";
    return request(...args);
  };
  await assert.rejects(
    resolveDuplicate(group, "older", racing),
    /changed during cleanup/,
  );
  assert.deepEqual(mutations, []);
});

test("a failed Trash write never falls back to deletion by name", async () => {
  const { request } = fixture();
  const failing = async (id, trash, etag) => {
    if (trash) throw new Error("permission denied");
    return request(id, trash, etag);
  };
  await assert.rejects(
    resolveDuplicate(group, "older", failing),
    /permission denied/,
  );
});
