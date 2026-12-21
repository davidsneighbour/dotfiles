// Real rclone against two temporary local folders; never contacts Drive.
import assert from "node:assert/strict";
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import {
  apply,
  buildPlan,
  entries,
  plan,
  rclone,
} from "../lib/gdrive-push.mjs";

function fixture(fn) {
  const root = mkdtempSync(join(tmpdir(), "gdrive-push-test-"));
  const local = join(root, "local");
  const remote = join(root, "remote");
  mkdirSync(local);
  mkdirSync(remote);
  const calls = [];
  const run = (args, missing) => {
    calls.push(args);
    return rclone(
      args.map((arg) =>
        arg.startsWith("gdrive-push:") ? join(remote, arg.slice(12)) : arg,
      ),
      missing,
    );
  };
  try {
    fn({ root, local, remote, run, calls });
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
}

const file = (path, md5 = "aaa") => ({
  Path: path,
  IsDir: false,
  Size: 3,
  Hashes: { md5 },
  ModTime: "now",
});
const dir = (path) => ({ Path: path, IsDir: true });

test("complete create/update/delete plan includes empty folders and safely quoted names", () => {
  const local = entries([
    dir(""),
    file("changed", "bbb"),
    file("new file"),
    dir("empty"),
  ]);
  const remote = entries([
    dir(""),
    file("changed"),
    file("old"),
    dir("obsolete"),
  ]);
  assert.deepEqual(
    buildPlan(local, remote).map((op) => `${op.action}:${op.path}`),
    [
      "create:empty",
      "update:changed",
      "create:new file",
      "delete:old",
      "delete:obsolete",
    ],
  );
});

test("refuse duplicates, native documents, missing hashes, shortcuts, unsafe paths, and type conflicts", () => {
  for (const items of [
    [file("same"), file("same")],
    [{ ...file("doc"), MimeType: "application/vnd.google-apps.document" }],
    [{ ...file("nohash"), Hashes: {} }],
    [{ ...file("shortcut"), ID: "shortcut", OrigID: "target" }],
    [file("../outside")],
    [file("new\nline")],
    [file("a\\b")],
  ])
    assert.throws(() => entries(items));
  assert.throws(() => buildPlan(entries([dir("")]), entries([file("")])));
  assert.equal(Object.keys(entries([file("__proto__")])).length, 1);
  assert.equal(
    buildPlan(
      entries([dir(""), file("__proto__"), file("constructor")]),
      entries([dir("")]),
    ).length,
    2,
  );
});

test("preview is read-only; apply touches exactly the approved files and folders", () =>
  fixture(({ local, remote, run, calls }) => {
    mkdirSync(join(local, "scope"));
    mkdirSync(join(remote, "scope"));
    mkdirSync(join(local, "scope/empty"));
    mkdirSync(join(remote, "scope/old-dir"));
    writeFileSync(join(local, "scope/new"), "new");
    writeFileSync(join(local, "scope/changed"), "after!");
    writeFileSync(join(remote, "scope/changed"), "before");
    writeFileSync(join(remote, "scope/old-dir/old"), "old");
    const saved = plan(join(local, "scope"), "scope", run);
    assert.ok(calls.every((args) => args[0] === "lsjson"));
    assert.equal(saved.operations.length, 5);
    apply(saved, run);
    assert.equal(readFileSync(join(remote, "scope/new"), "utf8"), "new");
    assert.equal(readFileSync(join(remote, "scope/changed"), "utf8"), "after!");
    assert.ok(existsSync(join(remote, "scope/empty")));
    assert.ok(!existsSync(join(remote, "scope/old-dir")));
    assert.equal(plan(join(local, "scope"), "scope", run).operations.length, 0);
  }));

test("single file selection leaves siblings untouched and can create a missing file", () =>
  fixture(({ local, remote, run }) => {
    writeFileSync(join(local, "new"), "content");
    writeFileSync(join(remote, "sibling"), "keep");
    const saved = plan(join(local, "new"), "new", run);
    assert.deepEqual(saved.operations, [
      { action: "create", path: "", dir: false },
    ]);
    apply(saved, run);
    assert.equal(readFileSync(join(remote, "sibling"), "utf8"), "keep");
  }));

test("new folder and nested empty folders are fully listed and created", () =>
  fixture(({ local, remote, run }) => {
    mkdirSync(join(local, "new/empty"), { recursive: true });
    const saved = plan(join(local, "new"), "new", run);
    assert.equal(saved.operations.length, 2);
    apply(saved, run);
    assert.ok(existsSync(join(remote, "new/empty")));
  }));

test("local or remote changes after preview abort before any write", () => {
  for (const side of ["local", "remote"])
    fixture(({ local, remote, run, calls }) => {
      mkdirSync(join(local, "scope"));
      mkdirSync(join(remote, "scope"));
      writeFileSync(join(local, "scope/item"), "approved");
      const saved = plan(join(local, "scope"), "scope", run);
      writeFileSync(
        join(side === "local" ? local : remote, "scope/item"),
        "changed",
      );
      assert.throws(() => apply(saved, run), /changed after the preview/);
      assert.ok(calls.every((args) => args[0] === "lsjson"));
    });
});

test("per-item check stops concurrent remote replacement after whole-plan validation", () =>
  fixture(({ local, remote, run }) => {
    writeFileSync(join(local, "file"), "new");
    writeFileSync(join(remote, "file"), "old");
    const saved = plan(join(local, "file"), "file", run);
    let reads = 0;
    const racingRun = (args, missing) => {
      if (
        args[0] === "lsjson" &&
        args.includes("--stat") &&
        args.at(-1) === "gdrive-push:file"
      ) {
        reads++;
        if (reads === 2) writeFileSync(join(remote, "file"), "concurrent edit");
      }
      return run(args, missing);
    };
    assert.throws(
      () => apply(saved, racingRun),
      /Remote item changed during the push/,
    );
    assert.equal(readFileSync(join(remote, "file"), "utf8"), "concurrent edit");
  }));

test("symlinks and missing local sources are refused", () =>
  fixture(({ local, remote, run }) => {
    mkdirSync(join(local, "scope"));
    symlinkSync(remote, join(local, "scope/link"));
    assert.throws(
      () => plan(join(local, "scope"), "scope", run),
      /Unsupported local item/,
    );
    assert.throws(() => plan(join(local, "absent"), "absent", run));
  }));

test("remote read errors stop planning, and apply errors stop later operations", () =>
  fixture(({ local, run }) => {
    mkdirSync(join(local, "scope"));
    writeFileSync(join(local, "scope/file"), "new");
    assert.throws(
      () =>
        plan(join(local, "scope"), "scope", () => {
          throw new Error("offline");
        }),
      /offline/,
    );
    const saved = plan(join(local, "scope"), "scope", run);
    const writes = [];
    const failWrite = (args, missing) => {
      if (args[0] !== "lsjson") {
        writes.push(args);
        throw new Error("denied");
      }
      return run(args, missing);
    };
    assert.throws(() => apply(saved, failWrite), /denied/);
    assert.equal(writes.length, 1);
  }));

test("duplicate ancestor names and native documents in the remote tree stop planning", () =>
  fixture(({ local, remote, run, calls }) => {
    mkdirSync(join(local, "parent/scope"), { recursive: true });
    mkdirSync(join(remote, "parent/scope"), { recursive: true });
    writeFileSync(join(remote, "parent/scope/document"), "native");
    const duplicateParent = (args, missing) => {
      const output = run(args, missing);
      if (
        args[0] === "lsjson" &&
        args.at(-1) === "gdrive-push:" &&
        !args.includes("--stat")
      ) {
        const items = JSON.parse(output);
        return JSON.stringify([...items, ...items]);
      }
      return output;
    };
    assert.throws(
      () => plan(join(local, "parent/scope"), "parent/scope", duplicateParent),
      /duplicate names/,
    );
    const native = (args, missing) => {
      const output = run(args, missing);
      if (args[0] === "lsjson" && args.includes("--recursive")) {
        return JSON.stringify(
          JSON.parse(output).map((item) => ({
            ...item,
            MimeType: "application/vnd.google-apps.document",
          })),
        );
      }
      return output;
    };
    assert.throws(
      () => plan(join(local, "parent/scope"), "parent/scope", native),
      /Native Google document/,
    );
    assert.ok(calls.every((args) => args[0] === "lsjson"));
  }));

test("new children prevent deleting a previously empty remote folder", () =>
  fixture(({ local, remote, run }) => {
    mkdirSync(join(local, "scope"));
    mkdirSync(join(remote, "scope/empty"), { recursive: true });
    const saved = plan(join(local, "scope"), "scope", run);
    const addChild = (args, missing) => {
      if (
        args[0] === "lsjson" &&
        args.at(-1) === "gdrive-push:scope/empty" &&
        !args.includes("--stat")
      ) {
        writeFileSync(join(remote, "scope/empty/new"), "concurrent addition");
      }
      return run(args, missing);
    };
    assert.throws(() => apply(saved, addChild), /no longer empty/);
    assert.ok(existsSync(join(remote, "scope/empty/new")));
  }));

test("a failed upload prevents all subsequent deletions", () =>
  fixture(({ local, remote, run }) => {
    mkdirSync(join(local, "scope"));
    mkdirSync(join(remote, "scope"));
    writeFileSync(join(local, "scope/new"), "new");
    writeFileSync(join(remote, "scope/old"), "old");
    const saved = plan(join(local, "scope"), "scope", run);
    const failUpload = (args, missing) => {
      if (args[0] === "copyto") throw new Error("upload failed");
      return run(args, missing);
    };
    assert.throws(() => apply(saved, failUpload), /upload failed/);
    assert.equal(readFileSync(join(remote, "scope/old"), "utf8"), "old");
  }));
