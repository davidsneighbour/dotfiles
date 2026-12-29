import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import test from "node:test";
import sharp from "sharp";
import { renderWallpaper } from "./wallpaper-image.ts";

const digest = (image: Buffer): string =>
  createHash("sha256").update(image).digest("hex");

test("JPEG input has the same result as one resize and encode", async () => {
  // Texture makes the quality loss from an intermediate JPEG observable.
  const pixels = Buffer.from(
    Array.from({ length: 96 * 64 * 3 }, (_, index) => (index * 37) % 251),
  );
  const source = await sharp(pixels, {
    raw: { width: 96, height: 64, channels: 3 },
  })
    .jpeg({ quality: 98 })
    .toBuffer();
  const actual = await renderWallpaper(source, 48, 27);
  const expected = await sharp(source)
    .rotate()
    .resize(48, 27, { fit: "cover", position: "centre" })
    .jpeg({ quality: 90, mozjpeg: true })
    .toBuffer();
  // Compare short strings so a failure cannot build a binary buffer diff.
  assert.equal(digest(actual), digest(expected));
  const intermediate = await sharp(source).rotate().toBuffer();
  const oldOutput = await sharp(intermediate)
    .resize(48, 27)
    .jpeg({ quality: 90, mozjpeg: true })
    .toBuffer();
  assert.notEqual(digest(actual), digest(oldOutput));
});

test("checks dimensions after EXIF orientation without encoding first", async () => {
  const source = await sharp({
    create: { width: 40, height: 80, channels: 3, background: "green" },
  })
    .jpeg()
    .withMetadata({ orientation: 6 })
    .toBuffer();
  const output = await renderWallpaper(source, 64, 32);
  const metadata = await sharp(output).metadata();
  assert.equal(metadata.width, 64);
  assert.equal(metadata.height, 32);
  assert.equal(metadata.orientation, undefined);
  await assert.rejects(renderWallpaper(source, 32, 64), /do not upscale/);
});

test("position selects the part that a crop keeps", async () => {
  // The top half is black and the bottom half is white.
  const source = await sharp(Buffer.alloc(40 * 80).fill(255, 40 * 40), {
    raw: { width: 40, height: 80, channels: 1 },
  })
    .png()
    .toBuffer();
  const brightness = async (position: string): Promise<number> => {
    const output = await renderWallpaper(source, 40, 20, position);
    return (await sharp(output).stats()).channels[0]?.mean ?? Number.NaN;
  };
  assert.ok((await brightness("north")) < 10);
  assert.ok((await brightness("south")) > 245);
  await renderWallpaper(source, 40, 20, "attention");
  await assert.rejects(brightness("nowhere"));
});

test("rejects invalid sizes and source data", async () => {
  await assert.rejects(
    renderWallpaper(Buffer.alloc(0), 0, 10),
    /positive integers/,
  );
  await assert.rejects(renderWallpaper(Buffer.from("not an image"), 10, 10));
});
