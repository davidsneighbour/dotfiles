import { spawn } from "node:child_process";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { parseArgs } from "node:util";
import {
  type DnbLogOptions,
  dnbLog,
  dnbLogPath,
} from "../../../bashrc/helpers/_lib/dnb-log.ts";
import { safeError } from "./collector.ts";

const LOG_SLUG = "git-collection";

const help = `Daily Git collection
Usage: node tools/git-collection/src/daily.ts [flags]
  --config PATH     Discovery config (default: ~/.config/git-collection/config.json)
  --database PATH   Database (default: ~/.local/share/git-collection/catalogue.sqlite)
  --output PATH     Also enrich files and refresh reports in this owned directory
  --verbose         Also print update summaries
  --help            Show this help
Log: ~/.logs/YYYYMMDD.log (slug git-collection; one entry for each stage)
No network requests or Git fetches are made.`;

export async function runDaily(
  options: {
    config?: string;
    database?: string;
    output?: string;
    verbose?: boolean;
  },
  logOptions: DnbLogOptions = {},
): Promise<{ code: number; logPath: string }> {
  const logPath = dnbLogPath(logOptions);
  // Fails before any work when the logfile cannot be written.
  dnbLog(LOG_SLUG, "info", "Daily Git collection started", logOptions);
  const commands = [["scan", "--all"]];
  if (options.output) {
    commands.push(["enrich", "--files"]);
    commands.push(["reports", "--output", resolve(options.output)]);
  }
  let code = 0;
  for (const command of commands) {
    const args = [
      fileURLToPath(new URL("./cli.ts", import.meta.url)),
      ...command,
    ];
    if (command[0] === "scan" && options.config)
      args.push("--config", resolve(options.config));
    if (options.database) args.push("--database", resolve(options.database));
    const child = spawn(process.execPath, args, {
      stdio: ["ignore", "pipe", "pipe"],
    });
    // stdout and stderr in arrival order; written as one entry per stage.
    const output: Buffer[] = [];
    child.stdout.on("data", (chunk: Buffer) => {
      output.push(chunk);
      if (options.verbose) process.stdout.write(chunk);
    });
    child.stderr.on("data", (chunk: Buffer) => output.push(chunk));
    code = await new Promise<number>((resolveExit, reject) => {
      child.once("error", reject);
      child.once("close", (exitCode) => resolveExit(exitCode ?? 1));
    });
    dnbLog(
      LOG_SLUG,
      code === 0 ? "success" : "error",
      `$ ${command.join(" ")} (exit ${String(code)})\n${Buffer.concat(output).toString("utf8")}`,
      logOptions,
    );
    if (code !== 0) break;
  }
  return { code, logPath };
}

if (
  process.argv[1] &&
  resolve(process.argv[1]) === fileURLToPath(import.meta.url)
) {
  try {
    const { values } = parseArgs({
      options: {
        config: { type: "string" },
        database: { type: "string" },
        output: { type: "string" },
        verbose: { type: "boolean" },
        help: { type: "boolean" },
      },
    });
    if (values.help) console.log(help);
    else {
      const result = await runDaily(values);
      if (result.code !== 0) {
        console.error(
          `Daily Git collection failed. Review ${result.logPath}, fix the reported cause, and rerun this command.`,
        );
        process.exitCode = result.code;
      } else if (values.verbose) console.log(`Log: ${result.logPath}`);
    }
  } catch (error) {
    console.error(`Daily Git collection: ${safeError(error)}`);
    console.error(help);
    process.exitCode = 1;
  }
}
