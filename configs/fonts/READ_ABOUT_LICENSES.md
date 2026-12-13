# Font licenses

The tracked font files in this directory are available under open source licences and if you are not me and want to use them read their individual license and see if that works out for you. I add the font files and references to places where you can download/update them if that is not included in the official readme files.

Again: Free as in Open Source according to their individual License.

The compact dotfiles typography set lives in [`System/`](System/). It uses Recursive Sans Linear for UI/content and Monaspace Argon for code/data. The retained Recursive and Monaspace roots each contain their upstream license file.

## Licensed fonts

The folders `AkwePro`, `BahnPro`, `Nagasaki`, `Panton`, `Tomkin`, and `Verb` have licences that are not permissive and do not permit redistribution. They are not part of this repository. Their source is `protected/fonts/`, and each folder there contains a `README-LICENSE.md` notice.

The protected Dotbot profile runs [`copy-licensed-fonts.sh`](copy-licensed-fonts.sh). It copies each folder in `protected/fonts/` to this folder, so the fonts load at login, before the vault is unlocked, and then refreshes the font cache. It copies a folder only when Git ignores its path in this folder. When you add a licensed font to `protected/fonts/`, add its folder to the list in the root `.gitignore` first. Run `configs/fonts/copy-licensed-fonts.sh --verbose` to copy the fonts by hand.
