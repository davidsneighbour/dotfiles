---
name: unsplash-wallpaper
description: Download a photo from an Unsplash photo URL, replace the single repository wallpaper, apply it to the live GNOME desktop, and commit the change. Use for /unsplash-wallpaper URL or a request to set an Unsplash photo as the wallpaper.
---

# Unsplash wallpaper

Use the supplied photo URL. Store exactly one wallpaper at `configs/workspace/wallpaper/current.jpg`; replace this file each time. Keep its source and licence in the [wallpaper readme](../../../configs/workspace/wallpaper/README.md). Do not change the repository header images or build a wallpaper collection.

## Retrieve and prepare

1. Read the repository instructions and inspect the working tree. Work on `main`, preserve unrelated changes, and stop if the wallpaper already has unrelated edits.
2. Open the Unsplash photo page. Verify the photographer, licence, and download link for this particular photo. Do not assume that every photo uses the free Unsplash License. A standard free photo can be retrieved from its page's `images.unsplash.com` image URL. Remove Open Graph watermark, blend, thumbnail, and crop parameters, and request `fm=jpg&q=95&fit=max` with sufficient width for the crop. Do not substitute a search result or a different photo.
3. Download the image into a temporary directory outside the repository. Use an HTTP client that fails on HTTP errors, then validate it with `sharp` or ImageMagick. Do not write an HTML login page over the wallpaper. If login or an Unsplash+ entitlement is required, use the browser's manual takeover flow so Patrick can sign in and download the authorised image. Continue with that downloaded file. Never copy browser cookies or save credentials in this skill. If access is unavailable, stop before changing the wallpaper; do not bypass access controls.
4. Check the live display with `org.gnome.Mutter.DisplayConfig.GetCurrentState` over the session D-Bus. The current workstation has a 1920 × 1080 MSI G32C4X monitor. Use its native pixel dimensions for the final image; recheck rather than assuming that this remains the setup. For multiple monitors, inspect their layout and the GNOME placement mode before choosing a size. Download enough pixels to cover the target without upscaling. Crop to the display aspect ratio, retaining the subject, rather than stretching it.
5. Inspect the image and try a crop preview in the temporary directory. The helper uses a centre crop by default; `--position north`, `south`, `east`, or `west` can move it. Use a custom prepared crop as the input if necessary. Check that the subject remains visible.

## Apply and commit

Run the helper from the repository root, inside the live GNOME session:

```bash
node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --input /tmp/downloaded-photo.jpg --width 1920 --height 1080 --verbose
```

The helper uses the existing repository `sharp` dependency, applies the image orientation, crops and resizes it, strips metadata, and writes a quality-90 JPEG. It refuses to upscale. It replaces the fixed file atomically and sets both `picture-uri` and `picture-uri-dark` with `picture-options=zoom`. It clears both URI values first to refresh GNOME's cache. If applying fails, it restores the previous file and settings. `--help` is safe and has no side effects.

1. Replace the source, photographer, licence, and dimensions in the wallpaper readme. Include the photo page, photographer profile, and licence links. For a restricted licence, verify that committing the photo to this public repository is permitted before saving it there.
2. Verify both GNOME URI settings and the image dimensions. Inspect the live desktop through a screenshot when available. Report separately if only settings could be checked; do not claim visual verification from settings alone.
3. Run `npm run check`, fix failures caused by this change, and report unrelated failures. Commit only the task files using the repository's normal hooks, for example `feat(workspace): replace Unsplash wallpaper`. Do not push.
4. The image hook can re-encode JPEG files. After committing, run `node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --refresh --verbose` to reload the committed bytes without another encoding pass. Verify the final settings, dimensions, and task working-tree state.

Report the photo, final size, commit, and any verification limits. Remove temporary downloads and previews after success. The skill invocation authorises replacing the wallpaper, applying it to the live desktop, and committing these task files; no extra confirmation is needed for those actions.
