#!/usr/bin/env node
/**
 * Browser starter: a Rofi menu with one row for each configured Chrome
 * profile. The selected profile starts in a new Chrome window on its own,
 * new dynamic i3 workspace (workspaces.py launch-command), with the profile
 * icon as the workspace icon.
 *
 * The menu uses the shared Rofi configuration and theme
 * (configs/session/rofi/config.rasi), like the other Rofi menus. Keys 1 to
 * 9 and 0 start row 1 to 10 at once.
 *
 * See README.md in this folder and "Browser starter" in SESSION.md.
 */

import { spawnSync } from "node:child_process";
import {
  accessSync,
  appendFileSync,
  constants as fsConstants,
  mkdirSync,
  readFileSync,
  realpathSync,
} from "node:fs";
import os from "node:os";
import path from "node:path";
import process from "node:process";
import { fileURLToPath } from "node:url";
import { parse as parseToml } from "smol-toml";

const SCRIPT_PATH = fileURLToPath(import.meta.url);
const SCRIPT_DIR = path.dirname(SCRIPT_PATH);
const REPO_ROOT = path.resolve(SCRIPT_DIR, "..", "..", "..");
const SESSION_DIR = path.join(REPO_ROOT, "configs", "session");
const COLOURS_FILE = path.join(
  SESSION_DIR,
  "polybar",
  "configs",
  "01-colours.ini",
);
export const ROFI_CONFIG = path.join(SESSION_DIR, "rofi", "config.rasi");
const WORKSPACES_SCRIPT = path.join(
  SESSION_DIR,
  "i3",
  "workspaces",
  "workspaces.py",
);
const COMMAND_NAME = "browser-starter";
const MAX_LABEL_LENGTH = 24;
/** Rofi has kb-select-1 to kb-select-10: keys 1 to 9, then 0. */
export const NUMBER_KEYS = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"];
const HEX_COLOUR = /^#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;
const PROFILE_DIRECTORY = /^[A-Za-z0-9][A-Za-z0-9 _.-]*$/;
/**
 * Rofi's default cancel keys, plus Ctrl+Shift+Alt+B, the key binding that
 * opens the menu. Rofi reads Shift+b as the key "B", so the binding is
 * "Control+Alt+B"; "Control+Shift+Alt+b" never matches.
 */
const CANCEL_KEYS = "Escape,Control+g,Control+bracketleft,Control+Alt+B";

export const DEFAULT_CONFIG_FILE = path.join(
  SCRIPT_DIR,
  "browser-starter.toml",
);

export type FontName = "lucide" | "nerd" | "brands";

/** Pango font families, the same fonts as the top bar (01-fonts.ini). */
const FONT_FAMILIES: Record<FontName, string> = {
  lucide: "lucide",
  nerd: "Symbols Nerd Font Mono",
  brands: "Font Awesome 7 Brands",
};

const FONT_NAMES = Object.keys(FONT_FAMILIES) as FontName[];

export interface ProfileSpec {
  label: string;
  directory: string;
  icon: string;
  font: FontName;
  /** Resolved hex colour. */
  colour: string;
}

export interface StarterConfig {
  profiles: ProfileSpec[];
}

export class ConfigError extends Error {}
class UsageError extends Error {}

let verbose = false;
let sessionLogFile: string | null = null;

// ---------------------------------------------------------------------------
// Output and logging
// ---------------------------------------------------------------------------

function timestamp(date: Date = new Date()): string {
  const pad = (value: number): string => String(value).padStart(2, "0");
  return `${String(date.getFullYear())}${pad(date.getMonth() + 1)}${pad(date.getDate())}-${pad(date.getHours())}${pad(date.getMinutes())}${pad(date.getSeconds())}`;
}

/** Start ~/.logs/browser-starter/YYYYMMDD-HHMMSS.log for this run. */
function startLog(): void {
  const directory = path.join(os.homedir(), ".logs", "browser-starter");
  try {
    mkdirSync(directory, { recursive: true });
    sessionLogFile = path.join(directory, `${timestamp()}.log`);
  } catch (error) {
    process.stderr.write(
      `${COMMAND_NAME}: warning: cannot create ${directory}: ${(error as Error).message}\n`,
    );
  }
}

