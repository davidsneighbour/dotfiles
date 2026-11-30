---
name: dnb-repoimage
description: Replace or refresh the repository header image of this dotfiles repository. The main image is .github/images/mainrepo.jpg; every header image (README header, social image, rofi dialog header) is cropped from it. Use for /dnb-repoimage, when the user adds a new photo to .github/images/ or asks to change the repository or rofi header image, when .github/images/mainrepo.jpg changes, or when the helper's --check reports stale header images.
---

# Repository header image

The main image is `.github/images/mainrepo.jpg`. It keeps the same file name for every photo, so `git log -- .github/images/mainrepo.jpg` shows all header photos over time. Every other header image is made from it. [`targets.json`](targets.json) lists these images, their exact sizes, where they are used, and the crop focus.

Never edit a header image by hand. Change the main image or `targets.json`, then make the images again with the helper.

Keep `mainrepo.jpg` byte-for-byte as downloaded. Do not optimise or re-encode it. `lint-staged.config.ts` excludes it from the `sharp-lint-staged` commit hook.

## Helper

Run the helper from the repository root. It reads [`targets.json`](targets.json). Paths in that file are relative to the repository root.

```bash
node --experimental-strip-types .agents/skills/dnb-repoimage/scripts/repo-image.ts --check
```

* `--check`: writes nothing. It prints one line for each image: `current`, `stale`, `missing`, or `wrong-size`. It exits with 1 when an image is not `current`. It compares pixels with a tolerance, so a re-encode by the `sharp-lint-staged` commit hook stays `current`. A small change of the focus point can also stay `current`.
* `--write`: crops and writes all images.
* `--list`: prints path, size, and usage of each image.
* `--focus-y NUMBER` and `--focus-x NUMBER`: try another crop centre for this run only. 0 is the top or left edge, 1 is the bottom or right edge.
* `--preview FILE`: also writes a contact sheet of all crops. Put it in the scratchpad.
* `--verbose`: prints the crop box of each image.

The crop is the largest box with the aspect ratio of the image, centred on the focus point and kept inside the photo. The focus is `focusX` and `focusY` in `targets.json`. Choose it again for each new photo in step 5. An image entry can have its own `focusX` or `focusY`.

## When to start

* The user types `/dnb-repoimage`, or asks to change the header image.
* `git status --short .github/images` shows a new image file, or shows `mainrepo.jpg` as changed.
* The helper's `--check` reports an image that is not `current`.

If none of these is true and `--check` reports all images as `current`, tell the user that there is nothing to do.

## Procedure

1. **Find the new photo.** Use the path that the user gives. Otherwise look for a new or changed file with `git status --short .github/images`. If you find more than one candidate, ask which one to use.
2. **Collect the licence facts.** Unsplash file names have the form `<name>-<id>-unsplash.jpg`. The photo ID is the 11 characters before `-unsplash`, for example `AbCdEfGh-12`, and `https://unsplash.com/photos/<id>` opens the photo page. Ask the user whether the licence is the Unsplash License or the Unsplash+ License, unless they said so. Do not assume that it is the same licence as the old photo. For a photo that is not from Unsplash, ask for the source and the licence.
3. **Note the old photo.** Read the "Original filename" line in [`.github/images/README.md`](../../../.github/images/README.md). You need it in step 8.
4. **Replace the main image.** Move the new photo over the old one, so Git records a change of `mainrepo.jpg` and not a new file:

   ```bash
   mv -- .github/images/<new-photo>.jpg .github/images/mainrepo.jpg
   ```

   If the user only changed `mainrepo.jpg`, skip this step.
5. **Choose the focus.** Run `--check --preview <scratchpad>/repoimage-preview.jpg` and look at the preview image. If the subject is cut off in a crop, try other `--focus-y` values. Use the value of the user if they gave one. When you keep a value other than the current one, write it into `focusY` in `targets.json`.
6. **Write the images.** Run `--write`, then `--check`. Every line must say `current`. Show the user the preview, or describe it if you cannot show it.
7. **Update the README.** In [`.github/images/README.md`](../../../.github/images/README.md), keep the format that is there and change:
   * "Original filename": the name of the new photo before the rename.
   * "Source": the link to the photo page.
   * "Licence": the licence and its link.
   * "Files under this licence": `mainrepo.jpg` and every path from `--list`.
8. **Remove uses of the old photo.** Search for the old file name, and for its photo ID, outside `node_modules`, `protected`, and `CHANGELOG.md`:

   ```bash
   git grep -n -e '<old-file-name>' -e '<old-id>'
   ```

   Change each hit to `mainrepo.jpg` or remove it. If a file with the old name still exists in the repository, remove it with `git rm`. Do not change `CHANGELOG.md`, because it records history.
9. **New uses.** If a new place needs a header image in a size that is not in `targets.json`, add an entry with `path`, `width`, `height`, and a short `usage` note. Then run `--write` again. When you remove the last use of an image, ask the user before you delete the image and its entry. `header-social.jpg` and `header-1800x900.jpg` are used outside the repository, so a search finds no use of them. Never treat them as unused.
10. **Verify and commit.** Run `npm run check`. Commit `mainrepo.jpg`, the changed header images, the README, and `targets.json` if it changed, as `AGENTS.md` describes, for example `docs(theme): replace repository header image`. After the commit, run `--check` again: the commit hook can re-encode the images, and they must still be `current`.

## Tell the user

* rofi reads its header image each time it opens, so the new image shows on the next open.
* `header-social.jpg` is the GitHub social preview. Neither `gh` nor the GitHub API can upload it: the GraphQL `Repository` fields `openGraphImageUrl` and `usesCustomOpenGraphImage` are read-only, and `updateRepository` has no image field. Tell the user to upload it in **Settings → General → Social preview** of the repository.
* `header-1800x900.jpg` is used in blog posts outside this repository. Tell the user that it changed.
* Say which focus value you used.
