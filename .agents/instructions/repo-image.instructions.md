---
applyTo: ".github/images/**,configs/session/i3/header-*.jpg,.agents/skills/dnb-repoimage/**"
---

# Repository header image

`.github/images/mainrepo.jpg` is the main image. All header images, including the rofi dialog header `configs/session/i3/header-1800x600.jpg`, are cropped from it.

* When `mainrepo.jpg` changes, or a new photo is added to `.github/images/`, follow the [dnb-repoimage skill](../skills/dnb-repoimage/SKILL.md).
* Do not edit a header image by hand. Change the main image or the skill's `targets.json`, then run the skill's helper.
* Keep the name `mainrepo.jpg` for every photo, so its Git history shows all header photos. Record the original file name, source, and licence in `.github/images/README.md`.
