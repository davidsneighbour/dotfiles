import { spawnSync } from "node:child_process";

export class SyncError extends Error {}

export interface RunResult {
  status: number;
  stderr: string;
  stdout: Buffer;
}

export interface RunOptions {
  cwd?: string;
  input?: Buffer;
  /** File descriptor that receives the standard output. */
  output?: number;
  timeout?: number;
}

/** Run a program without a shell and return its output. */
export function run(
  program: string,
  args: string[],
  options: RunOptions = {},
): RunResult {
  const { output, ...rest } = options;
  const result = spawnSync(program, args, {
    ...rest,
    maxBuffer: 2 ** 31 - 1,
    stdio: ["pipe", output ?? "pipe", "pipe"],
  });
  if (result.error !== undefined) {
    throw new SyncError(`Cannot run ${program}: ${result.error.message}`);
  }
  return {
    status: result.status ?? 1,
    stderr: result.stderr.toString().trim(),
    stdout: result.stdout ?? Buffer.alloc(0),
  };
}

/** Run a program and stop with its error output if it fails. */
export function must(
  program: string,
  args: string[],
  options: RunOptions = {},
): Buffer {
  const result = run(program, args, options);
  if (result.status !== 0) {
    throw new SyncError(
      `${program} failed (${result.status}): ${result.stderr}`,
    );
  }
  return result.stdout;
}
