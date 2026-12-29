#!/usr/bin/env node
import {
  closeSync,
  mkdirSync,
  openSync,
  renameSync,
  rmSync,
  statSync,
} from "node:fs";
import { homedir } from "node:os";
import { join, resolve } from "node:path";
import { createInterface } from "node:readline/promises";
import { parseArgs } from "node:util";
import { markdownToPdf, notesToPdf } from "./render.ts";
import { must, SyncError } from "./run.ts";
import {
  applyPlan,
  type Direction,
  hasChanges,
  makePlan,
  type Plan,
} from "./sync.ts";
import { sshShell, Tablet } from "./tablet.ts";

const HELP = `Usage: remarkable-sync <command> [options]

Description:
  Sync one folder of the reMarkable tablet with one local folder over SSH.
  The target side becomes a mirror of the source side. A preview is shown
  first, and nothing changes before you confirm it.

Commands:
  up                     Make the tablet folder match the local folder
  down                   Make the local folder match the tablet folder
  backup                 Save all documents of the tablet in a tar archive

Options:
  -h, --help             Show help
  -n, --dry-run          Show the preview only
  -y, --yes              Apply without a question
      --force            Overwrite documents that are in conflict
      --folder <name>    Top-level tablet folder (default: Transfer)
      --host <name>      SSH host (default: remarkable)
      --local <path>     Local folder (default: ~/Documents/Remarkable)
      --output <path>    Folder for the backup (default: backups/ in
                         ~/.local/state/remarkable-sync)
      --safe             Stop the tablet interface during the backup
      --verbose          Also list unchanged documents and error details

Examples:
  remarkable-sync up --dry-run
  remarkable-sync down
  remarkable-sync backup --safe
`;

const LABELS: Record<string, string> = {
  adopt: "same",
  annotate: "notes",
  conflict: "CONFLICT",
  create: "create",
  delete: "delete",
  same: "same",
  update: "update",
};

function log(message: string): void {
  process.stderr.write(`${message}\n`);
}

function preview(plan: Plan, verbose: boolean): void {
  const line = (label: string, name: string, reason = ""): void => {
    process.stdout.write(
      `${label.padEnd(9)} ${JSON.stringify(name)}${reason ? `  (${reason})` : ""}\n`,
    );
  };
  for (const path of plan.newFolders) line("create", `${path}/`);
  for (const { key, reason, type } of plan.actions) {
    if (!verbose && (type === "same" || type === "adopt")) continue;
    line(LABELS[type] ?? type, plan.local.files.get(key)?.file ?? key, reason);
  }
  for (const path of plan.staleAnnotated) line("delete", path);
  for (const path of plan.oldFolders) line("delete", `${path}/`);
  for (const path of plan.local.skipped) {
    line("skipped", path, "file type is not supported");
  }
}

async function confirm(question: string): Promise<boolean> {
  if (!process.stdin.isTTY) {
    throw new SyncError(
      "No terminal for the confirmation. Use --yes or --dry-run.",
    );
  }
  const prompt = createInterface({
    input: process.stdin,
    output: process.stderr,
  });
  try {
    return /^y(es)?$/i.test(
      (await prompt.question(`${question} [y/N] `)).trim(),
    );
  } finally {
    prompt.close();
  }
}

/** Ask to wake the tablet until it answers or the user stops. */
async function waitForTablet(tablet: Tablet, host: string): Promise<void> {
  while (!tablet.reachable()) {
    const message = `The tablet does not answer (SSH host "${host}").`;
    if (!process.stdin.isTTY) {
      throw new SyncError(`${message} Is it on? Wake it and try again.`);
    }
    log(`${message} It is possibly asleep.`);
    if (!(await confirm("Is it on? Wake it, then answer yes to try again."))) {
      throw new SyncError("Stopped. Nothing was changed.");
    }
  }
}

/** Save the complete document store; keep the file only if it is readable. */
function backup(tablet: Tablet, folder: string, safe: boolean): void {
  mkdirSync(folder, { mode: 0o700, recursive: true });
  const stamp = new Date().toISOString().replace(/[-:]/g, "").slice(0, 15);
  const target = join(folder, `xochitl-${stamp}.tar`);
  const partial = `${target}.partial`;
  try {
    const output = openSync(partial, "wx", 0o600);
    try {
      tablet.backup(output, safe);
    } finally {
      closeSync(output);
    }
    must("tar", ["-tf", partial]);
    renameSync(partial, target);
  } finally {
    rmSync(partial, { force: true });
  }
  process.stdout.write(`${target}\n`);
  log(`Saved ${(statSync(target).size / 1e6).toFixed(1)} MB.`);
}