function writeLog(level: string, message: string): void {
  if (sessionLogFile === null) {
    return;
  }
  try {
    appendFileSync(
      sessionLogFile,
      `${new Date().toISOString()} ${level} ${message}\n`,
    );
  } catch (error) {
    // A broken log file must not stop the starter; say so once on stderr.
    process.stderr.write(
      `${COMMAND_NAME}: warning: cannot write ${sessionLogFile}: ${(error as Error).message}\n`,
    );
    sessionLogFile = null;
  }
}

function debug(message: string): void {
  writeLog("debug", message);
  if (verbose) {
    process.stderr.write(`${COMMAND_NAME}: ${message}\n`);
  }
}

function warn(message: string): void {
  writeLog("warning", message);
  process.stderr.write(`${COMMAND_NAME}: warning: ${message}\n`);
}

/** Report an error on stderr, in the log, and as a notification. */
function reportError(message: string): void {
  writeLog("error", message);
  process.stderr.write(`${COMMAND_NAME}: error: ${message}\n`);
  if (findExecutable("notify-send") !== null) {
    spawnSync(
      "notify-send",
      [
        "--app-name=Browser starter",
        "--urgency=critical",
        "Browser starter",
        message,
      ],
      { stdio: "ignore" },
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function findExecutable(name: string): string | null {
  for (const directory of (process.env["PATH"] ?? "").split(path.delimiter)) {
    if (directory === "") {
      continue;
    }
    const candidate = path.join(directory, name);
    try {
      accessSync(candidate, fsConstants.X_OK);
      return candidate;
    } catch {
      // Not in this PATH entry; try the next one.
    }
  }
  return null;
}

export function pangoEscape(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&apos;");
}

function chromeUserDataDirectory(): string {
  const configHome = process.env["XDG_CONFIG_HOME"];
  const base =
    configHome !== undefined && configHome !== ""
      ? configHome
      : path.join(os.homedir(), ".config");
  return path.join(base, "google-chrome");
}

// ---------------------------------------------------------------------------
// Configuration
// ---------------------------------------------------------------------------

function expectTable(value: unknown, where: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new ConfigError(`${where} must be a table`);
  }
  return value as Record<string, unknown>;
}

function rejectUnknownKeys(
  table: Record<string, unknown>,
  allowed: readonly string[],
  where: string,
): void {
  for (const key of Object.keys(table)) {
    if (!allowed.includes(key)) {
      throw new ConfigError(
        `${where}: unknown key "${key}" (allowed: ${allowed.join(", ")})`,
      );
    }
  }
}

function readString(
  table: Record<string, unknown>,
  key: string,
  where: string,
  fallback?: string,
): string {
  const value = table[key];
  if (value === undefined) {
    if (fallback !== undefined) {
      return fallback;
    }
    throw new ConfigError(`${where}.${key} is required`);
  }
  if (typeof value !== "string") {
    throw new ConfigError(`${where}.${key} must be a string`);
  }
  return value;
}

function readColour(
  table: Record<string, unknown>,
  where: string,
  palette: Map<string, string>,
): string {
  const fallback = palette.get("foreground") ?? "#D2D0CB";
  const value = readString(table, "colour", where, fallback);
  if (HEX_COLOUR.test(value)) {
    return value;
  }
  const resolved = palette.get(value);
  if (resolved === undefined) {
    throw new ConfigError(
      `${where}.colour "${value}" is neither a hex colour (#RRGGBB) nor a palette name (${[...palette.keys()].join(", ")})`,
    );
  }
  return resolved;
}

function readProfile(
  entry: unknown,
  index: number,
  palette: Map<string, string>,
): ProfileSpec {
  const where = `profiles[${String(index)}]`;
  const table = expectTable(entry, where);
  rejectUnknownKeys(
    table,
    ["label", "directory", "icon", "font", "colour"],
    where,
  );

  const label = readString(table, "label", where);
  const labelLength = [...label].length;
  if (labelLength < 1 || labelLength > MAX_LABEL_LENGTH) {
    throw new ConfigError(
      `${where}.label "${label}" must have 1 to ${String(MAX_LABEL_LENGTH)} characters`,
    );
  }
  if (/[\n\r]/.test(label)) {
    throw new ConfigError(`${where}.label must not contain line breaks`);
  }

  const directory = readString(table, "directory", where);
  if (!PROFILE_DIRECTORY.test(directory)) {
    throw new ConfigError(
      `${where}.directory "${directory}" must be a Chrome profile folder name such as "Default" or "Profile 1"`,
    );
  }

  const icon = readString(table, "icon", where);
  const iconLength = [...icon].length;
  if (iconLength < 1 || iconLength > 2 || /\s/.test(icon)) {
    throw new ConfigError(
      `${where}.icon must be one icon character, for example "\\uE19F"`,
    );
  }

  const font = readString(table, "font", where, "lucide");
  if (!FONT_NAMES.includes(font as FontName)) {
    throw new ConfigError(
      `${where}.font must be one of: ${FONT_NAMES.join(", ")}`,
    );
  }

  return {
    label,
    directory,
    icon,
    font: font as FontName,
    colour: readColour(table, where, palette),
  };
}

/**
 * Validate the parsed TOML document and resolve palette colour names.
 * Unknown keys are errors, so a typing error never disappears silently.
 */
export function parseStarterConfig(
  document: unknown,
  palette: Map<string, string>,
): StarterConfig {
  const root = expectTable(document, "configuration");
  rejectUnknownKeys(root, ["profiles"], "configuration");

  const profileList = root["profiles"];
  if (!Array.isArray(profileList) || profileList.length === 0) {
    throw new ConfigError("add at least one [[profiles]] entry");
  }
  const seen = new Set<string>();
  const profiles = profileList.map((entry: unknown, index) => {
    const profile = readProfile(entry, index, palette);
    if (seen.has(profile.directory)) {
      throw new ConfigError(
        `profiles[${String(index)}].directory "${profile.directory}" is used twice`,
      );
    }
    seen.add(profile.directory);
    return profile;
  });
  return { profiles };
}

/** Read one section of a Polybar .ini file as key/value pairs. */
export function parseIniSection(
  text: string,
  section: string,
): Map<string, string> {
  const values = new Map<string, string>();
  let current = "";
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (line === "" || line.startsWith(";") || line.startsWith("#")) {
      continue;
    }
    const header = /^\[(.+)\]$/.exec(line);
    if (header !== null) {
      current = header[1] ?? "";
      continue;
    }
    const separator = line.indexOf("=");
    if (current !== section || separator < 0) {
      continue;
    }
    const key = line.slice(0, separator).trim();
    let value = line.slice(separator + 1).trim();
    if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
      value = value.slice(1, -1);
    }
    values.set(key, value);
  }
  return values;
}

