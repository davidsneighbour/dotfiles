# Desktop wallpaper

This folder holds the single GNOME wallpaper. The wallpaper is local state, so Git ignores it and a new photo causes no commit.

| File | Content |
| --- | --- |
| `current.jpg` | The wallpaper. Each update replaces this file. |
| `current.md` | Source, photographer, licence, crop, and date of the current photo. |

A new clone has no wallpaper. Run the skill once on each workstation. The photo has its own licence, separate from the repository's MIT licence.

Use [`/unsplash-wallpaper URL`](../../../.agents/skills/unsplash-wallpaper/SKILL.md) to download, crop, replace, and apply a photo. The skill checks the live monitor size before preparing the image. It sets both light and dark GNOME backgrounds directly to this repository file and refreshes the fixed URI. Run it in the live GNOME session; no Dotbot run is required.

If the photo does not have the aspect ratio of the screen, add a position after the URL to select the part to keep: `centre` (default), `north`, `south`, `east`, `west`, `attention`, or a focus point. For example, `south` keeps the bottom of a tall photo, and `30/50` centres the crop on the point 30% from the left and 50% from the top.

For Unsplash+, the skill reuses an authorised browser session or asks you to sign in. If browser control is unavailable, download the photo through your existing subscription and give the agent its local path. It uses that file without storing credentials. The [subscription terms](https://unsplash.com/plus/terms) restrict storage on shared servers and asset libraries, so do not add these images to Git.

To reapply the existing file after moving the repository or changing GNOME settings:

```bash
node .agents/skills/unsplash-wallpaper/scripts/wallpaper.ts --refresh
```
