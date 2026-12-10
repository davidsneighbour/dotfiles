#!/usr/bin/env node

import { spawn } from "node:child_process";
import { constants as fsConstants, realpathSync } from "node:fs";
import {
  access,
  copyFile,
  mkdir,
  mkdtemp,
  readdir,
  readFile,
  rename,
  rm,
  stat,
  writeFile,
} from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import process from "node:process";
import { pathToFileURL } from "node:url";
import { parse as parseToml } from "smol-toml";
import { dnbLog } from "../_lib/dnb-log.ts";

type CleanupAction = "delete" | "compress";

interface CleanupPolicy {
  action: CleanupAction;
  keep_hours: number;
}

interface CleanupRule {
  folderslug: string;
  pattern: string;
  action: CleanupAction;
  keep_hours: number;
}

interface LocationConfig {
  name: string;
  root: string;
  pattern: string;
  action: CleanupAction;
  keep_hours: number;
  protected: boolean;
  max_depth: number;
}

interface CleanupConfig {
  default: CleanupPolicy;
  rule?: CleanupRule[];
  location?: LocationConfig[];
}

interface CliOptions {
  configPath: string;
  logRoot: string;
  tempRoot: string;
  verbose: boolean;
  dryRun: boolean;
  allowProtected: boolean;
  help: boolean;
}

interface CandidateFile {
  absolutePath: string;
  relativePath: string;
  folderSlug: string;
  basename: string;
  size: number;
  mtimeMs: number;
  archiveDay: string;
}

interface TaskLog {
  lines: string[];
  warnings: number;
}

interface RunStats {
  deleted: number;
  compressed: number;
  skipped: number;
  archivesUpdated: number;
}

const SCRIPT_NAME = path.basename(process.argv[1] ?? "cleanup-logs.ts");
const DEFAULT_CONFIG_PATH = path.join(
  os.homedir(),
  ".config",
  "log-cleanup",
  "config.toml",
);
const DEFAULT_LOG_ROOT = path.join(os.homedir(), ".logs");
const DEFAULT_TEMP_ROOT = path.join(os.homedir(), ".temp", "logcleanup");
const HOUR_IN_MS = 60 * 60 * 1000;
const LOG_SLUG = "logs/cleanup";
const DAILY_LOG_PATTERN = /^(\d{8})(?:-[^/]+)?\.log$/;

function printHelp(): void {
  console.log(
    `
Usage:
  ${SCRIPT_NAME} [--config <path>] [--log-root <path>] [--temp-root <path>] [--verbose] [--dry-run] [--allow-protected] [--help]

Options:
  --config <path>    Path to TOML configuration file.
                     Default: ${DEFAULT_CONFIG_PATH}
  --log-root <path>  Root log directory (matches *.log files). The shared
                     daily logfiles of today (YYYYMMDD.log and
                     YYYYMMDD-NAME.log in the root) are never touched.
                     Default: ${DEFAULT_LOG_ROOT}
  --temp-root <path> Temporary working directory.
                     Default: ${DEFAULT_TEMP_ROOT}
  --verbose          Enable verbose output.
                     Also enabled if DNB_VERBOSE=1|true|yes|on
  --dry-run          Show what would happen without changing files.
  --allow-protected  Also act on [[location]] entries marked protected = true.
                     Without this flag, protected locations are only reported.
  --help             Show this help.

Config format:
  [default]
  action = "compress"
  keep_hours = 48

  [[rule]]
  folderslug = "desktop"
  action = "compress"
  keep_hours = 24

  [[rule]]
  folderslug = "services/nginx"
  action = "delete"
  keep_hours = 72

  # folderslug "." is the log root. The optional pattern ('*' and '?'
  # wildcards, default "*") matches the file name. The longest matching
  # folderslug wins; at the same folderslug a rule with a pattern wins.
  [[rule]]
  folderslug = "."
  pattern = "*-polybar.log"
  action = "compress"
  keep_hours = 24

  # Additional cleanable locations beyond --log-root. Each location scans its
  # own root for files matching a glob-style pattern ('*' and '?' wildcards).
  [[location]]
  name = "browser-cache"
  root = "~/.cache/some-app"
  pattern = "*"
  action = "delete"
  keep_hours = 720
  protected = false

  # Vendored/downloaded payloads should stay protected until you have
  # confirmed they are safe to remove; protected locations are always
  # reported but only acted on with --allow-protected.
  [[location]]
  name = "downloaded-theme"
  root = "~/.dotfiles/configs/theme/SomeTheme"
  pattern = "*"
  action = "delete"
  keep_hours = 8760
  protected = true
`.trim(),
  );
}