/** Resolve ${colours.name} references and keep only hex colours. */
export function resolvePalette(raw: Map<string, string>): Map<string, string> {
  const resolve = (key: string, depth: number): string | undefined => {
    const value = raw.get(key);
    const reference =
      value === undefined ? null : /^\$\{colours\.([\w-]+)\}$/.exec(value);
    if (reference === null || depth > 10) {
      return value;
    }
    return resolve(reference[1] ?? "", depth + 1);
  };
  const palette = new Map<string, string>();
  for (const key of raw.keys()) {
    const value = resolve(key, 0);
    if (value !== undefined && HEX_COLOUR.test(value)) {
      palette.set(key, value);
    }
  }
  return palette;
}

function loadPalette(): Map<string, string> {
  return resolvePalette(
    parseIniSection(readFileSync(COLOURS_FILE, "utf8"), "colours"),
  );
}

export function loadConfig(configFile: string): StarterConfig {
  let text: string;
  try {
    text = readFileSync(configFile, "utf8");
  } catch (error) {
    throw new ConfigError(
      `cannot read ${configFile}: ${(error as Error).message}`,
    );
  }
  let document: unknown;
  try {
    document = parseToml(text);
  } catch (error) {
    throw new ConfigError(
      `${configFile} is not valid TOML: ${(error as Error).message}`,
    );
  }
  try {
    return parseStarterConfig(document, loadPalette());
  } catch (error) {
    if (error instanceof ConfigError) {
      throw new ConfigError(`${configFile}: ${error.message}`);
    }
    throw error;
  }
}

// ---------------------------------------------------------------------------
// Chrome profiles
// ---------------------------------------------------------------------------

/** Chrome profiles from `Local State`: folder name to display name. */
function readChromeProfiles(): Map<string, string> | null {
  const file = path.join(chromeUserDataDirectory(), "Local State");
  let text: string;
  try {
    text = readFileSync(file, "utf8");
  } catch (error) {
    debug(`cannot read ${file}: ${(error as Error).message}`);
    return null;
  }
  try {
    const document = JSON.parse(text) as {
      profile?: { info_cache?: Record<string, { name?: string }> };
    };
    const profiles = new Map<string, string>();
    for (const [directory, info] of Object.entries(
      document.profile?.info_cache ?? {},
    )) {
      profiles.set(directory, info.name ?? "");
    }
    return profiles;
  } catch (error) {
    warn(`${file} is not valid JSON: ${(error as Error).message}`);
    return null;
  }
}

