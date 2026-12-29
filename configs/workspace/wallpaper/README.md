# Desktop wallpaper

`current.jpg` is the single GNOME wallpaper. Each update replaces this file. Verified free photos can be tracked in Git; Unsplash+ photos stay local and Git-ignored. The photo has its own licence, separate from the repository's MIT licence.

* Source: [Skyscrapers at night in Bangkok, Unsplash photo `ztvIglGgf3Q`](https://unsplash.com/photos/ztvIglGgf3Q).
* Photographer: [`Polina Kuzovkova`](https://unsplash.com/@p_kuzovkova).
* Licence: [Unsplash+](https://unsplash.com/plus/license), confirmed on the photo page.
* Image: 1920 × 1080 JPEG, quality 90, cropped from the centre of the 4547 × 3031 download without upscaling.
* Applied: 29 December 2026, using an existing download supplied by Patrick.
* Storage: The image stays local and Git-ignored. Restoring it on another machine requires an authorised download there.

Use [`/unsplash-wallpaper URL`](../../../.agents/skills/unsplash-wallpaper/SKILL.md) to download, crop, replace, apply, and commit a photo. The skill checks the live monitor size before preparing the image. It sets both light and dark GNOME backgrounds directly to this repository file and refreshes the fixed URI. Run it in the live GNOME session; no Dotbot run is required.

If the photo does not have the aspect ratio of the screen, add `--position` to select the part to keep: `centre` (default), `north`, `south`, `east`, `west`, `attention`, or a focus point. For example, `--position south` keeps the bottom of a tall photo, and `--position 30/50` centres the crop on the point 30% from the left and 50% from the top.

For Unsplash+, the skill reuses an authorised browser session or asks you to sign in. If browser control is unavailable, download the photo through your existing subscription and give the agent its local path. It uses that file without storing credentials. The [subscription terms](https://unsplash.com/plus/terms) restrict storage on shared servers and asset libraries, so only the source details and workflow changes are committed. To restore a Plus wallpaper on another machine, download it there through your authorised account and run the skill again.

To reapply the existing file after moving the repository or changing GNOME settings:

```bash
node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --refresh
```
