#!/usr/bin/env node

import { execFile } from "node:child_process";
import { realpathSync } from "node:fs";
import { readFile } from "node:fs/promises";
import path from "node:path";
import process from "node:process";
import { pathToFileURL } from "node:url";
import { promisify } from "node:util";

interface Finding {
  file: string;
  line: number;
  value: string;
  reason: string;
}

const SCRIPT_NAME = path.basename(process.argv[1] ?? "lint-log-filenames.ts");
const SUPPORTED_EXTENSIONS = new Set([
  ".bash",
  ".cjs",
  ".js",
  ".json",
  ".jsonc",
  ".mjs",
  ".sh",
  ".toml",
  ".ts",
  ".yaml",
  ".yml",
]);
const LOG_PATH_PATTERN =
  /(?:^|["'=\s])((?:~|\$\{?HOME\}?|\/var|\/tmp|\.?\/?logs?|[^"'`\s]*\.logs?)[^"'`\s]*?\/[^"'`\s]*?\.log)\b/g;
const DATE_TOKEN_PATTERN =
  /(?:YYYYMM|\d{6,8}|%[YymdHMS]|date\s+\+|\$\([^)]*date|[$][{(]?(?:DATE|NOW|TIMESTAMP|ts|day|currentDay|timestamp)\b)/i;
const LOG_ROOT_MARKER = ".logs/";
const execFileAsync = promisify(execFile);

function usage(): string {
  return `
Usage:
  ${SCRIPT_NAME} [--help] [--verbose] [file...]

Checks changed source/config files for log paths that do not follow the
shared daily logfile convention:

* a log path anywhere must contain an obvious date token;
* below ~/.logs/, only YYYYMMDD.log and YYYYMMDD-NAME.log in the root are
  allowed, not per-script folders or names that do not start with the date.

In YAML files, entries with "state: absent" (old crontab rows to remove) are
skipped. If no files are provided, the current staged and unstaged file
changes are inspected.

Options:
  --help     Show this help output.
  --verbose  Print every inspected file.
`.trim();
}

function isSupportedFile(file: string): boolean {
  return SUPPORTED_EXTENSIONS.has(path.extname(file));
}

/** Returns why a log path breaks the convention, or null when it is fine. */
export function logPathProblem(candidate: string): string | null {
  if (!candidate.endsWith(".log")) {
    return null;
  }

  if (candidate.includes("*") || candidate.includes("?")) {
    return null;
  }

  const rootIndex = candidate.lastIndexOf(LOG_ROOT_MARKER);
  if (rootIndex !== -1) {
    const name = candidate.slice(rootIndex + LOG_ROOT_MARKER.length);

    if (name.includes("/")) {
      return "per-script log folder below ~/.logs";
    }

    if (DATE_TOKEN_PATTERN.exec(name)?.index !== 0) {
      return "log name below ~/.logs does not start with the date";
    }

    return null;
  }

  return DATE_TOKEN_PATTERN.test(candidate)
    ? null
    : "static log filename lacks an obvious date token";
}

/**
 * Marks the lines of YAML list items that contain "state: absent". Each line
 * belongs to the innermost list item that contains it.
 */
export function absentYamlLines(lines: string[]): Set<number> {
  const owners: (number | null)[] = [];
  const stack: { indent: number; start: number }[] = [];
  const absentItems = new Set<number>();

  lines.forEach((line, index) => {
    if (line.trim() === "") {
      owners.push(stack.at(-1)?.start ?? null);
      return;
    }

    const indent = line.length - line.trimStart().length;
    while (stack.length > 0 && (stack.at(-1)?.indent ?? -1) >= indent) {
      stack.pop();
    }

    if (/^\s*-\s/.test(line)) {
      stack.push({ indent, start: index });
    }

    const owner = stack.at(-1)?.start ?? null;
    owners.push(owner);

    if (owner !== null && /^\s*(?:-\s+)?state:\s*absent\s*$/.test(line)) {
      absentItems.add(owner);
    }
  });

  const result = new Set<number>();
  owners.forEach((owner, index) => {
    if (owner !== null && absentItems.has(owner)) {
      result.add(index);
    }
  });

  return result;
}

async function inspectFile(file: string, verbose: boolean): Promise<Finding[]> {
  if (!isSupportedFile(file)) {
    return [];
  }

  if (verbose) {
    console.log(`Inspecting ${file}`);
  }

  const content = await readFile(file, "utf8");
  const findings: Finding[] = [];
  const lines = content.split(/\r?\n/);
  const skippedLines = /\.ya?ml$/.test(file)
    ? absentYamlLines(lines)
    : new Set<number>();

  lines.forEach((line, index) => {
    if (skippedLines.has(index)) {
      return;
    }

    for (const match of line.matchAll(LOG_PATH_PATTERN)) {
      const value = match[1];
      const reason = value ? logPathProblem(value) : null;

      if (value && reason) {
        findings.push({
          file,
          line: index + 1,
          value,
          reason,
        });
      }
    }
  });

  return findings;
}

function printFinding(finding: Finding): void {
  console.error(
    `${finding.file}:${String(finding.line)}: ${finding.reason}: ${finding.value}`,
  );
}

async function gitChangedFiles(args: string[]): Promise<string[]> {
  const { stdout } = await execFileAsync("git", args);
  return stdout
    .split(/\r?\n/)
    .map((file) => file.trim())
    .filter(Boolean);
}

async function collectDefaultFiles(): Promise<string[]> {
  const stagedFiles = await gitChangedFiles([
    "diff",
    "--cached",
    "--name-only",
    "--diff-filter=ACMR",
  ]);
  const unstagedFiles = await gitChangedFiles([
    "diff",
    "--name-only",
    "--diff-filter=ACMR",
  ]);

  return [...new Set([...stagedFiles, ...unstagedFiles])];
}

async function main(): Promise<void> {
  const args = process.argv.slice(2);
  let verbose = false;
  const files: string[] = [];

  for (const arg of args) {
    switch (arg) {
      case "--help":
        console.log(usage());
        return;

      case "--verbose":
        verbose = true;
        break;

      default:
        files.push(arg);
        break;
    }
  }

  const filesToInspect = files.length > 0 ? files : await collectDefaultFiles();

  const findings = (
    await Promise.all(filesToInspect.map((file) => inspectFile(file, verbose)))
  ).flat();

  if (findings.length === 0) {
    return;
  }

  for (const finding of findings) {
    printFinding(finding);
  }

  console.error(
    "\nWrite to the shared daily logfile ~/.logs/YYYYMMDD.log with dnb_log or dnb-log instead of a separate logfile.",
  );
  process.exitCode = 1;
}

// Node reports the real path in import.meta.url, so resolve symlinks such as
// ~/.dotfiles in the entry path too.
const entryScript = process.argv[1];
const isDirectRun =
  typeof entryScript === "string" &&
  import.meta.url ===
    pathToFileURL(realpathSync(path.resolve(entryScript))).href;

if (isDirectRun) {
  main().catch((error: unknown) => {
    const message =
      error instanceof Error
        ? error.message
        : `Unknown error: ${String(error)}`;
    console.error(`Error: ${message}`);
    process.exitCode = 1;
  });
}
