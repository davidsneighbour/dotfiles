#!/usr/bin/env node

/**
 * Make the repository header images from the main image.
 *
 * Helper for the dnb-repoimage agent skill. It reads targets.json, crops the
 * main image (.github/images/mainrepo.jpg) to the aspect ratio of each target
 * around one focus point, resizes it to the exact target size, and writes a
 * JPEG. With --check it writes nothing and reports targets that do not match
 * the main image.
 */

import { access, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import process from "node:process";
import { fileURLToPath } from "node:url";
import { parseArgs } from "node:util";
import sharp from "sharp";

interface Target {
  path: string;
  width: number;
  height: number;
  usage: string;
  focusX?: number;
  focusY?: number;
}

interface Manifest {
  source: string;
  focusX: number;
  focusY: number;
  quality: number;
  targets: Target[];
}

interface RawImage {
  data: Buffer;
  width: number;
  height: number;
  channels: 1 | 2 | 3 | 4;
}

interface Crop {
  left: number;
  top: number;
  width: number;
  height: number;
}

const SCRIPT_NAME = path.basename(process.argv[1] ?? "repo-image.ts");
const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(SCRIPT_DIR, "../../../..");
const DEFAULT_MANIFEST = path.resolve(SCRIPT_DIR, "../targets.json");
// Mean absolute difference per channel (0-255) above which a target counts as
// stale. A JPEG re-encode of the same crop, such as the sharp-lint-staged
// commit hook makes, stays far below this value. A crop of another photo or
// with another focus point is far above it.
const STALE_THRESHOLD = 8;
const PREVIEW_WIDTH = 1000;
const PREVIEW_GAP = 10;

function usage(): string {
  return `
Usage:
  ${SCRIPT_NAME} --write [options]
  ${SCRIPT_NAME} --check [options]
  ${SCRIPT_NAME} --list [options]

Make the repository header images from the main image (targets.json).

Modes (give exactly one):
  --write             Crop, resize, and write every target image.
  --check             Write nothing. Exit 1 when a target is missing, has the
                      wrong size, or does not match the main image.
  --list              Print the targets as tab-separated lines:
                      path, width x height, usage.

Options:
  --source PATH       Main image. Default: "source" in the manifest.
  --focus-y NUMBER    Vertical crop centre, 0 (top) to 1 (bottom).
                      Overrides the manifest for this run only.
  --focus-x NUMBER    Horizontal crop centre, 0 (left) to 1 (right).
                      Overrides the manifest for this run only.
  --preview PATH      Also write a contact sheet of all targets to PATH.
  --manifest PATH     Default: ${path.relative(REPO_ROOT, DEFAULT_MANIFEST)}
  --verbose           Print the crop box of each target on stderr.
  --help              Show this help.

Paths in the manifest are relative to the repository root.
Results go to stdout, one line per target. Messages go to stderr.
`.trim();
}

function fail(message: string): never {
  process.stderr.write(`${SCRIPT_NAME}: ${message}\n`);
  process.exit(2);
}

function parseFocus(
  value: string | undefined,
  flag: string,
): number | undefined {
  if (value === undefined) {
    return undefined;
  }
  const focus = Number(value);
  if (!Number.isFinite(focus) || focus < 0 || focus > 1) {
    fail(`${flag} must be a number from 0 to 1, got "${value}".`);
  }
  return focus;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isPositiveInteger(value: unknown): value is number {
  return typeof value === "number" && Number.isInteger(value) && value > 0;
}

function isFocus(value: unknown): value is number {
  return typeof value === "number" && value >= 0 && value <= 1;
}

function validateManifest(value: unknown, file: string): Manifest {
  const problems: string[] = [];
  if (!isRecord(value)) {
    fail(`${file}: the manifest must be a JSON object.`);
  }
  const { source, focusX, focusY, quality, targets } = value;
  if (typeof source !== "string" || source === "") {
    problems.push('"source" must be a path.');
  }
  if (!isFocus(focusX)) {
    problems.push('"focusX" must be a number from 0 to 1.');
  }
  if (!isFocus(focusY)) {
    problems.push('"focusY" must be a number from 0 to 1.');
  }
  if (!isPositiveInteger(quality) || quality > 100) {
    problems.push('"quality" must be an integer from 1 to 100.');
  }
  if (!Array.isArray(targets) || targets.length === 0) {
    problems.push('"targets" must be a non-empty list.');
  } else {
    targets.forEach((target: unknown, index: number) => {
      const label = `targets[${index}]`;
      if (!isRecord(target)) {
        problems.push(`${label} must be an object.`);
        return;
      }
      const { path: targetPath, width, height, usage: note } = target;
      if (typeof targetPath !== "string" || !targetPath.endsWith(".jpg")) {
        problems.push(`${label}.path must be a path that ends in .jpg.`);
      }
      if (!isPositiveInteger(width) || !isPositiveInteger(height)) {
        problems.push(`${label}.width and .height must be positive integers.`);
      }
      if (typeof note !== "string") {
        problems.push(`${label}.usage must be a string.`);
      }
      for (const key of ["focusX", "focusY"] as const) {
        if (target[key] !== undefined && !isFocus(target[key])) {
          problems.push(`${label}.${key} must be a number from 0 to 1.`);
        }
      }
    });
  }
  if (problems.length > 0) {
    fail(`${file}: invalid manifest:\n  ${problems.join("\n  ")}`);
  }
  return value as unknown as Manifest;
}

async function loadManifest(file: string): Promise<Manifest> {
  let text: string;
  try {
    text = await readFile(file, "utf8");
  } catch (error) {
    fail(`cannot read the manifest ${file}: ${String(error)}`);
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(text);
  } catch (error) {
    fail(`${file} is not valid JSON: ${String(error)}`);
  }
  return validateManifest(parsed, file);
}

async function decodeSource(file: string): Promise<RawImage> {
  try {
    // rotate() without an angle applies the EXIF orientation first.
    const { data, info } = await sharp(file)
      .rotate()
      .raw()
      .toBuffer({ resolveWithObject: true });
    return {
      data,
      width: info.width,
      height: info.height,
      channels: info.channels,
    };
  } catch (error) {
    fail(`cannot read the main image ${file}: ${String(error)}`);
  }
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(Math.max(value, min), max);
}

/** The largest box with the target aspect ratio, centred on the focus point. */
function cropBox(
  source: RawImage,
  target: Target,
  focusX: number,
  focusY: number,
): Crop {
  const targetRatio = target.width / target.height;
  if (targetRatio >= source.width / source.height) {
    const height = Math.min(
      source.height,
      Math.round(source.width / targetRatio),
    );
    const top = clamp(
      Math.round(source.height * focusY - height / 2),
      0,
      source.height - height,
    );
    return { left: 0, top, width: source.width, height };
  }
  const width = Math.min(source.width, Math.round(source.height * targetRatio));
  const left = clamp(
    Math.round(source.width * focusX - width / 2),
    0,
    source.width - width,
  );
  return { left, top: 0, width, height: source.height };
}

async function render(
  source: RawImage,
  target: Target,
  crop: Crop,
  quality: number,
): Promise<Buffer> {
  return sharp(source.data, {
    raw: {
      width: source.width,
      height: source.height,
      channels: source.channels,
    },
  })
    .extract(crop)
    .resize(target.width, target.height, { fit: "fill" })
    .flatten({ background: "#000000" })
    .jpeg({ quality, progressive: true, chromaSubsampling: "4:2:0" })
    .toBuffer();
}

async function pixels(
  image: Buffer | string,
  width: number,
  height: number,
): Promise<Buffer> {
  return sharp(image)
    .resize(width, height, { fit: "fill" })
    .removeAlpha()
    .toColourspace("srgb")
    .raw()
    .toBuffer();
}

/** Mean absolute difference per channel of two images at the target size. */
async function difference(
  expected: Buffer,
  file: string,
  target: Target,
): Promise<number> {
  const [a, b] = await Promise.all([
    pixels(expected, target.width, target.height),
    pixels(file, target.width, target.height),
  ]);
  if (a.length !== b.length) {
    return Number.POSITIVE_INFINITY;
  }
  let sum = 0;
  for (let index = 0; index < a.length; index += 1) {
    sum += Math.abs((a[index] ?? 0) - (b[index] ?? 0));
  }
  return sum / a.length;
}

/** The size of an existing image, or undefined when the file does not exist. */
async function existingSize(
  file: string,
): Promise<{ width: number; height: number } | undefined> {
  try {
    await access(file);
  } catch {
    return undefined;
  }
  const meta = await sharp(file).metadata();
  return { width: meta.width, height: meta.height };
}

async function writePreview(file: string, images: Buffer[]): Promise<void> {
  const tiles = await Promise.all(
    images.map(async (image) => {
      const { data, info } = await sharp(image)
        .resize({ width: PREVIEW_WIDTH })
        .png()
        .toBuffer({ resolveWithObject: true });
      return { data, height: info.height };
    }),
  );
  let top = 0;
  const composites = tiles.map((tile) => {
    const entry = { input: tile.data, left: 0, top };
    top += tile.height + PREVIEW_GAP;
    return entry;
  });
  await sharp({
    create: {
      width: PREVIEW_WIDTH,
      height: top - PREVIEW_GAP,
      channels: 3,
      background: "#ffffff",
    },
  })
    .composite(composites)
    .jpeg({ quality: 80 })
    .toFile(file);
}

function readOptions() {
  return parseArgs({
    options: {
      write: { type: "boolean", default: false },
      check: { type: "boolean", default: false },
      list: { type: "boolean", default: false },
      source: { type: "string" },
      "focus-x": { type: "string" },
      "focus-y": { type: "string" },
      preview: { type: "string" },
      manifest: { type: "string", default: DEFAULT_MANIFEST },
      verbose: { type: "boolean", default: false },
      help: { type: "boolean", default: false },
    },
    strict: true,
    allowPositionals: false,
  }).values;
}

async function main(): Promise<number> {
  let options: ReturnType<typeof readOptions>;
  try {
    options = readOptions();
  } catch (error) {
    process.stderr.write(`${SCRIPT_NAME}: ${String(error)}\n\n${usage()}\n`);
    return 2;
  }
  const modes = [options.write, options.check, options.list].filter(
    Boolean,
  ).length;
  if (options.help || modes !== 1) {
    process.stdout.write(`${usage()}\n`);
    return options.help ? 0 : 2;
  }

  const manifestFile = path.resolve(options.manifest);
  const manifest = await loadManifest(manifestFile);

  if (options.list) {
    for (const target of manifest.targets) {
      process.stdout.write(
        `${target.path}\t${target.width}x${target.height}\t${target.usage}\n`,
      );
    }
    return 0;
  }

  const verbose = options.verbose;
  const focusXOverride = parseFocus(options["focus-x"], "--focus-x");
  const focusYOverride = parseFocus(options["focus-y"], "--focus-y");
  const sourceFile = path.resolve(REPO_ROOT, options.source ?? manifest.source);
  const source = await decodeSource(sourceFile);
  if (verbose) {
    process.stderr.write(
      `Main image: ${path.relative(REPO_ROOT, sourceFile)} (${source.width}x${source.height})\n`,
    );
  }

  let problems = 0;
  const rendered: Buffer[] = [];
  for (const target of manifest.targets) {
    const focusX = focusXOverride ?? target.focusX ?? manifest.focusX;
    const focusY = focusYOverride ?? target.focusY ?? manifest.focusY;
    const crop = cropBox(source, target, focusX, focusY);
    if (verbose) {
      process.stderr.write(
        `${target.path}: crop ${crop.width}x${crop.height}+${crop.left}+${crop.top} (focus ${focusX}, ${focusY})\n`,
      );
    }
    const image = await render(source, target, crop, manifest.quality);
    rendered.push(image);
    const file = path.resolve(REPO_ROOT, target.path);
    const size = `${target.width}x${target.height}`;

    if (options.write) {
      try {
        await writeFile(file, image);
      } catch (error) {
        process.stderr.write(
          `${SCRIPT_NAME}: cannot write ${target.path}: ${String(error)}\n`,
        );
        problems += 1;
        continue;
      }
      process.stdout.write(`written\t${target.path}\t${size}\n`);
      continue;
    }

    const current = await existingSize(file);
    if (current === undefined) {
      process.stdout.write(`missing\t${target.path}\t${size}\n`);
      problems += 1;
    } else if (
      current.width !== target.width ||
      current.height !== target.height
    ) {
      process.stdout.write(
        `wrong-size\t${target.path}\t${current.width}x${current.height}, expected ${size}\n`,
      );
      problems += 1;
    } else {
      const diff = await difference(image, file, target);
      const state = diff > STALE_THRESHOLD ? "stale" : "current";
      if (state === "stale") {
        problems += 1;
      }
      process.stdout.write(
        `${state}\t${target.path}\t${size}\tdifference ${diff.toFixed(2)}\n`,
      );
    }
  }

  if (options.preview !== undefined) {
    const previewFile = path.resolve(options.preview);
    await writePreview(previewFile, rendered);
    process.stderr.write(`Preview: ${previewFile}\n`);
  }

  if (problems > 0) {
    const verb = options.write ? "could not be written" : "need --write";
    process.stderr.write(`${problems} target(s) ${verb}.\n`);
    return 1;
  }
  return 0;
}

try {
  process.exitCode = await main();
} catch (error) {
  process.stderr.write(
    `${SCRIPT_NAME}: ${error instanceof Error ? (error.stack ?? error.message) : String(error)}\n`,
  );
  process.exitCode = 2;
}
