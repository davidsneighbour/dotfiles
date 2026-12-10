/**
 * Tests for bashrc/helpers/_lib/dnb-log.ts, the shared daily logfile for
 * Node and TypeScript code. Logs go to a temporary DNB_LOG_DIR.
 */
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { DnbLogError, dnbLog, dnbLogPath } from "../_lib/dnb-log.ts";

const RULE = "#".repeat(80);

function today(): string {
  const now = new Date();
  const pad = (value: number): string => String(value).padStart(2, "0");
  return `${String(now.getFullYear())}${pad(now.getMonth() + 1)}${pad(now.getDate())}`;
}

test("dnbLog writes single-line entries and blocks to the daily file", () => {
  const root = mkdtempSync(join(tmpdir(), "dnb-log-node-"));
  try {
    // DNB_VERBOSE must not echo entries; --quiet is always passed.
    const env = { ...process.env, DNB_LOG_DIR: root, DNB_VERBOSE: "1" };
    const logPath = dnbLogPath({ env });
    assert.equal(logPath, join(root, `${today()}.log`));

    dnbLog("area/name", "success", "one line", { env });
    dnbLog("block", "error", "first\n\u001b[31msecond\u001b[0m\n", { env });

    const lines = readFileSync(logPath, "utf8").split("\n");
    assert.match(
      lines[0] ?? "",
      /^[A-Z][a-z]{2}\d{2} \d{2}:\d{2}:\d{2} success \[area\/name\] one line$/,
    );
    assert.equal(lines[1], RULE);
    assert.match(lines[2] ?? "", / error {3}\[block\] first$/);
    assert.equal(lines[3], "second");
    assert.equal(lines[4], RULE);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("dnbLog honours DNB_LOG_SUFFIX", () => {
  const root = mkdtempSync(join(tmpdir(), "dnb-log-node-"));
  try {
    const env = { ...process.env, DNB_LOG_DIR: root, DNB_LOG_SUFFIX: "big" };
    dnbLog("s", "info", "to the suffix file", { env });
    assert.match(
      readFileSync(join(root, `${today()}-big.log`), "utf8"),
      / info {4}\[s\] to the suffix file\n$/,
    );
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("dnbLog throws DnbLogError when the logfile cannot be written", () => {
  const root = mkdtempSync(join(tmpdir(), "dnb-log-node-"));
  try {
    writeFileSync(join(root, "logs"), "Not a directory");
    const env = { ...process.env, DNB_LOG_DIR: join(root, "logs") };
    assert.throws(() => dnbLog("s", "info", "x", { env }), DnbLogError);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