function consoleVerbose(message: string, verbose: boolean): void {
  if (verbose) {
    console.log(message);
  }
}

function isVerboseEnv(value: string | undefined): boolean {
  if (!value) {
    return false;
  }

  return ["1", "true", "yes", "on"].includes(value.toLowerCase());
}

function parseArgs(argv: string[]): CliOptions {
  const options: CliOptions = {
    configPath: DEFAULT_CONFIG_PATH,
    logRoot: DEFAULT_LOG_ROOT,
    tempRoot: DEFAULT_TEMP_ROOT,
    verbose: isVerboseEnv(process.env["DNB_VERBOSE"]),
    dryRun: false,
    allowProtected: false,
    help: false,
  };

  for (let index = 2; index < argv.length; index += 1) {
    const arg = argv[index];

    switch (arg) {
      case "--help":
        options.help = true;
        break;

      case "--verbose":
        options.verbose = true;
        break;

      case "--dry-run":
        options.dryRun = true;
        break;

      case "--allow-protected":
        options.allowProtected = true;
        break;

      case "--config": {
        const value = argv[index + 1];
        if (!value) {
          throw new Error("--config requires a value");
        }
        options.configPath = path.resolve(value);
        index += 1;
        break;
      }

      case "--log-root": {
        const value = argv[index + 1];
        if (!value) {
          throw new Error("--log-root requires a value");
        }
        options.logRoot = path.resolve(value);
        index += 1;
        break;
      }

      case "--temp-root": {
        const value = argv[index + 1];
        if (!value) {
          throw new Error("--temp-root requires a value");
        }
        options.tempRoot = path.resolve(value);
        index += 1;
        break;
      }

      default:
        throw new Error(`Unknown argument: ${arg}`);
    }
  }

  return options;
}

async function ensureDir(targetPath: string): Promise<void> {
  await mkdir(targetPath, { recursive: true });
}

function expandHome(inputPath: string): string {
  if (inputPath === "~") {
    return os.homedir();
  }

  if (inputPath.startsWith("~/")) {
    return path.join(os.homedir(), inputPath.slice(2));
  }

  return inputPath;
}

export function matchesPattern(basename: string, pattern: string): boolean {
  if (pattern === "*") {
    return true;
  }

  const escaped = pattern.replace(/[.+^${}()|[\]\\]/g, "\\$&");
  const regexSource = `^${escaped.replace(/\*/g, ".*").replace(/\?/g, ".")}$`;
  return new RegExp(regexSource).test(basename);
}

async function fileExists(filePath: string): Promise<boolean> {
  try {
    await access(filePath, fsConstants.F_OK);
    return true;
  } catch {
    return false;
  }
}

async function runCommand(
  command: string,
  args: string[],
  cwd: string,
): Promise<string> {
  return new Promise((resolve, reject) => {
    const child = spawn(command, args, {
      cwd,
      stdio: ["ignore", "pipe", "pipe"],
    });

    let stdout = "";
    let stderr = "";

    child.stdout.on("data", (chunk: Buffer | string) => {
      stdout += String(chunk);
    });

    child.stderr.on("data", (chunk: Buffer | string) => {
      stderr += String(chunk);
    });

    child.on("error", (error: Error) => {
      reject(error);
    });

    child.on("close", (code: number | null) => {
      if (code !== 0) {
        reject(
          new Error(
            `${command} ${args.join(" ")} failed with exit code ${String(code)}\n${stderr || stdout}`,
          ),
        );
        return;
      }

      resolve(stdout.trim());
    });
  });
}

