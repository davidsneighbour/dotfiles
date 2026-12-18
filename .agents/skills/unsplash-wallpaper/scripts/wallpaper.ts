#!/usr/bin/env node

import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { readFile, rename, rm, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseArgs } from "node:util";
import sharp from "sharp";

const root = fileURLToPath(new URL("../../../../", import.meta.url));
const target = path.join(root, "configs/workspace/wallpaper/current.jpg");
const schema = "org.gnome.desktop.background";
const keys = ["picture-uri", "picture-uri-dark", "picture-options"];

const help = `Prepare and apply the single GNOME wallpaper.
Usage: node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --input FILE
Options:
  --help           Show help without changing anything
  --input FILE     Downloaded, authorised source image
  --width NUMBER   Output width (default: 1920)
  --height NUMBER  Output height (default: 1080)
  --position NAME  Sharp crop position (default: centre)
  --refresh        Reload current.jpg without encoding it again
  --verbose        Show the output dimensions and file size
`;

function settings(operation: string, key: string, value?: string): string {
  return execFileSync(
    "gsettings",
    [operation, schema, key, ...(value === undefined ? [] : [value])],
    { encoding: "utf8" },
  ).trim();
}

async function main(): Promise<void> {
  if (process.argv.includes("--help")) {
    process.stdout.write(help);
    return;
  }
  const { values } = parseArgs({
    options: {
      input: { type: "string" },
      width: { type: "string", default: "1920" },
      height: { type: "string", default: "1080" },
      position: { type: "string", default: "centre" },
      refresh: { type: "boolean", default: false },
      verbose: { type: "boolean", default: false },
    },
  });
  if (!values.input && !values.refresh) {
    process.stderr.write(help);
    throw new Error("Supply --input FILE or --refresh.");
  }
  if (values.input && values.refresh) {
    throw new Error("Use either --input or --refresh.");
  }
  const width = Number(values.width);
  const height = Number(values.height);
  if (
    ![width, height].every((value) => Number.isSafeInteger(value) && value > 0)
  ) {
    throw new Error("Width and height must be positive integers.");
  }
  const previousSettings = keys.map((key) => settings("get", key));
  for (const key of keys) {
    if (settings("writable", key) !== "true") {
      throw new Error(
        `GNOME setting ${key} is locked. Unlock it before retrying.`,
      );
    }
  }
  const previousImage = existsSync(target) ? await readFile(target) : undefined;
  const temporary = `${target}.${process.pid}.tmp`;
  try {
    if (values.input) {
      const image = await sharp(values.input).rotate().toBuffer();
      const metadata = await sharp(image).metadata();
      if (
        !metadata.width ||
        !metadata.height ||
        metadata.width < width ||
        metadata.height < height
      ) {
        throw new Error(
          "The source is smaller than the target. Download a larger image; do not upscale.",
        );
      }
      await sharp(image)
        .resize(width, height, { fit: "cover", position: values.position })
        .jpeg({ quality: 90, mozjpeg: true })
        .toFile(temporary);
      await rename(temporary, target);
    } else {
      await sharp(target).metadata();
    }
    // A fixed URI can remain cached. Clear both variants before restoring it.
    for (const key of keys.slice(0, 2)) settings("set", key, "''");
    settings("set", "picture-options", "zoom");
    const uri = pathToFileURL(target).href;
    for (const key of keys.slice(0, 2)) settings("set", key, uri);
    for (const key of keys.slice(0, 2)) {
      if (settings("get", key) !== `'${uri}'`) {
        throw new Error(
          `GNOME did not retain ${key}. Check the desktop session.`,
        );
      }
    }
    if (values.verbose) {
      const metadata = await sharp(target).metadata();
      process.stderr.write(
        `${metadata.width} × ${metadata.height}, ${(await readFile(target)).length} bytes\n`,
      );
    }
    process.stdout.write(`${target}\n`);
  } catch (error) {
    if (previousImage) await writeFile(target, previousImage);
    else await rm(target, { force: true });
    for (const [index, key] of keys.entries()) {
      try {
        settings("set", key, previousSettings[index]);
      } catch (restoreError) {
        process.stderr.write(
          `Could not restore ${key}: ${String(restoreError)}\n`,
        );
      }
    }
    throw error;
  } finally {
    await rm(temporary, { force: true });
  }
}

main().catch((error: unknown) => {
  process.stderr.write(
    `Wallpaper failed: ${error instanceof Error ? error.message : String(error)}\n`,
  );
  process.exitCode = 1;
});
