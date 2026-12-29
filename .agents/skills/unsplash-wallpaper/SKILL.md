---
name: unsplash-wallpaper
description: Download a free or subscription photo from an Unsplash URL, replace the single local wallpaper, apply it to GNOME, and commit the permitted files. Use for /unsplash-wallpaper URL [--position NAME] or a request to set an Unsplash photo as the wallpaper.
---

# Unsplash wallpaper

Use the supplied photo URL. Store exactly one wallpaper at `configs/workspace/wallpaper/current.jpg`; replace this file each time. Keep its source and licence in the [wallpaper readme](../../../configs/workspace/wallpaper/README.md). Free photos can be tracked; Unsplash+ photos stay Git-ignored on this workstation. Do not change the repository header images or build a wallpaper collection.

## Crop position

The invocation accepts an optional crop position, for example `/unsplash-wallpaper URL --position north`. Pass the value unchanged to the helper. It applies when the photo does not have the aspect ratio of the screen; otherwise it has no effect.

| Position | Result |
| --- | --- |
| `centre` | Default. Removes the same amount from both sides. |
| `north`, `south` | Keeps the top or the bottom. For photos that are taller than the screen ratio, such as 3:2 on a 16:9 screen. |
| `west`, `east` | Keeps the left or the right side. For photos that are wider than the screen ratio. |
| `attention` | `sharp` selects the area with the most detail, colour, and skin tones on this workstation. No upload is necessary. |
| `30/50` | Focus point in per cent: 30% from the left and 50% from the top. The crop is centred on this point and stops at the edges of the photo. Values from 0 to 100, with optional decimals; `50/50` is the centre. |

The crop always keeps the full width or the full height. For a 3:2 photo on a 16:9 screen, only the second value of a focus point has an effect; for a photo that is wider than the screen ratio, only the first.

If Patrick supplies a position, use it. If not, use `centre` for an image that cannot be inspected, such as an Unsplash+ photo, and report how many source pixels the crop removes from each side. Name the alternative positions, so that Patrick can look at the desktop and select one. To change only the crop, run the helper again with the same input and the new position, and update the crop in the wallpaper readme.

## Retrieve and prepare