function warnMissingProfiles(
  config: StarterConfig,
  known: Map<string, string> | null,
): void {
  if (known === null) {
    debug(
      `no Chrome Local State in ${chromeUserDataDirectory()}; cannot check profiles`,
    );
    return;
  }
  for (const profile of config.profiles) {
    if (!known.has(profile.directory)) {
      warn(
        `Chrome profile folder "${profile.directory}" (${profile.label}) does not exist yet; Chrome creates a new, empty profile on first start`,
      );
    }
  }
}

function findChrome(): string {
  for (const name of ["google-chrome-stable", "google-chrome"]) {
    const found = findExecutable(name);
    if (found !== null) {
      return found;
    }
  }
  throw new ConfigError(
    "Google Chrome is not installed (no google-chrome-stable or google-chrome on PATH)",
  );
}

// ---------------------------------------------------------------------------
// Rofi menu
// ---------------------------------------------------------------------------

/**
 * One Pango-markup row for each profile: icon, number key, label, and the
 * name that Chrome shows for the profile (when known).
 */
export function renderMenuRows(
  config: StarterConfig,
  chromeNames: Map<string, string> | null,
): string[] {
  return config.profiles.map((profile, index) => {
    const key = NUMBER_KEYS[index] ?? " ";
    const chromeName = chromeNames?.get(profile.directory) ?? "";
    const parts = [
      `<span font_family='${FONT_FAMILIES[profile.font]}' size='large' foreground='${profile.colour}'>${pangoEscape(profile.icon)}</span>`,
      `<span alpha='60%'>${key}</span>`,
      `<b>${pangoEscape(profile.label)}</b>`,
    ];
    if (chromeName !== "" && chromeName !== profile.label) {
      parts.push(`<span alpha='60%'>${pangoEscape(chromeName)}</span>`);
    }
    return parts.join("  ");
  });
}

/** Rofi arguments for the menu; the rows go to its standard input. */
export function rofiArguments(rowCount: number): string[] {
  const selectKeys = NUMBER_KEYS.flatMap((key, index) => [
    `-kb-select-${String(index + 1)}`,
    key,
  ]);
  const shown = Math.min(rowCount, NUMBER_KEYS.length);
  const message =
    rowCount === 1
      ? "Press 1 or Enter. The browser opens on a new workspace."
      : `Press 1 to ${NUMBER_KEYS[shown - 1] ?? "0"}, or select and press Enter. The browser opens on a new workspace.`;
  return [
    "-x11",
    "-dmenu",
    "-i",
    "-no-custom",
    "-markup-rows",
    "-format",
    "i",
    "-config",
    ROFI_CONFIG,
    "-p",
    "Chrome profile",
    "-mesg",
    message,
    "-kb-cancel",
    CANCEL_KEYS,
    ...selectKeys,
    "-theme-str",
    // Same row settings as the Alt+Tab window switcher, so the larger icon
    // does not clip the text.
    `listview { lines: ${String(rowCount)}; } element { padding: 6px; } element-text { vertical-align: 0.5; }`,
  ];
}

/** Show the menu; return the selected profile, or null on cancel. */
function chooseProfile(config: StarterConfig): ProfileSpec | null {
  const chromeNames = readChromeProfiles();
  warnMissingProfiles(config, chromeNames);
  const rows = renderMenuRows(config, chromeNames);
  const result = spawnSync("rofi", rofiArguments(rows.length), {
    input: `${rows.join("\n")}\n`,
    encoding: "utf8",
  });
  if (result.error !== undefined) {
    throw new ConfigError(`cannot run rofi: ${result.error.message}`);
  }
  const stderr = result.stderr.trim();
  if (stderr !== "") {
    debug(`rofi: ${stderr}`);
  }
  // Rofi exits with 1 on cancel (Escape, the open key, or the timeout).
  if (result.status === 1) {
    debug("menu cancelled");
    return null;
  }
  if (result.status !== 0) {
    const reason =
      result.status === null
        ? `stopped by ${String(result.signal)}`
        : `exit code ${String(result.status)}`;
    throw new ConfigError(
      `rofi failed (${reason})${stderr === "" ? "" : `: ${stderr}`}`,
    );
  }
  const index = Number(result.stdout.trim());
  const profile = config.profiles[index];
  if (!Number.isInteger(index) || profile === undefined) {
    throw new ConfigError(
      `rofi returned an unknown row: "${result.stdout.trim()}"`,
    );
  }
  return profile;
}

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

