# Desktop wallpaper

`current.jpg` is the single GNOME wallpaper. Each update replaces this file. Verified free photos can be tracked in Git; Unsplash+ photos stay local and Git-ignored. The photo has its own licence, separate from the repository's MIT licence.

* Source: [Closed glass-panel window inside dark room](https://unsplash.com/photos/closed-glass-panel-window-inside-dark-room-xl2piFfdzyA).
* Photographer: [Josh Nuttall](https://unsplash.com/@jjnuttall).
* Licence: [Unsplash License](https://unsplash.com/license).
* Image: 1920 × 1080 JPEG, quality 90, resized from a 4000 × 2250 crop of the 4000 × 4000 download. The crop starts 751 pixels below the top, retains the full width, and centres the window vertically.
* Applied: 20 December 2026.
* Storage: The verified free photo is tracked in Git.

Use [`/unsplash-wallpaper URL`](../../../.agents/skills/unsplash-wallpaper/SKILL.md) to download, crop, replace, apply, and commit a photo. The skill checks the live monitor size before preparing the image. It sets both light and dark GNOME backgrounds directly to this repository file and refreshes the fixed URI. Run it in the live GNOME session; no Dotbot run is required.

For Unsplash+, the skill reuses an authorised browser session or asks you to sign in. If browser control is unavailable, download the photo through your existing subscription and give the agent its local path. It uses that file without storing credentials. The [subscription terms](https://unsplash.com/plus/terms) restrict storage on shared servers and asset libraries, so only the source details and workflow changes are committed. To restore a Plus wallpaper on another machine, download it there through your authorised account and run the skill again.

To reapply the existing file after moving the repository or changing GNOME settings:

```bash
node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --refresh
```
