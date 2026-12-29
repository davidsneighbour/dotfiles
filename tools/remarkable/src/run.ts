import { spawnSync } from "node:child_process";

export class SyncError extends Error {}

export interface RunResult {
  status: number;
  stderr: string;
  stdout: Buffer;
}

/** Run a program without a shell and return its output. */
export function run(
  program: string,
  args: string[],
  options: { cwd?: string; input?: Buffer; timeout?: number } = {},
): RunResult {
  const result = spawnSync(program, args, {
    ...options,
    maxBuffer: 2 ** 31 - 1,
  });
  if (result.error !== undefined) {
    throw new SyncError(`Cannot run ${program}: ${result.error.message}`);
  }
  return {
    status: result.status ?? 1,
    stderr: result.stderr.toString().trim(),
    stdout: result.stdout,
  };
}

/** Run a program and stop with its error output if it fails. */
export function must(
  program: string,
  args: string[],
  options: { cwd?: string; input?: Buffer; timeout?: number } = {},
): Buffer {
  const result = run(program, args, options);
  if (result.status !== 0) {
    throw new SyncError(
      `${program} failed (${result.status}): ${result.stderr}`,
    );
  }
  return result.stdout;
}