1. Read the repository instructions and inspect the working tree. Work on `main`, preserve unrelated changes, and stop if the wallpaper already has unrelated edits.
2. Open the Unsplash photo page. Verify the photographer, licence, and download link for this particular photo. Do not assume that every photo uses the free Unsplash License. A standard free photo can be retrieved from its page's `images.unsplash.com` image URL. Remove Open Graph watermark, blend, thumbnail, and crop parameters, and request `fm=jpg&q=95&fit=max` with sufficient width for the crop. Do not substitute a search result or a different photo.
3. For a free photo, download into a temporary directory outside the repository with an HTTP client that fails on HTTP errors. For Unsplash+, follow [Subscription downloads](#subscription-downloads). Validate the downloaded file with `sharp` or ImageMagick. Do not write an HTML login page over the wallpaper.
4. Check the live display with `org.gnome.Mutter.DisplayConfig.GetCurrentState` over the session D-Bus. The current workstation has a 1920 × 1080 MSI G32C4X monitor. Use its native pixel dimensions for the final image; recheck rather than assuming that this remains the setup. For multiple monitors, inspect their layout and the GNOME placement mode before choosing a size. Download enough pixels to cover the target without upscaling. Crop to the display aspect ratio, retaining the subject, rather than stretching it.
5. Select the [crop position](#crop-position). For a free photo, inspect the image, try a crop preview in the temporary directory, and check that the subject remains visible. Use a custom prepared crop as the input if necessary. Do not open an Unsplash+ image with an AI model; Patrick checks that crop on the desktop.

## Subscription downloads

Unsplash+ downloads require an account with an active subscription. First check whether the available browser is already signed in and offers the authorised download. Reuse that session; do not request another login when it works. Use the photo page's download control and retain the completed download as the helper input. A public preview is not proof of subscription access: do not remove watermarks, alter preview URLs, or use a free-photo CDN route to retrieve a Plus image.

If sign-in is needed, open the supplied photo page and invoke the browser's documented manual takeover API before asking Patrick to sign in. End the turn with the photo URL and the required action. On the next turn, inspect the live page, verify access to the download, and continue. Do not ask Patrick to send passwords, one-time codes, cookies, or session tokens. Do not buy or change a subscription.

If browser control or its takeover API is unavailable, explain that specific limitation. First check `~/Downloads` for a file with this exact photo ID; an already downloaded, authorised original is a valid starting point. Otherwise ask Patrick to download this photo through his existing subscription and provide the local file path. If he is already signed in, ask only for the download, not another login. Complete independent skill changes and validation while waiting. The existing helper accepts that file through `--input`; no separate downloader, credential store, or browser profile is needed. If access remains unavailable, report the blocked download and preserve the current wallpaper.

Verify the current [Unsplash+ terms](https://unsplash.com/plus/terms) before storing the image. Their usage restrictions include storage on shared servers and asset libraries. Keep the subscription image on this individual workstation, outside Git history; commit only the public source details and workflow changes. The terms also prohibit use for "machine learning and/or artificial intelligence purposes", without an exception for personal use. Do not upload Plus originals, previews, or crops to remote image analysis or generation services. Local cropping and resizing are normal modifications and are permitted. Inspect locally only where the available tool does not upload the image.

Before replacing a tracked free wallpaper with a Plus image, remove only the old image's index entry with `git rm --cached -- configs/workspace/wallpaper/current.jpg`. This leaves the local file available until the helper replaces it. Skip that command if the file is already untracked. The folder's `.gitignore` must ignore `current.jpg` and the helper's temporary files. Check `git check-ignore --no-index configs/workspace/wallpaper/current.jpg` and `git ls-files -- configs/workspace/wallpaper/current.jpg`: the first must report the ignore rule, and the second must be empty after removing the index entry. Never force-add a subscription image.

## Apply and commit

Run the helper from the repository root, inside the live GNOME session:

```bash
node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --input /tmp/downloaded-photo.jpg --width 1920 --height 1080 --verbose
```

The helper uses the existing repository `sharp` dependency, checks the oriented source dimensions without encoding, and applies orientation, cropping, and resizing in one quality-90 JPEG encode. It strips metadata and refuses to upscale. It replaces the fixed file atomically and sets both `picture-uri` and `picture-uri-dark` with `picture-options=zoom`. It clears both URI values first to refresh GNOME's cache. If applying fails, it restores the previous file and settings. `--help` is safe and has no side effects.

1. Replace the source, photographer, licence, and dimensions in the wallpaper readme. Include the photo page, photographer profile, and licence links. For Plus, record that the image stays local and its subscription download date when known; otherwise record the application date and that Patrick supplied an existing download. Do not record account details. For a verified free photo, explicitly stage only this image with `git add -f -- configs/workspace/wallpaper/current.jpg` so it can be tracked despite the default ignore rule. For other restricted licences, establish the permitted storage before proceeding.
2. Verify both GNOME URI settings and the image dimensions. Inspect the live desktop through a screenshot when available. Report separately if only settings could be checked; do not claim visual verification from settings alone. To compare image files, compare their SHA-256 hashes, for example with `sha256sum`. Never pass image buffers to assertions that generate diffs: a failed deep-equality assertion can exhaust system memory while formatting its error. Compare only short hash strings and print a short mismatch message. Different encoders or commit-hook settings can produce different JPEG bytes; hash equality establishes identical files, not equivalent appearance. Do not rebuild the source image just to check GNOME settings.
3. Run `npm run check`, fix failures caused by this change, and report unrelated failures. Inspect the staged file list: a Plus image must appear only as deletion of the old free image, or not appear at all. Commit only the task files using the repository's normal hooks, for example `feat(workspace): replace Unsplash wallpaper`. Do not push. Explain that restoring a Plus wallpaper on another machine requires its authorised download because the image is not committed.
4. The image hook can re-encode JPEG files. After committing, run `node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --refresh --verbose` to reload the committed bytes without another encoding pass. Verify the final settings, dimensions, and task working-tree state.

Report the photo, final size, commit, and any verification limits, including a pending login or download. Remove temporary downloads and previews created by this run after success; preserve a file Patrick supplied unless he asks to remove it. The skill invocation authorises replacing the wallpaper, applying it to the live desktop, and committing the permitted task files; no extra confirmation is needed for those actions.

When changing the image helper, run the bounded tests below. These small synthetic-image tests cover JPEG quality loss, image orientation, and invalid input without changing GNOME or the live wallpaper. The systemd scope limits total process memory to 256 MiB and disables swap for this run; `timeout` limits elapsed time to 15 seconds. Keep any additional image diagnostics in a separate process with a time limit and a memory limit; never reproduce an unbounded buffer assertion on the workstation.

```bash
systemd-run --user --scope --quiet -p MemoryMax=256M -p MemorySwapMax=0 timeout 15s node --max-old-space-size=128 --test .agents/skills/unsplash-wallpaper/scripts/wallpaper-image.test.ts
```