/** Arguments for workspaces.py: a new workspace, then Chrome on it. */
export function launchArguments(
  profile: ProfileSpec,
  chrome: string,
  url?: string,
): string[] {
  return [
    "launch-command",
    "--icon",
    profile.icon,
    "--",
    chrome,
    `--profile-directory=${profile.directory}`,
    ...(url ? [url] : []),
  ];
}

function launchProfile(profile: ProfileSpec, url?: string): void {
  const chrome = findChrome();
  const argv = launchArguments(profile, chrome, url);
  debug(`running ${WORKSPACES_SCRIPT} ${argv.join(" ")} (${profile.label})`);
  const result = spawnSync(WORKSPACES_SCRIPT, argv, {
    encoding: "utf8",
    stdio: ["ignore", "pipe", "pipe"],
  });
  if (result.error !== undefined) {
    throw new ConfigError(
      `cannot run ${WORKSPACES_SCRIPT}: ${result.error.message}`,
    );
  }
  if (result.status !== 0) {
    throw new ConfigError(
      `cannot start ${profile.label} on a new workspace: ${result.stderr.trim() || `exit code ${String(result.status)}`}`,
    );
  }
  debug(`started ${profile.label} on a new workspace`);
}

/** Labels are exact and case-sensitive; ambiguous labels fail explicitly. */
export function findBrowser(config: StarterConfig, label: string): ProfileSpec {
  const matches = config.profiles.filter((entry) => entry.label === label);
  if (matches.length !== 1) {
    throw new ConfigError(
      `browser label "${label}" must match exactly one configured profile`,
    );
  }
  return matches[0] as ProfileSpec;
}

function findProfile(config: StarterConfig, directory: string): ProfileSpec {
  const profile = config.profiles.find(
    (entry) => entry.directory === directory,
  );
  if (profile === undefined) {
    throw new ConfigError(`profile folder "${directory}" is not configured`);
  }
  return profile;
}

function listProfiles(configFile: string): void {
  const known = readChromeProfiles();
  if (known === null) {
    throw new ConfigError(
      `cannot read ${path.join(chromeUserDataDirectory(), "Local State")}`,
    );
  }
  let configured = new Set<string>();
  try {
    configured = new Set(
      loadConfig(configFile).profiles.map((profile) => profile.directory),
    );
  } catch (error) {
    warn((error as Error).message);
  }
  process.stdout.write("directory\tname\tconfigured\n");
  for (const [directory, name] of [...known].sort(([a], [b]) =>
    a.localeCompare(b),
  )) {
    process.stdout.write(
      `${directory}\t${name}\t${configured.has(directory) ? "yes" : "no"}\n`,
    );
  }
}

function checkConfig(configFile: string): void {
  const config = loadConfig(configFile);
  const chromeNames = readChromeProfiles();
  warnMissingProfiles(config, chromeNames);
  if (config.profiles.length > NUMBER_KEYS.length) {
    warn(
      `only the first ${String(NUMBER_KEYS.length)} profiles have a number key`,
    );
  }
  for (const row of renderMenuRows(config, chromeNames)) {
    process.stdout.write(`${row}\n`);
  }
}

// ---------------------------------------------------------------------------
// Command line
// ---------------------------------------------------------------------------