async function moveFile(sourcePath: string, targetPath: string): Promise<void> {
  try {
    await rename(sourcePath, targetPath);
  } catch (error: unknown) {
    if (
      error &&
      typeof error === "object" &&
      "code" in error &&
      error.code === "EXDEV"
    ) {
      await copyFile(sourcePath, targetPath);
      await rm(sourcePath, { force: true });
      return;
    }

    throw error;
  }
}

function isCleanupAction(value: unknown): value is CleanupAction {
  return value === "delete" || value === "compress";
}

export function validateConfig(rawConfig: unknown): CleanupConfig {
  if (!rawConfig || typeof rawConfig !== "object") {
    throw new Error("Config must be an object");
  }

  const configObject = rawConfig as Record<string, unknown>;
  const defaultPolicyRaw = configObject["default"];

  if (!defaultPolicyRaw || typeof defaultPolicyRaw !== "object") {
    throw new Error("Config must contain a [default] table");
  }

  const defaultPolicyObject = defaultPolicyRaw as Record<string, unknown>;
  const defaultAction = defaultPolicyObject["action"];
  const defaultKeepHours = defaultPolicyObject["keep_hours"];

  if (!isCleanupAction(defaultAction)) {
    throw new Error('default.action must be "delete" or "compress"');
  }

  if (
    typeof defaultKeepHours !== "number" ||
    !Number.isFinite(defaultKeepHours) ||
    defaultKeepHours < 0
  ) {
    throw new Error("default.keep_hours must be a non-negative number");
  }

  const rules: CleanupRule[] = [];

  if (Array.isArray(configObject["rule"])) {
    for (const item of configObject["rule"]) {
      if (!item || typeof item !== "object") {
        throw new Error("Each [[rule]] entry must be an object");
      }

      const ruleObject = item as Record<string, unknown>;
      const folderslug = ruleObject["folderslug"];
      const rulePattern = ruleObject["pattern"] ?? "*";
      const action = ruleObject["action"];
      const keepHours = ruleObject["keep_hours"];

      if (typeof folderslug !== "string" || folderslug.trim() === "") {
        throw new Error("rule.folderslug must be a non-empty string");
      }

      if (folderslug.startsWith("/") || folderslug.includes("..")) {
        throw new Error(`Invalid rule.folderslug: ${folderslug}`);
      }

      if (
        typeof rulePattern !== "string" ||
        rulePattern.trim() === "" ||
        rulePattern.includes("/")
      ) {
        throw new Error(
          `rule.pattern must be a file name pattern without "/" for rule ${folderslug}`,
        );
      }

      if (!isCleanupAction(action)) {
        throw new Error(`Invalid action for rule ${folderslug}`);
      }

      if (
        typeof keepHours !== "number" ||
        !Number.isFinite(keepHours) ||
        keepHours < 0
      ) {
        throw new Error(`Invalid keep_hours for rule ${folderslug}`);
      }

      rules.push({
        folderslug: folderslug.replace(/^\.?\//, "").replace(/\/+$/, "") || ".",
        pattern: rulePattern,
        action,
        keep_hours: keepHours,
      });
    }
  }

  const locations: LocationConfig[] = [];

  if (Array.isArray(configObject["location"])) {
    for (const item of configObject["location"]) {
      if (!item || typeof item !== "object") {
        throw new Error("Each [[location]] entry must be an object");
      }

      const locationObject = item as Record<string, unknown>;
      const name = locationObject["name"];
      const root = locationObject["root"];
      const pattern = locationObject["pattern"] ?? "*";
      const action = locationObject["action"];
      const keepHours = locationObject["keep_hours"];
      const isProtected = locationObject["protected"] ?? false;
      const maxDepth = locationObject["max_depth"] ?? 2;

      if (typeof name !== "string" || name.trim() === "") {
        throw new Error("location.name must be a non-empty string");
      }

      if (typeof root !== "string" || root.trim() === "") {
        throw new Error(`location.root must be a non-empty string for ${name}`);
      }

      if (typeof pattern !== "string" || pattern.trim() === "") {
        throw new Error(
          `location.pattern must be a non-empty string for ${name}`,
        );
      }

      if (!isCleanupAction(action)) {
        throw new Error(`Invalid action for location ${name}`);
      }

      if (
        typeof keepHours !== "number" ||
        !Number.isFinite(keepHours) ||
        keepHours < 0
      ) {
        throw new Error(`Invalid keep_hours for location ${name}`);
      }

      if (typeof isProtected !== "boolean") {
        throw new Error(`location.protected must be a boolean for ${name}`);
      }

      if (
        typeof maxDepth !== "number" ||
        !Number.isInteger(maxDepth) ||
        maxDepth < 0
      ) {
        throw new Error(
          `location.max_depth must be a non-negative integer for ${name}`,
        );
      }

      locations.push({
        name,
        root,
        pattern,
        action,
        keep_hours: keepHours,
        protected: isProtected,
        max_depth: maxDepth,
      });
    }
  }

  return {
    default: {
      action: defaultAction,
      keep_hours: defaultKeepHours,
    },
    rule: rules,
    location: locations,
  };
}

async function loadConfig(configPath: string): Promise<CleanupConfig> {
  const content = await readFile(configPath, "utf8");
  const parsed = parseToml(content);
  return validateConfig(parsed);
}

function toFolderSlug(relativeDirectory: string): string {
  if (!relativeDirectory || relativeDirectory === ".") {
    return ".";
  }

  return relativeDirectory.split(path.sep).join("/");
}

function isMoreSpecific(rule: CleanupRule, current: CleanupRule): boolean {
  if (rule.folderslug.length !== current.folderslug.length) {
    return rule.folderslug.length > current.folderslug.length;
  }

  return rule.pattern !== "*" && current.pattern === "*";
}

export function resolvePolicy(
  config: CleanupConfig,
  folderSlug: string,
  basename = "",
): CleanupPolicy {
  const rules = config.rule ?? [];
  let bestMatch: CleanupRule | null = null;

  for (const rule of rules) {
    const folderMatches =
      folderSlug === rule.folderslug ||
      (rule.folderslug !== "." && folderSlug.startsWith(`${rule.folderslug}/`));

    if (folderMatches && matchesPattern(basename, rule.pattern)) {
      if (!bestMatch || isMoreSpecific(rule, bestMatch)) {
        bestMatch = rule;
      }
    }
  }

  if (bestMatch) {
    return {
      action: bestMatch.action,
      keep_hours: bestMatch.keep_hours,
    };
  }

  return config.default;
}

function deriveArchiveDay(filename: string, mtimeMs: number): string {
  const match = filename.match(/(\d{8})/);
  if (match?.[1]) {
    return match[1];
  }

  const date = new Date(mtimeMs);
  const year = String(date.getFullYear());
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");

  return `${year}${month}${day}`;
}

/**
 * True for a shared daily logfile of today in the log root
 * (YYYYMMDD.log or YYYYMMDD-NAME.log). Writers still append to it.
 */
export function isActiveDailyLog(
  relativePath: string,
  currentDay: string,
): boolean {
  return DAILY_LOG_PATTERN.exec(relativePath)?.[1] === currentDay;
}

async function findCandidateFiles(
  scanRoot: string,
  pattern: string,
  maxDepth: number,
  activeDay: string | null,
): Promise<CandidateFile[]> {
  const result: CandidateFile[] = [];

  async function walk(currentDirectory: string, depth: number): Promise<void> {
    if (depth > maxDepth) {
      return;
    }

    const entries = await readdir(currentDirectory, { withFileTypes: true });

    for (const entry of entries) {
      const absolutePath = path.join(currentDirectory, entry.name);

      if (entry.isDirectory()) {
        await walk(absolutePath, depth + 1);
        continue;
      }

      if (!entry.isFile()) {
        continue;
      }

      if (!matchesPattern(entry.name, pattern)) {
        continue;
      }

      const relativePath = path.relative(scanRoot, absolutePath);

      if (activeDay !== null && isActiveDailyLog(relativePath, activeDay)) {
        continue;
      }

      const fileStat = await stat(absolutePath);
      const folderRelative = path.dirname(relativePath);
      const folderSlug = toFolderSlug(folderRelative);

      result.push({
        absolutePath,
        relativePath,
        folderSlug,
        basename: path.basename(absolutePath),
        size: fileStat.size,
        mtimeMs: fileStat.mtimeMs,
        archiveDay: deriveArchiveDay(entry.name, fileStat.mtimeMs),
      });
    }
  }

  await walk(scanRoot, 0);
  return result;
}

/**
 * Collects a line for the run entry in the shared daily logfile and prints
 * it for --verbose (warnings and errors always).
 */
function writeTaskLog(
  message: string,
  verbose: boolean,
  taskLog: TaskLog,
  level: "INFO" | "WARN" | "ERROR" = "INFO",
): void {
  taskLog.lines.push(level === "INFO" ? message : `${level}: ${message}`);

  if (level !== "INFO") {
    taskLog.warnings += 1;
  }

  if (verbose || level !== "INFO") {
    const stream = level === "ERROR" ? process.stderr : process.stdout;
    stream.write(`[${new Date().toISOString()}] [${level}] ${message}\n`);
  }
}

/**
 * Writes the collected lines as one entry. A run that changed nothing writes
 * no entry, because the cleanup runs every hour.
 */
function flushTaskLog(
  taskLog: TaskLog,
  stats: RunStats,
  failed: boolean,
): void {
  const changed = stats.deleted + stats.compressed > 0;

  if (!failed && !changed) {
    return;
  }

  const level = failed ? "error" : taskLog.warnings > 0 ? "warn" : "success";

  try {
    dnbLog(LOG_SLUG, level, taskLog.lines.join("\n"));
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : String(error);
    console.error(`${SCRIPT_NAME}: cannot write the daily logfile: ${message}`);
  }
}

const reportedErrors = new Set<unknown>();

function errorText(error: unknown): string {
  return error instanceof Error
    ? (error.stack ?? error.message)
    : `Unknown error: ${String(error)}`;
}

async function acquireLock(lockPath: string): Promise<void> {
  try {
    await writeFile(lockPath, String(process.pid), { flag: "wx" });
  } catch (error: unknown) {
    if (
      error &&
      typeof error === "object" &&
      "code" in error &&
      error.code === "EEXIST"
    ) {
      throw new Error(
        `Another cleanup run appears to be active. Lock file exists: ${lockPath}`,
      );
    }

    throw error;
  }
}

async function releaseLock(lockPath: string): Promise<void> {
  if (await fileExists(lockPath)) {
    await rm(lockPath, { force: true });
  }
}

function groupCandidatesForCompression(
  files: CandidateFile[],
): Map<string, CandidateFile[]> {
  const groups = new Map<string, CandidateFile[]>();

  for (const file of files) {
    const key = `${path.dirname(file.absolutePath)}::${file.archiveDay}`;
    const existing = groups.get(key);

    if (existing) {
      existing.push(file);
    } else {
      groups.set(key, [file]);
    }
  }

  return groups;
}

function archivePathFor(directoryPath: string, archiveDay: string): string {
  return path.join(directoryPath, `${archiveDay}.logs.tar.xz`);
}

async function ensureUniquePath(
  baseDir: string,
  desiredName: string,
): Promise<string> {
  const originalBase = path.basename(desiredName, path.extname(desiredName));
  const extension = path.extname(desiredName);

  let candidate = desiredName;
  let counter = 1;

  while (await fileExists(path.join(baseDir, candidate))) {
    candidate = `${originalBase}.${counter}${extension}`;
    counter += 1;
  }

  return candidate;
}

async function deleteFiles(
  files: CandidateFile[],
  taskLog: TaskLog,
  verbose: boolean,
  dryRun: boolean,
  stats: RunStats,
): Promise<void> {
  for (const file of files) {
    writeTaskLog(
      `${dryRun ? "Would delete" : "Deleting"} ${file.absolutePath}`,
      verbose,
      taskLog,
    );

    if (!dryRun) {
      await rm(file.absolutePath, { force: true });
    }

    stats.deleted += 1;
  }
}

async function compressGroup(
  files: CandidateFile[],
  tempRoot: string,
  taskLog: TaskLog,
  verbose: boolean,
  dryRun: boolean,
  stats: RunStats,
): Promise<void> {
  if (files.length === 0) {
    return;
  }

  const firstFile = files[0];
  if (firstFile === undefined) {
    return;
  }

  const targetDirectory = path.dirname(firstFile.absolutePath);
  const archiveDay = firstFile.archiveDay;
  const archivePath = archivePathFor(targetDirectory, archiveDay);

  await ensureDir(tempRoot);
  const temporaryRoot = await mkdtemp(path.join(tempRoot, "cleanup-logs-"));
  const payloadDir = path.join(temporaryRoot, "payload");

  try {
    await ensureDir(payloadDir);

    if (await fileExists(archivePath)) {
      writeTaskLog(
        `Rebuilding existing archive ${archivePath}`,
        verbose,
        taskLog,
      );

      if (!dryRun) {
        await runCommand(
          "tar",
          ["-xJf", archivePath, "-C", payloadDir],
          temporaryRoot,
        );
      }
    } else {
      writeTaskLog(`Creating new archive ${archivePath}`, verbose, taskLog);
    }

    for (const file of files) {
      const destinationName = await ensureUniquePath(payloadDir, file.basename);
      const destinationPath = path.join(payloadDir, destinationName);

      if (destinationName !== file.basename) {
        writeTaskLog(
          `Filename collision for ${file.absolutePath}; storing in archive as ${destinationName}`,
          verbose,
          taskLog,
          "WARN",
        );
      }

      if (!dryRun) {
        await copyFile(file.absolutePath, destinationPath);
      }
    }

    if (!dryRun) {
      const temporaryArchive = path.join(temporaryRoot, "archive.tar.xz");

      await runCommand(
        "tar",
        [
          "--sort=name",
          "--mtime=@0",
          "--owner=0",
          "--group=0",
          "--numeric-owner",
          "-cJf",
          temporaryArchive,
          "-C",
          payloadDir,
          ".",
        ],
        temporaryRoot,
      );

      await moveFile(temporaryArchive, archivePath);

      for (const file of files) {
        await rm(file.absolutePath, { force: true });
      }
    }

    stats.compressed += files.length;
    stats.archivesUpdated += 1;

    writeTaskLog(
      `${dryRun ? "Would compress" : "Compressed"} ${files.length} file(s) into ${archivePath}`,
      verbose,
      taskLog,
    );
  } finally {
    await rm(temporaryRoot, { recursive: true, force: true });
  }
}

async function processCandidates(
  label: string,
  candidates: CandidateFile[],
  resolvePolicyForFile: (file: CandidateFile) => CleanupPolicy,
  now: number,
  taskLog: TaskLog,
  tempRoot: string,
  verbose: boolean,
  dryRun: boolean,
  stats: RunStats,
): Promise<void> {
  const deleteQueue: CandidateFile[] = [];
  const compressQueue: CandidateFile[] = [];

  for (const file of candidates) {
    const policy = resolvePolicyForFile(file);
    const ageMs = now - file.mtimeMs;
    const keepMs = policy.keep_hours * HOUR_IN_MS;
    const ageHours = ageMs / HOUR_IN_MS;

    if (ageMs < keepMs) {
      stats.skipped += 1;

      if (verbose) {
        console.log(
          `[${label}:skip] ${file.relativePath} | age=${ageHours.toFixed(2)}h | keep=${String(policy.keep_hours)}h | action=${policy.action}`,
        );
      }

      continue;
    }

    if (policy.action === "delete") {
      deleteQueue.push(file);

      if (verbose) {
        console.log(
          `[${label}:queue:delete] ${file.relativePath} | age=${ageHours.toFixed(2)}h | keep=${String(policy.keep_hours)}h`,
        );
      }
    } else {
      compressQueue.push(file);

      if (verbose) {
        console.log(
          `[${label}:queue:compress] ${file.relativePath} | age=${ageHours.toFixed(2)}h | keep=${String(policy.keep_hours)}h | archiveDay=${file.archiveDay}`,
        );
      }
    }
  }

  writeTaskLog(
    `[${label}] Decision summary: delete=${String(deleteQueue.length)}, compress=${String(compressQueue.length)}`,
    true,
    taskLog,
  );

  await deleteFiles(deleteQueue, taskLog, verbose, dryRun, stats);

  const compressionGroups = groupCandidatesForCompression(compressQueue);
  for (const groupFiles of compressionGroups.values()) {
    await compressGroup(groupFiles, tempRoot, taskLog, verbose, dryRun, stats);
  }
}

function formatCurrentDay(date: Date): string {
  return [
    String(date.getFullYear()),
    String(date.getMonth() + 1).padStart(2, "0"),
    String(date.getDate()).padStart(2, "0"),
  ].join("");
}

async function ensureBinaryAvailable(binary: string): Promise<void> {
  try {
    await runCommand(binary, ["--version"], process.cwd());
  } catch (error: unknown) {
    const message =
      error instanceof Error
        ? error.message
        : `Unknown error: ${String(error)}`;
    throw new Error(
      `Required external tool not available: ${binary}. ${message}`,
    );
  }
}

async function main(options: CliOptions): Promise<void> {
  if (options.help) {
    printHelp();
    return;
  }

  consoleVerbose(`[startup] logRoot=${options.logRoot}`, options.verbose);
  consoleVerbose(`[startup] configPath=${options.configPath}`, options.verbose);
  consoleVerbose(`[startup] tempRoot=${options.tempRoot}`, options.verbose);
  consoleVerbose(`[startup] dryRun=${String(options.dryRun)}`, options.verbose);
  consoleVerbose(
    `[startup] verbose=${String(options.verbose)}`,
    options.verbose,
  );

  await ensureDir(options.logRoot);
  await ensureDir(options.tempRoot);

  const currentDay = formatCurrentDay(new Date());
  const taskLog: TaskLog = { lines: [], warnings: 0 };
  const lockPath = path.join(options.tempRoot, ".cleanup-logs.lock");

  consoleVerbose(`[startup] lockPath=${lockPath}`, options.verbose);

  await acquireLock(lockPath);

  const stats: RunStats = {
    deleted: 0,
    compressed: 0,
    skipped: 0,
    archivesUpdated: 0,
  };

  let failed = false;

  try {
    writeTaskLog(
      `Starting cleanup run${options.dryRun ? " (dry run)" : ""}`,
      options.verbose,
      taskLog,
    );

    await access(options.configPath, fsConstants.R_OK);
    const config = await loadConfig(options.configPath);

    if (options.verbose) {
      console.log("[config] Loaded cleanup config successfully");
      console.log(
        `[config] default action=${config.default.action}, keep_hours=${String(config.default.keep_hours)}`,
      );

      for (const rule of config.rule ?? []) {
        console.log(
          `[config] rule folderslug=${rule.folderslug}, action=${rule.action}, keep_hours=${String(rule.keep_hours)}`,
        );
      }
    }

    await ensureBinaryAvailable("tar");
    await ensureBinaryAvailable("xz");

    const now = Date.now();

    const logCandidates = await findCandidateFiles(
      options.logRoot,
      "*.log",
      2,
      currentDay,
    );

    writeTaskLog(
      `[logs] Found ${String(logCandidates.length)} candidate log file(s) under ${options.logRoot}`,
      true,
      taskLog,
    );

    if (options.verbose) {
      if (logCandidates.length === 0) {
        console.log("[logs:scan] No .log files found.");
      } else {
        console.log("[logs:scan] Candidate files:");
        for (const file of logCandidates) {
          console.log(
            `  - ${file.relativePath} | folder=${file.folderSlug} | archiveDay=${file.archiveDay}`,
          );
        }
      }
    }

    await processCandidates(
      "logs",
      logCandidates,
      (file) => resolvePolicy(config, file.folderSlug, file.basename),
      now,
      taskLog,
      options.tempRoot,
      options.verbose,
      options.dryRun,
      stats,
    );

    for (const location of config.location ?? []) {
      const locationRoot = expandHome(location.root);

      if (!(await fileExists(locationRoot))) {
        writeTaskLog(
          `[location:${location.name}] Root not found, skipping: ${locationRoot}`,
          options.verbose,
          taskLog,
          "WARN",
        );
        continue;
      }

      const locationCandidates = await findCandidateFiles(
        locationRoot,
        location.pattern,
        location.max_depth,
        null,
      );

      writeTaskLog(
        `[location:${location.name}] Found ${String(locationCandidates.length)} candidate file(s) matching '${location.pattern}' under ${locationRoot}`,
        true,
        taskLog,
      );

      if (location.protected && !options.allowProtected) {
        stats.skipped += locationCandidates.length;

        writeTaskLog(
          `[location:${location.name}] Protected location; reporting only (pass --allow-protected to act on it)`,
          true,
          taskLog,
        );

        if (options.verbose) {
          for (const file of locationCandidates) {
            console.log(
              `[location:${location.name}:protected] ${file.relativePath}`,
            );
          }
        }

        continue;
      }

      await processCandidates(
        `location:${location.name}`,
        locationCandidates,
        () => ({ action: location.action, keep_hours: location.keep_hours }),
        now,
        taskLog,
        options.tempRoot,
        options.verbose,
        options.dryRun,
        stats,
      );
    }

    writeTaskLog(
      `Finished cleanup run: deleted=${String(stats.deleted)}, compressed=${String(stats.compressed)}, archivesUpdated=${String(stats.archivesUpdated)}, skipped=${String(stats.skipped)}`,
      options.verbose,
      taskLog,
    );
  } catch (error: unknown) {
    failed = true;
    writeTaskLog(errorText(error), false, taskLog, "ERROR");
    reportedErrors.add(error);
    throw error;
  } finally {
    await releaseLock(lockPath);
    flushTaskLog(taskLog, stats, failed);
  }
}

// Node reports the real path in import.meta.url, so resolve symlinks such as
// ~/.dotfiles in the entry path too.
const entryScript = process.argv[1];
const isDirectRun =
  typeof entryScript === "string" &&
  import.meta.url ===
    pathToFileURL(realpathSync(path.resolve(entryScript))).href;

if (isDirectRun) {
  const options = parseArgs(process.argv);

  main(options).catch((error: unknown) => {
    // Errors before the lock (for example a running cleanup) have no entry yet.
    if (!reportedErrors.has(error)) {
      const message = errorText(error);
      console.error(message);

      try {
        dnbLog(LOG_SLUG, "error", message);
      } catch (loggingError: unknown) {
        console.error("Failed to write the daily logfile:", loggingError);
      }
    }

    process.exitCode = 1;
  });
}
