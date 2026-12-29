import sharp from "sharp";

/** Read a focus point such as "30/50": per cent from the left and the top. */
function parseFocus(position: string): [number, number] | undefined {
  if (!position.includes("/")) return undefined;
  const match = /^(\d+(?:\.\d+)?)\/(\d+(?:\.\d+)?)$/.exec(position);
  const x = Number(match?.[1]);
  const y = Number(match?.[2]);
  if (!(x <= 100 && y <= 100)) {
    throw new Error(
      "A focus point needs two values from 0 to 100, for example 30/50.",
    );
  }
  return [x, y];
}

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
  const focus = parseFocus(position);
  const metadata = await sharp(input).metadata();
  const oriented = metadata.autoOrient;
  if (!oriented || oriented.width < width || oriented.height < height) {
    throw new Error(
      "The source is smaller than the target. Download a larger image; do not upscale.",
    );
  }
  const image = sharp(input).rotate();
  if (focus) {
    // Centre the largest possible crop on the focus, but stay in the image.
    const scale = Math.min(oriented.width / width, oriented.height / height);
    const start = (percent: number, full: number, part: number): number =>
      Math.min(
        Math.max(Math.round((full * percent) / 100 - part / 2), 0),
        full - part,
      );
    const cropWidth = Math.min(Math.round(width * scale), oriented.width);
    const cropHeight = Math.min(Math.round(height * scale), oriented.height);
    image.extract({
      left: start(focus[0], oriented.width, cropWidth),
      top: start(focus[1], oriented.height, cropHeight),
      width: cropWidth,
      height: cropHeight,
    });
  }
  return image
    .resize(width, height, {
      fit: "cover",
      position: focus ? "centre" : position,
    })
    .jpeg({ quality: 90, mozjpeg: true })
    .toBuffer();
}