async function main(): Promise<number> {
  const { positionals, values } = parseArgs({
    allowPositionals: true,
    options: {
      "dry-run": { default: false, short: "n", type: "boolean" },
      folder: { default: "Transfer", type: "string" },
      force: { default: false, type: "boolean" },
      help: { default: false, short: "h", type: "boolean" },
      host: { default: "remarkable", type: "string" },
      local: {
        default: join(homedir(), "Documents/Remarkable"),
        type: "string",
      },
      output: { type: "string" },
      safe: { default: false, type: "boolean" },
      verbose: { default: false, type: "boolean" },
      yes: { default: false, short: "y", type: "boolean" },
    },
  });
  const command = positionals[0];
  if (values.help || command === undefined) {
    process.stdout.write(HELP);
    return 0;
  }
  if (!["backup", "down", "up"].includes(command) || positionals.length > 1) {
    log(`Error: unknown command: ${positionals.join(" ")}\n\n${HELP}`);
    return 2;
  }
  if (values.host.startsWith("-")) throw new SyncError("Invalid --host value.");

  const direction = command as Direction;
  const folder = resolve(values.local);
  const env: { XDG_STATE_HOME?: string } = process.env;
  const stateHome = env.XDG_STATE_HOME || join(homedir(), ".local/state");
  // One state per pair of folders, so that other targets do not mix.
  const pair = `${values.host}-${values.folder}-${folder}`;
  const settings = {
    folder,
    notes: notesToPdf,
    render: markdownToPdf,
    stateFolder: join(
      stateHome,
      "remarkable-sync",
      pair.replace(/[^\w.-]+/g, "_"),
    ),
    tablet: new Tablet(sshShell(values.host), values.folder),
  };
  await waitForTablet(settings.tablet, values.host);
  if (command === "backup") {
    backup(
      settings.tablet,
      resolve(values.output ?? join(stateHome, "remarkable-sync/backups")),
      values.safe,
    );
    return 0;
  }
  mkdirSync(folder, { recursive: true });
  const plan = makePlan(settings, direction, values.force);
  preview(plan, values.verbose);
  const conflicts = plan.actions.filter(
    ({ type }) => type === "conflict",
  ).length;
  if (conflicts > 0) {
    log(
      `${conflicts} conflict(s) stay unchanged. Sync the other direction first, or use --force.`,
    );
  }
  const target = direction === "up" ? "tablet" : "local folder";
  const code = conflicts > 0 ? 1 : 0;
  if (!hasChanges(plan)) {
    if (!values["dry-run"]) applyPlan(settings, plan);
    log(`No changes for the ${target}.`);
    return code;
  }
  if (values["dry-run"]) return code;

  const sourceEmpty =
    direction === "up"
      ? plan.local.files.size === 0
      : plan.tablet.documents.size === 0;
  if (values.yes && sourceEmpty && !values.force) {
    throw new SyncError(
      "The source folder is empty, so this deletes everything on the target. Run without --yes, or add --force.",
    );
  }
  if (
    !values.yes &&
    !(await confirm(`Apply these changes to the ${target}?`))
  ) {
    log("Cancelled. Nothing was changed.");
    return 1;
  }
  // The tablet can fall asleep while the preview is on the screen.
  await waitForTablet(settings.tablet, values.host);
  const warnings = applyPlan(settings, plan);
  for (const warning of warnings) log(`Warning: ${warning}`);
  log(
    direction === "up"
      ? "Done. Removed documents are in the tablet Trash."
      : `Done. Replaced and removed files are kept in ${join(settings.stateFolder, "replaced")}.`,
  );
  return warnings.length > 0 ? 1 : code;
}

try {
  process.exitCode = await main();
} catch (error) {
  const known = error instanceof SyncError;
  const usage =
    error instanceof TypeError &&
    "code" in error &&
    String(error.code).startsWith("ERR_PARSE_ARGS");
  log(`Error: ${(error as Error).message}`);
  if (usage) log("Run remarkable-sync --help.");
  if (!known && !usage && process.argv.includes("--verbose")) {
    log(String((error as Error).stack));
  }
  process.exitCode = usage ? 2 : 1;
}
