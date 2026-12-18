# Desktop wallpaper

[`current.jpg`](current.jpg) is the single GNOME wallpaper. Each update replaces this file; Git records the previous versions. The photo has its own licence, separate from the repository's MIT licence.

* Source: [Red Neon Motel Lights at Night](https://unsplash.com/photos/person-looking-at-neon-motel-sign-Z125T1fRntY).
* Photographer: [William Corbett](https://unsplash.com/@channelraven).
* Licence: [Unsplash License](https://unsplash.com/license).
* Image: 1920 × 1080 JPEG, quality 90 before the commit image hook, with a centre crop.

Use [`/unsplash-wallpaper URL`](../../../.agents/skills/unsplash-wallpaper/SKILL.md) to download, crop, replace, apply, and commit a photo. The skill checks the live monitor size before preparing the image. It sets both light and dark GNOME backgrounds directly to this repository file and refreshes the fixed URI. Run it in the live GNOME session; no Dotbot run is required.

To reapply the existing file after moving the repository or changing GNOME settings:

```bash
node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --refresh
```
