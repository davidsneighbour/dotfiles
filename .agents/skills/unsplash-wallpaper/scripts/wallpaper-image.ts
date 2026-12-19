import sharp from "sharp";

/** Validate oriented dimensions, then encode the wallpaper exactly once. */
export async function renderWallpaper(
  input: string | Buffer,
  width: number,
  height: number,
  position = "centre",
): Promise<Buffer> {
  if (
    ![width, height].every((value) => Number.isSafeInteger(value) && value > 0)
  ) {
    throw new Error("Width and height must be positive integers.");
  }
  const metadata = await sharp(input).metadata();
  const oriented = metadata.autoOrient;
  if (!oriented || oriented.width < width || oriented.height < height) {
    throw new Error(
      "The source is smaller than the target. Download a larger image; do not upscale.",
    );
  }
  return sharp(input)
    .rotate()
    .resize(width, height, { fit: "cover", position })
    .jpeg({ quality: 90, mozjpeg: true })
    .toBuffer();
}
