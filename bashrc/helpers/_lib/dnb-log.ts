/**
 * Shared daily logfile for Node and TypeScript code.
 *
 * Every entry goes to `~/.logs/YYYYMMDD.log`, in the same format and with the
 * same `flock` as the Bash logger (`bashrc/lib/00-core/dnb-core-log.bash`):
 *
 *   Dec06 06:25:48 success [slug] single line message
 *
 * A text with more than one line becomes a block between two lines of 80
 * `#` characters. The entries are written by the `dnb-log` helper next to
 * this folder, so the format and the locking exist in one place only.
 * `DNB_LOG_DIR`, `DNB_LOG_FILE`, and `DNB_LOG_SUFFIX` work as in Bash.
 *
 * Each entry starts one short Bash process (about 10 ms). Collect large
 * output and write it as one block instead of one entry per line.
 */
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

export type DnbLogLevel =
  | "error"
  | "warn"
  | "info"
  | "success"
  | "dry"
  | "skip";

export interface DnbLogOptions {
  /** Environment for the helper (default: `process.env`), for example `DNB_LOG_DIR` in tests. */
  env?: NodeJS.ProcessEnv;
}

/** Absolute path of the `dnb-log` helper. */
export const DNB_LOG_COMMAND = fileURLToPath(
  new URL("../dnb-log", import.meta.url),
);

/** The logfile cannot be written, or the helper cannot run. */
export class DnbLogError extends Error {}

function runHelper(
  args: string[],
  input: string,
  options: DnbLogOptions,
): string {
  const result = spawnSync(DNB_LOG_COMMAND, args, {
    encoding: "utf8",
    env: options.env ?? process.env,
    input,
    stdio: ["pipe", "pipe", "pipe"],
  });
  if (result.error) {
    throw new DnbLogError(
      `cannot run ${DNB_LOG_COMMAND}: ${result.error.message}`,
    );
  }
  if (result.status !== 0) {
    throw new DnbLogError(
      result.stderr.trim() ||
        `${DNB_LOG_COMMAND} exited with status ${String(result.status)}`,
    );
  }
  return result.stdout;
}

/**
 * Print the path of today's logfile (no file is created).
 *
 * @throws DnbLogError when the helper cannot run.
 */
export function dnbLogPath(options: DnbLogOptions = {}): string {
  return runHelper(["--path"], "", options).trim();
}

/**
 * Write one entry to today's logfile.
 *
 * @param slug - Slug in the brackets: `area` or `area/name`.
 * @param level - Entry level.
 * @param text - Entry text. More than one line makes a block; ANSI codes are removed.
 * @throws DnbLogError when the logfile cannot be written.
 */
export function dnbLog(
  slug: string,
  level: DnbLogLevel,
  text: string,
  options: DnbLogOptions = {},
): void {
  // --quiet: DNB_VERBOSE from the shell must not echo entries to stderr.
  runHelper(
    ["--slug", slug, "--level", level, "--stdin", "--quiet"],
    text,
    options,
  );
}
