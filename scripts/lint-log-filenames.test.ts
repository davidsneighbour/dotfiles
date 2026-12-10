import assert from "node:assert/strict";
import { test } from "node:test";
import { absentYamlLines, logPathProblem } from "./lint-log-filenames.ts";

// Built from parts, so the linter does not flag this file itself.
const ROOT = ["~", ".logs"].join("/");

test("root daily logfiles are allowed", () => {
  assert.equal(logPathProblem(`${ROOT}/20261210.log`), null);
  assert.equal(logPathProblem(`${ROOT}/YYYYMMDD-polybar.log`), null);
  assert.equal(logPathProblem(`${ROOT}/$(date +%Y%m%d).log`), null);
});

test("per-script folders and undated names below the log root are flagged", () => {
  assert.match(
    logPathProblem(`${ROOT}/cron/job-$(date +%Y%m%d).log`) ?? "",
    /per-script log folder/,
  );
  assert.match(
    logPathProblem(`${ROOT}/cleanup-20261210.log`) ?? "",
    /does not start with the date/,
  );
});

test("paths outside the log root only need a date token", () => {
  assert.equal(logPathProblem("/tmp/run-20261210.log"), null);
  assert.match(
    logPathProblem(["/tmp", "run.log"].join("/")) ?? "",
    /lacks an obvious date/,
  );
  assert.equal(logPathProblem("/tmp/run-*.log"), null);
});

test("YAML entries with state: absent are skipped", () => {
  const lines = [
    "- crontab:",
    "    - state: absent",
    "      cron: '@hourly'",
    "      command: old",
    "    - id: new",
    "      command: new",
    "    - cron: '@daily'",
    "      state: absent",
    "      command: other old",
  ];
  assert.deepEqual([...absentYamlLines(lines)].sort(), [1, 2, 3, 6, 7, 8]);
});
