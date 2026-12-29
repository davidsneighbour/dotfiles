// Runs the real tablet scripts with a local shell and a fake systemctl.
import assert from "node:assert/strict";
import {
  chmodSync,
  closeSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  openSync,
  readdirSync,
  readFileSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { markdownToHtml } from "../src/render.ts";
import { run } from "../src/run.ts";
import {
  applyPlan,
  type Direction,
  makePlan,
  type Settings,
} from "../src/sync.ts";
import { Tablet } from "../src/tablet.ts";

const ROOT = "11111111-1111-4111-8111-111111111111";
const BOOK = "22222222-2222-4222-8222-222222222222";
const PAGE = "33333333-3333-4333-8333-333333333333";
const OTHER = "44444444-4444-4444-8444-444444444444";

interface Fixture {
  calls: () => string;
  names: () => string[];
  settings: Settings;
  store: string;
  sync: (direction: Direction, force?: boolean) => Record<string, string>;
}

function fixture(body: (context: Fixture) => void): void {
  const root = mkdtempSync(join(tmpdir(), "remarkable-test-"));
  const store = join(root, "tablet/xochitl");
  const folder = join(root, "local");
  const bin = join(root, "bin");
  for (const path of [store, folder, bin]) mkdirSync(path, { recursive: true });
  const calls = join(root, "calls");
  writeFileSync(join(bin, "systemctl"), `#!/bin/sh\necho "$1" >> '${calls}'\n`);
  chmodSync(join(bin, "systemctl"), 0o755);
  writeFileSync(calls, "");
  addItem(store, ROOT, "Transfer", "CollectionType", "");
  addItem(store, OTHER, "Private", "DocumentType", "");

  const settings: Settings = {
    folder,
    notes: (archive, target) => {
      assert.equal(run("unzip", ["-tq", archive]).status, 0);
      writeFileSync(target, "NOTES");
    },
    render: (source, target) =>
      writeFileSync(target, `PDF:${readFileSync(source, "utf8")}`),
    stateFolder: join(root, "state"),
    tablet: new Tablet(
      (script, input, output) =>
        run("sh", ["-c", `PATH='${bin}':"$PATH"\n${script}`], {
          ...(input === undefined ? {} : { input }),
          ...(output === undefined ? {} : { output }),
        }),
      "Transfer",
      store,
    ),
  };
  const privateBefore = readFileSync(join(store, `${OTHER}.metadata`), "utf8");
  try {
    body({
      calls: () => readFileSync(calls, "utf8"),
      names: () => [...settings.tablet.list().documents.keys()].sort(),
      settings,
      store,
      sync: (direction, force = false) => {
        const plan = makePlan(settings, direction, force);
        applyPlan(settings, plan);
        return Object.fromEntries(plan.actions.map((a) => [a.key, a.type]));
      },
    });
    assert.equal(
      readFileSync(join(store, `${OTHER}.metadata`), "utf8"),
      privateBefore,
      "documents outside the sync folder stay unchanged",
    );
    assert.deepEqual(readdirSync(join(root, "tablet")), ["xochitl"]);
  } finally {
    rmSync(root, { force: true, recursive: true });
  }
}

function addItem(
  store: string,
  id: string,
  visibleName: string,
  type: string,
  parent: string,
): void {
  writeFileSync(
    join(store, `${id}.metadata`),
    JSON.stringify({ lastModified: "1", parent, type, visibleName }),
  );
}

function addNotebook(store: string, strokes: string): void {
  addItem(store, BOOK, "Notes", "DocumentType", ROOT);
  writeFileSync(
    join(store, `${BOOK}.content`),
    JSON.stringify({ cPages: { pages: [{ id: PAGE }] }, fileType: "notebook" }),
  );
  mkdirSync(join(store, BOOK), { recursive: true });
  writeFileSync(join(store, BOOK, `${PAGE}.rm`), strokes);
}

function parentOf(store: string, id: string): string {
  return JSON.parse(readFileSync(join(store, `${id}.metadata`), "utf8")).parent;
}

test("up creates, updates, and trashes documents in nested folders", () =>
  fixture(({ calls, names, settings, store, sync }) => {
    mkdirSync(join(settings.folder, "a/b"), { recursive: true });
    writeFileSync(join(settings.folder, "a/b/It's a $(test).pdf"), "one");
    writeFileSync(join(settings.folder, "note.md"), "# Hello");
    writeFileSync(join(settings.folder, "photo.jpg"), "skipped");
    sync("up");
    assert.deepEqual(names(), ["a/b/It's a $(test)", "note"]);
    assert.equal(calls(), "stop\nreset-failed\nstart\n");
    assert.deepEqual(Object.values(sync("up")), ["same", "same"]);
    assert.equal(calls(), "stop\nreset-failed\nstart\n", "no needless restart");

    writeFileSync(join(settings.folder, "note.md"), "# Changed");
    rmSync(join(settings.folder, "a"), { recursive: true });
    const old = settings.tablet.list();
    const result = sync("up");
    assert.deepEqual(result, {
      "a/b/It's a $(test)": "delete",
      note: "update",
    });
    assert.deepEqual(names(), ["note"]);
    for (const { id } of old.documents.values()) {
      assert.equal(parentOf(store, id), "trash");
      assert.ok(existsSync(join(store, `${id}.pdf`)), "the file is kept");
    }
    assert.deepEqual([...settings.tablet.list().folders.keys()], [""]);
  }));

test("a notebook makes the round trip with its handwriting", () =>
  fixture(({ names, settings, store, sync }) => {
    addNotebook(store, "strokes");
    assert.deepEqual(sync("down"), { Notes: "create" });
    assert.ok(existsSync(join(settings.folder, "Notes.rmdoc")));
    assert.deepEqual(sync("up"), { Notes: "same" });
    const before = settings.tablet.list().documents.get("Notes");

    addItem(store, BOOK, "Notes", "DocumentType", "trash");
    assert.deepEqual(sync("up"), { Notes: "create" });
    assert.deepEqual(names(), ["Notes"]);
    const after = settings.tablet.list().documents.get("Notes");
    assert.notEqual(after?.id, before?.id);
    assert.equal(after?.hash, before?.hash);
  }));

test("changes on the wrong side are conflicts, not losses", () =>
  fixture(({ settings, store, sync }) => {
    addNotebook(store, "first");
    sync("down");
    writeFileSync(join(store, BOOK, `${PAGE}.rm`), "second");
    assert.deepEqual(sync("up"), { Notes: "conflict" });
    assert.equal(parentOf(store, BOOK), ROOT);
    assert.deepEqual(sync("down"), { Notes: "update" });

    writeFileSync(join(settings.folder, "Notes.rmdoc"), "local edit");
    assert.deepEqual(sync("down"), { Notes: "conflict" });
    assert.deepEqual(sync("down", true), { Notes: "update" });
    const replaced = join(settings.stateFolder, "replaced");
    const kept = readdirSync(replaced, { recursive: true }).map(String);
    assert.ok(kept.some((name) => name.endsWith("Notes.rmdoc")));
  }));

test("notes on a PDF from Markdown are saved without changing the Markdown", () =>
  fixture(({ settings, store, sync }) => {
    writeFileSync(join(settings.folder, "note.md"), "# Hello");
    sync("up");
    const id = settings.tablet.list().documents.get("note")?.id ?? "";
    mkdirSync(join(store, id));
    writeFileSync(join(store, id, `${PAGE}.rm`), "ink");
    assert.deepEqual(sync("up"), { note: "conflict" });
    assert.deepEqual(sync("down"), { note: "annotate" });
    const copy = join(settings.folder, "_annotated/note.rmdoc");
    assert.ok(existsSync(copy));
    assert.equal(
      readFileSync(join(settings.folder, "note.md"), "utf8"),
      "# Hello",
    );
    assert.ok(existsSync(join(settings.folder, "_annotated/note.pdf")));
    assert.deepEqual(sync("up"), { note: "same" }, "copies are not uploaded");

    // The tablet writes the page list only when the document is closed.
    writeFileSync(
      join(store, `${id}.content`),
      JSON.stringify({ cPages: { pages: [{ id: PAGE }] }, fileType: "pdf" }),
    );
    assert.deepEqual(sync("down"), { note: "annotate" });

    addItem(store, id, "note", "DocumentType", "");
    assert.deepEqual(sync("down"), { note: "delete" });
    assert.deepEqual(readdirSync(settings.folder), []);
  }));

test("a change after the preview stops the upload and restarts the UI", () =>
  fixture(({ calls, settings, store }) => {
    addNotebook(store, "strokes");
    const plan = makePlan(settings, "up", false);
    writeFileSync(
      join(store, `${BOOK}.metadata`),
      JSON.stringify({
        lastModified: "2",
        parent: ROOT,
        type: "DocumentType",
        visibleName: "Notes",
      }),
    );
    assert.throws(() => applyPlan(settings, plan), /changed after the preview/);
    assert.equal(parentOf(store, BOOK), ROOT);
    assert.match(calls(), /start\n$/);
  }));

test("two local files with the same tablet name are refused", () =>
  fixture(({ settings }) => {
    writeFileSync(join(settings.folder, "a.md"), "");
    writeFileSync(join(settings.folder, "a.pdf"), "");
    assert.throws(() => makePlan(settings, "up", false), /same name/);
  }));

test("Markdown rendering drops front matter and escapes raw HTML", () => {
  const html = markdownToHtml(
    "---\ntitle: x\n---\n# Hi\n\n<script>1</script>\n\n| a |\n| - |\n| b |\n",
    "/tmp/a b/note.md",
  );
  assert.match(html, /<h1>Hi<\/h1>/);
  assert.match(html, /<table>/);
  assert.match(html, /<base href="file:\/\/\/tmp\/a%20b\/">/);
  assert.doesNotMatch(html, /title: x|<script>/);
});

test("a sleeping tablet is told apart from an SSH login problem", () => {
  const answer = (status: number, stderr: string): Tablet =>
    new Tablet(() => ({ status, stderr, stdout: Buffer.alloc(0) }), "Transfer");
  assert.equal(answer(0, "").reachable(), true);
  assert.equal(
    answer(255, "ssh: connect to host x port 22: No route to host").reachable(),
    false,
  );
  assert.equal(
    answer(
      255,
      "ssh: connect to host x port 22: Connection timed out",
    ).reachable(),
    false,
  );
  assert.throws(
    () => answer(255, "Host key verification failed.").reachable(),
    /cannot log in/,
  );
});

test("tablet names cannot leave the sync folder", () =>
  fixture(({ settings, store, sync }) => {
    const names = [" ..", "..", " . ", "../x", " .hidden", "_annotated"];
    for (const [index, name] of names.entries()) {
      const folder = `5555555${index}-5555-4555-8555-555555555555`;
      const document = `6666666${index}-6666-4666-8666-666666666666`;
      addItem(store, folder, name, "CollectionType", ROOT);
      addItem(store, document, name, "DocumentType", folder);
      writeFileSync(
        join(store, `${document}.content`),
        JSON.stringify({ fileType: "pdf" }),
      );
      writeFileSync(join(store, `${document}.pdf`), name);
    }
    const parent = join(settings.folder, "..");
    const before = readdirSync(parent).sort();
    sync("down");
    assert.deepEqual(
      readdirSync(parent).sort(),
      [...before, "state"].sort(),
      "only the state folder is new",
    );
    const files = readdirSync(settings.folder, { recursive: true })
      .map(String)
      .filter((name) => name.endsWith(".pdf"));
    assert.equal(files.length, names.length);
    assert.ok(files.every((name) => !/(^|\/)\./.test(name)));
    assert.ok(!existsSync(join(settings.folder, "_annotated")));
    assert.ok(Object.values(sync("up")).every((type) => type === "same"));
  }));

test("an archive with a link is refused before the tablet changes", () =>
  fixture(({ calls, names, settings, store, sync }) => {
    const work = join(settings.stateFolder, "work");
    mkdirSync(work, { recursive: true });
    writeFileSync(join(work, `${BOOK}.content`), "{}");
    symlinkSync("/etc/hostname", join(work, `${BOOK}.pdf`));
    const target = join(settings.folder, "bad.rmdoc");
    const zip = run("zip", ["-qry", target, "."], { cwd: work });
    assert.equal(zip.status, 0);
    assert.throws(() => sync("up"), /link or special file/);
    assert.equal(calls(), "");
    assert.deepEqual(names(), []);
    rmSync(target);

    addNotebook(store, "strokes");
    symlinkSync("/etc/hostname", join(store, BOOK, "link"));
    assert.throws(() => sync("down"), /link or special file/);
    assert.deepEqual(readdirSync(settings.folder), []);
  }));

test("a notebook gets a readable PDF, and a failed one is tried again", () =>
  fixture(({ settings, store, sync }) => {
    addNotebook(store, "strokes");
    const { notes } = settings;
    settings.notes = () => {
      throw new Error("no converter");
    };
    const warnings = applyPlan(settings, makePlan(settings, "down", false));
    assert.deepEqual(warnings, ["No PDF for Notes: no converter"]);
    const archive = join(settings.folder, "Notes.rmdoc");
    const before = readFileSync(archive);
    settings.notes = notes;
    assert.deepEqual(sync("down"), { Notes: "annotate" });
    assert.ok(existsSync(join(settings.folder, "_annotated/Notes.pdf")));
    assert.deepEqual(readFileSync(archive), before);
    assert.deepEqual(sync("down"), { Notes: "same" });
    assert.deepEqual(sync("up"), { Notes: "same" });
  }));

test("a backup has all documents, and safe mode restarts the UI", () =>
  fixture(({ calls, settings, store }) => {
    addNotebook(store, "strokes");
    for (const safe of [false, true]) {
      const target = join(settings.stateFolder, `${safe}.tar`);
      mkdirSync(settings.stateFolder, { recursive: true });
      const output = openSync(target, "w");
      settings.tablet.backup(output, safe);
      closeSync(output);
      const names = run("tar", ["-tf", target]).stdout.toString();
      assert.match(names, new RegExp(`xochitl/${OTHER}.metadata`));
      assert.match(names, new RegExp(`xochitl/${BOOK}/${PAGE}.rm`));
      assert.equal(calls(), safe ? "stop\nreset-failed\nstart\n" : "");
    }
  }));
