#!/usr/bin/env node

import { execFile } from "node:child_process";
import { access } from "node:fs/promises";
import path from "node:path";
import process from "node:process";
import { promisify } from "node:util";

interface ValeAlert {
  Check: string;
  Line: number;
  Message: string;
  Severity: string;
  Span: [number, number];
}

type ValeResult = Record<string, ValeAlert[]>;

interface Finding {
  alert: ValeAlert;
  file: string;
}

const SCRIPT_NAME = path.basename(process.argv[1] ?? "lint-vale.ts");
const MARKDOWN_PATHSPECS = ["*.md", "*.markdown"];
const HUNK_HEADER_PATTERN = /^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/;
const execFileAsync = promisify(execFile);

function usage(): string {
  return `
Usage:
  ${SCRIPT_NAME} [--help] [--verbose] [file...]

Runs Vale on staged Markdown files and fails only for error-level alerts on
lines that the staged changes add or change. Errors on unchanged lines are
ignored, so older errors do not block unrelated commits.
If no files are provided, the staged Markdown files are inspected.
Vale reads the files from the working tree; lint-staged hides unstaged
changes while it runs, so the line numbers match the staged content.
If Vale is not installed, the check is skipped.

Options:
  --help     Show this help output.
  --verbose  Print the inspected files and the ignored errors on unchanged lines.
`.trim();
}

async function exists(file: string): Promise<boolean> {
  try {
    await access(file);
    return true;
  } catch {
    return false;
  }
}

async function isValeInstalled(): Promise<boolean> {
  try {
    await execFileAsync("vale", ["--version"]);
    return true;
  } catch {
    return false;
  }
}

async function stagedMarkdownFiles(): Promise<string[]> {
  const { stdout } = await execFileAsync("git", [
    "diff",
    "--cached",
    "--name-only",
    "--diff-filter=ACMR",
    "-z",
    "--",
    ...MARKDOWN_PATHSPECS,
  ]);
  return stdout.split("\0").filter(Boolean);
}

/**
 * Returns the line numbers that the staged diff of a file adds or changes.
 */
async function changedLines(file: string): Promise<Set<number>> {
  const { stdout } = await execFileAsync(
    "git",
    [
      "diff",
      "--cached",
      "--unified=0",
      "--no-color",
      "--no-ext-diff",
      "--",
      file,
    ],
    { maxBuffer: 64 * 1024 * 1024 },
  );
  const lines = new Set<number>();

  for (const line of stdout.split(/\r?\n/)) {
    const match = HUNK_HEADER_PATTERN.exec(line);

    if (!match) {
      continue;
    }

    const start = Number(match[1]);
    const count = match[2] === undefined ? 1 : Number(match[2]);

    for (let offset = 0; offset < count; offset += 1) {
      lines.add(start + offset);
    }
  }

  return lines;
}

async function runVale(files: string[]): Promise<ValeResult> {
  let stdout: string;

  try {
    ({ stdout } = await execFileAsync(
      "vale",
      ["--output=JSON", "--minAlertLevel=error", "--no-exit", ...files],
      { maxBuffer: 64 * 1024 * 1024 },
    ));
  } catch (error: unknown) {
    const details =
      error instanceof Error && "stderr" in error
        ? String(error.stderr).trim() || error.message
        : String(error);
    throw new Error(
      `Vale failed: ${details}\nRun \`vale sync\` if the styles are missing.`,
    );
  }

  try {
    return JSON.parse(stdout) as ValeResult;
  } catch {
    throw new Error(
      `Vale returned output that is not JSON:\n${stdout.slice(0, 500)}`,
    );
  }
}

function formatFinding({ file, alert }: Finding): string {
  return `${file}:${String(alert.Line)}:${String(alert.Span[0])}: ${alert.Check}: ${alert.Message}`;
}

async function main(): Promise<void> {
  let verbose = false;
  const files: string[] = [];

  for (const arg of process.argv.slice(2)) {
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

  if (!(await isValeInstalled())) {
    console.error(`${SCRIPT_NAME}: vale is not installed; skipping.`);
    return;
  }

  const candidates = files.length > 0 ? files : await stagedMarkdownFiles();
  const existing: string[] = [];

  // Vale lints a path that does not exist as literal text, so skip it.
  for (const file of candidates) {
    if (await exists(file)) {
      existing.push(file);
    } else if (verbose) {
      console.error(`Skipping missing file ${file}`);
    }
  }

  if (existing.length === 0) {
    return;
  }

  if (verbose) {
    for (const file of existing) {
      console.error(`Inspecting ${file}`);
    }
  }

  const result = await runVale(existing);
  const newFindings: Finding[] = [];
  const ignoredFindings: Finding[] = [];

  for (const file of existing) {
    const alerts = result[file] ?? result[path.resolve(file)] ?? [];

    if (alerts.length === 0) {
      continue;
    }

    const lines = await changedLines(file);

    for (const alert of alerts) {
      const finding = { file, alert };

      if (lines.has(alert.Line)) {
        newFindings.push(finding);
      } else {
        ignoredFindings.push(finding);
      }
    }
  }

  if (verbose && ignoredFindings.length > 0) {
    console.error(
      `Ignored ${String(ignoredFindings.length)} Vale error(s) on unchanged lines:`,
    );
    for (const finding of ignoredFindings) {
      console.error(`  ${formatFinding(finding)}`);
    }
  }

  if (newFindings.length === 0) {
    return;
  }

  for (const finding of newFindings) {
    console.error(formatFinding(finding));
  }

  console.error(
    `\n${String(newFindings.length)} Vale error(s) on changed lines. Fix them, or add accepted words to configs/workspace/vale/vocabularies/Local/accept.txt.`,
  );
  process.exitCode = 1;
}

main().catch((error: unknown) => {
  const message =
    error instanceof Error ? error.message : `Unknown error: ${String(error)}`;
  console.error(`Error: ${message}`);
  process.exitCode = 1;
});