function helpText(): string {
  return `Usage: ${COMMAND_NAME} <command> [options]

Show a Rofi menu with one row for each configured Chrome profile. The
selected profile starts in a new Chrome window on its own, new i3 workspace.
In the menu, keys 1 to 9 and 0 start row 1 to 10 at once.

Commands:
  --menu                Show the menu (Ctrl+Shift+Alt+B). The same key, Escape,
                        or 15 seconds without input closes it.
  --browser LABEL       Start the exact configured profile label without a menu.
  --launch DIRECTORY    Start the configured profile folder DIRECTORY on a new workspace.
  --list-profiles       Print the Chrome profiles (folder, name, configured).
  --check               Validate the configuration and print the menu rows.

Options:
  --url URL             Open an http or https URL with --browser or --launch.
  --config FILE         Configuration file (default: ${path.relative(REPO_ROOT, DEFAULT_CONFIG_FILE)}).
  --verbose             Print each step on stderr.
  --help                Show this help.

Files:
  Configuration   ${path.relative(REPO_ROOT, DEFAULT_CONFIG_FILE)}
  Rofi            ${path.relative(REPO_ROOT, ROFI_CONFIG)}
  Logs            ~/.logs/browser-starter/YYYYMMDD-HHMMSS.log (one file for each --menu or --launch)

Examples:
  ${COMMAND_NAME} --list-profiles
  ${COMMAND_NAME} --check
  ${COMMAND_NAME} --menu
  ${COMMAND_NAME} --launch "Profile 3"
`;
}

type Command = "menu" | "launch" | "list-profiles" | "check";

export interface Options {
  command: Command;
  configFile: string;
  directory: string | null;
  browser: string | null;
  url?: string;
}

export function parseArguments(argv: string[]): Options | "help" {
  if (argv.includes("--help") || argv.includes("-h")) return "help";
  let command: Command | null = null;
  let configFile = DEFAULT_CONFIG_FILE;
  let directory: string | null = null;
  let browser: string | null = null;
  let url: string | undefined;

  const setCommand = (value: Command): void => {
    if (command !== null) {
      throw new UsageError(
        `use only one command (--${command} and --${value} given)`,
      );
    }
    command = value;
  };
  const takeValue = (flag: string, index: number): string => {
    const value = argv[index + 1];
    if (value === undefined || value.startsWith("--")) {
      throw new UsageError(`${flag} needs a value`);
    }
    return value;
  };

  for (let index = 0; index < argv.length; index += 1) {
    const argument = argv[index];
    switch (argument) {
      case "--help":
      case "-h":
        return "help";
      case "--menu":
      case "--list-profiles":
      case "--check":
        setCommand(argument.slice(2) as Command);
        break;
      case "--browser":
        setCommand("launch");
        browser = takeValue(argument, index);
        index += 1;
        break;
      case "--url": {
        url = takeValue(argument, index);
        const parsed = new URL(url);
        if (!["http:", "https:"].includes(parsed.protocol))
          throw new UsageError("--url requires an http or https URL");
        index += 1;
        break;
      }
      case "--launch":
        setCommand("launch");
        directory = takeValue(argument, index);
        index += 1;
        break;
      case "--config":
        configFile = path.resolve(takeValue(argument, index));
        index += 1;
        break;
      case "--verbose":
        verbose = true;
        break;
      default:
        throw new UsageError(`unknown argument: ${String(argument)}`);
    }
  }

  if (url !== undefined && command !== "launch")
    throw new UsageError("--url requires --browser or --launch");
  if (command === null) {
    return "help";
  }
  return {
    command,
    configFile,
    directory,
    browser,
    ...(url !== undefined ? { url } : {}),
  };
}

function main(argv: string[]): number {
  let options: Options | "help";
  try {
    options = parseArguments(argv);
  } catch (error) {
    process.stderr.write(
      `${COMMAND_NAME}: ${(error as Error).message}\n\n${helpText()}`,
    );
    return 2;
  }
  if (options === "help") {
    process.stdout.write(helpText());
    return 0;
  }

  try {
    switch (options.command) {
      case "menu": {
        startLog();
        const profile = chooseProfile(loadConfig(options.configFile));
        if (profile !== null) {
          launchProfile(profile);
        }
        break;
      }
      case "launch":
        startLog();
        launchProfile(
          options.browser !== null
            ? findBrowser(loadConfig(options.configFile), options.browser)
            : findProfile(
                loadConfig(options.configFile),
                options.directory ?? "",
              ),
          options.url,
        );
        break;
      case "list-profiles":
        listProfiles(options.configFile);
        break;
      case "check":
        checkConfig(options.configFile);
        break;
    }
  } catch (error) {
    reportError((error as Error).message);
    return 1;
  }
  return 0;
}

function isMainModule(): boolean {
  const entry = process.argv[1];
  if (entry === undefined) {
    return false;
  }
  try {
    return realpathSync(entry) === realpathSync(SCRIPT_PATH);
  } catch {
    return false;
  }
}

if (isMainModule()) {
  process.exitCode = main(process.argv.slice(2));
}
