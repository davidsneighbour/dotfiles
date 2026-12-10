import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  utimesSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import {
  isActiveDailyLog,
  resolvePolicy,
  validateConfig,
} from "../logs/cleanup.ts";

const CLEANUP = fileURLToPath(new URL("../logs/cleanup.ts", import.meta.url));

const config = validateConfig({
  default: { action: "compress", keep_hours: 48 },
  rule: [
    {
      folderslug: ".",
      pattern: "*-msgvault.log",
      action: "compress",
      keep_hours: 1,
    },
    { folderslug: "cron", action: "delete", keep_hours: 24 },
    {
      folderslug: "cron/nightly",
      pattern: "*.log",
      action: "compress",
      keep_hours: 5,
    },
  ],
});

test("a root rule with a pattern matches only root files with that name", () => {
  assert.equal(
    resolvePolicy(config, ".", "20261206-msgvault.log").keep_hours,
    1,
  );
  assert.equal(resolvePolicy(config, ".", "20261206.log").keep_hours, 48);
  assert.equal(
    resolvePolicy(config, "msgvault", "20261206-msgvault.log").keep_hours,
    48,
  );
});

test("the longest folderslug wins, then a rule with a pattern", () => {
  assert.deepEqual(resolvePolicy(config, "cron", "job.log"), {
    action: "delete",
    keep_hours: 24,
  });
  assert.equal(resolvePolicy(config, "cron/nightly", "job.log").keep_hours, 5);
  assert.equal(resolvePolicy(config, "cron/other", "job.log").keep_hours, 24);
});

test("a pattern with a slash is rejected", () => {
  assert.throws(
    () =>
      validateConfig({
        default: { action: "compress", keep_hours: 1 },
        rule: [
          {
            folderslug: ".",
            pattern: "a/*.log",
            action: "delete",
            keep_hours: 1,
          },
        ],
      }),
    /rule\.pattern/,
  );
});

test("only root daily logfiles of today are active", () => {
  assert.equal(isActiveDailyLog("20261210.log", "20261210"), true);
  assert.equal(isActiveDailyLog("20261210-polybar.log", "20261210"), true);
  assert.equal(isActiveDailyLog("20261209.log", "20261210"), false);
  assert.equal(isActiveDailyLog("cron/20261210.log", "20261210"), false);
});

test("a run compresses old daily logfiles, keeps today's, and logs the run", () => {
  const root = mkdtempSync(join(tmpdir(), "log-cleanup-test-"));

  try {
    const logRoot = join(root, "logs");
    const logDir = join(root, "daily");
    mkdirSync(logRoot);
    const configPath = join(root, "config.toml");
    writeFileSync(
      configPath,
      '[default]\naction = "compress"\nkeep_hours = 48\n\n[[rule]]\nfolderslug = "."\npattern = "*-big.log"\naction = "delete"\nkeep_hours = 1\n',
    );

    const now = new Date();
    const today = [
      String(now.getFullYear()),
      String(now.getMonth() + 1).padStart(2, "0"),
      String(now.getDate()).padStart(2, "0"),
    ].join("");
    const old = new Date(now.getTime() - 72 * 60 * 60 * 1000);
    const files = {
      oldDaily: join(logRoot, "20200101.log"),
      oldBig: join(logRoot, "20200101-big.log"),
      today: join(logRoot, `${today}.log`),
    };

    for (const file of Object.values(files)) {
      writeFileSync(file, "entry\n");
      utimesSync(file, old, old);
    }

    execFileSync(
      process.execPath,
      [
        CLEANUP,
        "--config",
        configPath,
        "--log-root",
        logRoot,
        "--temp-root",
        join(root, "temp"),
      ],
      {
        env: { ...process.env, DNB_LOG_DIR: logDir, DNB_VERBOSE: "" },
        stdio: "pipe",
      },
    );

    assert.equal(existsSync(files.today), true);
    assert.equal(existsSync(files.oldDaily), false);
    assert.equal(existsSync(files.oldBig), false);
    assert.equal(existsSync(join(logRoot, "20200101.logs.tar.xz")), true);

    const entry = readFileSync(join(logDir, `${today}.log`), "utf8");
    assert.match(entry, /success \[logs\/cleanup\]/);
    assert.match(entry, /Deleting .*20200101-big\.log/);
    assert.match(
      entry,
      /Compressed 1 file\(s\) into .*20200101\.logs\.tar\.xz/,
    );
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
