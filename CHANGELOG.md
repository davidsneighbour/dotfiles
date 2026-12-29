# Changelog

## [3.15.1](https://github.com/davidsneighbour/dotfiles/compare/v3.15.0...v3.15.1) (2026-12-29)

### Refactor

* **workspace:** keep the wallpaper out of git ([ec5d6e6](https://github.com/davidsneighbour/dotfiles/commit/ec5d6e6b4373725cdf3752ddecc82c54b3b6fdab))

## [3.15.0](https://github.com/davidsneighbour/dotfiles/compare/v3.14.0...v3.15.0) (2026-12-29)

### Feat

* **workspace:** add a file manager script to copy the path from root ([845b52a](https://github.com/davidsneighbour/dotfiles/commit/845b52a7adeff7d8842bd38d1e6b71c4dd0ed405))
* **workspace:** add a focus point to the wallpaper crop ([0e5c078](https://github.com/davidsneighbour/dotfiles/commit/0e5c0781f54528a48d152ef88e2b216128ab637f))
* **workspace:** document the wallpaper crop position option ([69fb2ab](https://github.com/davidsneighbour/dotfiles/commit/69fb2abfd1632c4086cf530d2a736cd3859a9173))
* **workspace:** replace Unsplash wallpaper ([5e60be4](https://github.com/davidsneighbour/dotfiles/commit/5e60be48164a5a07f6bcace63125511e8502043b))
* **workspace:** replace Unsplash wallpaper ([bc745a3](https://github.com/davidsneighbour/dotfiles/commit/bc745a30dca19630ed9a91b8b8156c36ff0b6132))

### Fix

* **workspace:** refuse control characters in copied paths ([f63241b](https://github.com/davidsneighbour/dotfiles/commit/f63241b69adb65e34a9c52b8fb33ccdb7aa4b615))

### Build

* **deps:** update stirlingtools/stirling-pdf docker tag to v3.6.3 ([#704](https://github.com/davidsneighbour/dotfiles/issues/704)) ([a118f5f](https://github.com/davidsneighbour/dotfiles/commit/a118f5fdcc17b52a8f7dfff0ece8ed043736d091))
* **deps:** update valkey/valkey docker tag to v9.2 ([#705](https://github.com/davidsneighbour/dotfiles/issues/705)) ([bce7ef9](https://github.com/davidsneighbour/dotfiles/commit/bce7ef99609604011db011eb1020f98720b41297))

## [3.14.0](https://github.com/davidsneighbour/dotfiles/compare/v3.13.0...v3.14.0) (2026-12-29)

### Feat

* **tools:** add a file manager script to copy files for the remarkable ([8358575](https://github.com/davidsneighbour/dotfiles/commit/8358575105a2e01ef029f0c78b47d73d3d45abda))
* **tools:** add remarkable-sync for the tablet transfer folder ([1250099](https://github.com/davidsneighbour/dotfiles/commit/1250099bf53a63c6ac9159daebab272c03dce671))
* **tools:** convert remarkable handwriting to pdf and add a backup command ([cddada7](https://github.com/davidsneighbour/dotfiles/commit/cddada7eb783494b3a72649fd2b4f85d523a8e5a))

### Fix

* **bashrc:** restore scheduled mailbox monitor ([d7aaf69](https://github.com/davidsneighbour/dotfiles/commit/d7aaf697778f87c9c7befec254e9f064a68c6a76))
* **tools:** keep remarkable downloads inside the sync folder ([b752fd7](https://github.com/davidsneighbour/dotfiles/commit/b752fd722eabff21037152c85e0a6eeb0c177669))
* **tools:** refuse links in remarkable document archives ([7982959](https://github.com/davidsneighbour/dotfiles/commit/7982959e5aaa44ce974c199d0cd907a88cfab339))

### Refactor

* **bashrc:** remove the old remarkable transfer helper ([f7ca44d](https://github.com/davidsneighbour/dotfiles/commit/f7ca44dbd2b9a12204b1cf37490806f714e8e423))

### Docs

* **configs:** explain how to find the remarkable ip address ([b9fbebc](https://github.com/davidsneighbour/dotfiles/commit/b9fbebc5bbb4d98d28db941bc9dc653522b292c5))
* **configs:** record remarkable ssh access and known_hosts location ([c67838a](https://github.com/davidsneighbour/dotfiles/commit/c67838a16cb645839f36165a52367cf4354b1e60))
* **configs:** record the remarkable dhcp reservation ([1bdc2d8](https://github.com/davidsneighbour/dotfiles/commit/1bdc2d8848e0d480fb1a189f3141c92e3292cbb3))

## [3.13.0](https://github.com/davidsneighbour/dotfiles/compare/v3.12.1...v3.13.0) (2026-12-28)

### Feat

* **tools:** add a flatpak step to upgrade ([45441da](https://github.com/davidsneighbour/dotfiles/commit/45441da4590e5845b76272ce293f1be2c2c87f23))
* **tools:** add upgrade command for all packaging systems ([b9b7c80](https://github.com/davidsneighbour/dotfiles/commit/b9b7c8064e331db7cff328593936048e2e3baba6))
* **workspace:** add gradia installer and screenshot shortcut ([1f2d558](https://github.com/davidsneighbour/dotfiles/commit/1f2d558b7d10a91a568f5e7637bdc05bc7a8b1e0))

### Fix

* **tools:** always drop cached sudo rights before upgrade steps without sudo ([e64163e](https://github.com/davidsneighbour/dotfiles/commit/e64163e01fa1c6c21623cd4a4f4d2859c5033d30))
* **tools:** drop cached sudo rights before the hugo upgrade step ([cb2bf3e](https://github.com/davidsneighbour/dotfiles/commit/cb2bf3e338275717d53b9cd8a434b545a12e8da6))
* **tools:** limit sudo and download exposure in upgrade ([51bb31d](https://github.com/davidsneighbour/dotfiles/commit/51bb31daea17d108b4accc62c028edaa3c1642d5))
* **workspace:** remove duplicate GNOME Files bookmarks ([4993f0a](https://github.com/davidsneighbour/dotfiles/commit/4993f0aca28b51b30c78f4e2b1585c89e7ab320b))
* **workspace:** unmount google drive cleanly when the unit stops ([8d59694](https://github.com/davidsneighbour/dotfiles/commit/8d596943169ea8f8c8edba9d1228090c67b94fd3))

### Docs

* **tools:** list what upgrade does not cover ([67d9285](https://github.com/davidsneighbour/dotfiles/commit/67d9285ee341e3fc95f951b313f2c5dde25f0ea7))

### Chore

* **workspace:** refresh GNOME Files bookmark order ([8066267](https://github.com/davidsneighbour/dotfiles/commit/8066267eafd38fee886ca3408a1ac0f6aed0fec3))

## [3.12.1](https://github.com/davidsneighbour/dotfiles/compare/v3.12.0...v3.12.1) (2026-12-26)

### Fix

* **hooks:** allow commits that contain only lock files ([65b9f07](https://github.com/davidsneighbour/dotfiles/commit/65b9f079bea84c96e132515ab1d2bef4f6a081df))
* **hooks:** restore the secret scan rules ([24a2157](https://github.com/davidsneighbour/dotfiles/commit/24a2157f060ea3522144bf27e126d9afbefbb9c0))
* **hooks:** scan files that match .gitignore for secrets ([2d2e603](https://github.com/davidsneighbour/dotfiles/commit/2d2e603a94af598ef36ddd8b49d3645c4994b4da))

### Build

* **deps:** update all penpot images to 2.20 ([40fed35](https://github.com/davidsneighbour/dotfiles/commit/40fed35b5335857343ae030b8dcf50942ddf71ba)), references [#702](https://github.com/davidsneighbour/dotfiles/issues/702) [#703](https://github.com/davidsneighbour/dotfiles/issues/703)
* **deps:** update dependency playwright to v1.66.1 ([#694](https://github.com/davidsneighbour/dotfiles/issues/694)) ([399b8e3](https://github.com/davidsneighbour/dotfiles/commit/399b8e361f0338a98e448ccf34472363dfd5ff22))
* **deps:** update dependency playwright to v1.66.1 ([#695](https://github.com/davidsneighbour/dotfiles/issues/695)) ([190f396](https://github.com/davidsneighbour/dotfiles/commit/190f396142c27404ed5d034f1d4b31ef2105e991))
* **deps:** update dependency typescript to v7.1.2 ([#699](https://github.com/davidsneighbour/dotfiles/issues/699)) ([77a57b5](https://github.com/davidsneighbour/dotfiles/commit/77a57b58149b68704eedc1961e3caafcce417e73))
* **deps:** update dependency typescript to v7.1.2 ([#700](https://github.com/davidsneighbour/dotfiles/issues/700)) ([0289776](https://github.com/davidsneighbour/dotfiles/commit/02897769ecda281618346904b4b2ad2c47561726))
* **deps:** update dependency typescript to v7.1.2 ([#701](https://github.com/davidsneighbour/dotfiles/issues/701)) ([6bb34e9](https://github.com/davidsneighbour/dotfiles/commit/6bb34e9e8376569e5abf1b0709c4c02144b1edc9))
* **deps:** update openproject/hocuspocus docker tag to v17.9.12 ([#690](https://github.com/davidsneighbour/dotfiles/issues/690)) ([070976d](https://github.com/davidsneighbour/dotfiles/commit/070976d87fdc8f2574163dd2ac8dc562843bafdd))
* **deps:** update openproject/openproject docker tag to v17.9.12 ([#691](https://github.com/davidsneighbour/dotfiles/issues/691)) ([941d4ad](https://github.com/davidsneighbour/dotfiles/commit/941d4ad110068e0b90de6c7fca42e765d71aa8f7))
* **deps:** update versions in package fragments ([c1f3bd8](https://github.com/davidsneighbour/dotfiles/commit/c1f3bd8d56754813d3b79bff40f19f7fca18a442))

## [3.12.0](https://github.com/davidsneighbour/dotfiles/compare/v3.11.0...v3.12.0) (2026-12-26)

### Feat

* **clockify:** open the form with Ctrl+Shift+Alt+T ([8b74098](https://github.com/davidsneighbour/dotfiles/commit/8b74098fb3d35b500d46e2c36166df0b353a5e7a))

### Refactor

* **clockify:** move the Clockify app to the time repository ([2340ddd](https://github.com/davidsneighbour/dotfiles/commit/2340dddd0153269d599dbd19f7009b134b299e0b))

### Build

* **deps:** update dependencies ([55e675e](https://github.com/davidsneighbour/dotfiles/commit/55e675e9863d3bace65d6a1296cb1296a42e9b20))

## [3.11.0](https://github.com/davidsneighbour/dotfiles/compare/v3.10.0...v3.11.0) (2026-12-25)

### Feat

* **bashrc:** default skillz to the profile of the current host ([711c893](https://github.com/davidsneighbour/dotfiles/commit/711c893028fb094f6b442a3834ff4937909b99b3))
* **workspace:** add terminal and accounting scripts to GNOME Files ([56a3bed](https://github.com/davidsneighbour/dotfiles/commit/56a3bedb3d6fbed83f375d2a2ee8c0e3899131cd))
* **workspace:** replace Unsplash wallpaper ([a7dabf0](https://github.com/davidsneighbour/dotfiles/commit/a7dabf089c964b2fff56a3dc7efd33b3902e80c7))

### Fix

* **accounting:** read the GNOME Files selection from encoded URIs ([9d2ad0e](https://github.com/davidsneighbour/dotfiles/commit/9d2ad0efb77c8418fdea438d55e2dcffb21b5cb9))
* add exo 2 font to local fonts ([7c90638](https://github.com/davidsneighbour/dotfiles/commit/7c906381a0ccca83a66b63c57c2296eac9806b10))
* cleanup file locations for dotfiles config schema ([4db45fb](https://github.com/davidsneighbour/dotfiles/commit/4db45fbf304106f7fc4439ce69cafdf079d3cb4b))
* **config:** point schema references to their new locations ([aa7ca45](https://github.com/davidsneighbour/dotfiles/commit/aa7ca453f6c17177f6d7bab07b8938585961bacd))

### Build

* **deps:** override domutils for security fixes ([51197b0](https://github.com/davidsneighbour/dotfiles/commit/51197b0bf45e4bbad9196cdebf8787d8c64bc42b)), references [#339](https://github.com/davidsneighbour/dotfiles/issues/339) [#342](https://github.com/davidsneighbour/dotfiles/issues/342) [#343](https://github.com/davidsneighbour/dotfiles/issues/343)
* **deps:** update dependencies ([66ab493](https://github.com/davidsneighbour/dotfiles/commit/66ab493607ca6bf0a16bd9734af2bcb3fc7dabf6))
* **deps:** update dependency datasette to v0.65.7 ([#685](https://github.com/davidsneighbour/dotfiles/issues/685)) ([aeebdc1](https://github.com/davidsneighbour/dotfiles/commit/aeebdc19164360070be20720f443facd7661e8fc))
* **deps:** update docker.io/library/redis:8.12.2 docker digest to 1a83f85 ([#686](https://github.com/davidsneighbour/dotfiles/issues/686)) ([4054ac3](https://github.com/davidsneighbour/dotfiles/commit/4054ac378efad60bf01827c4c835db3326fae841))
* **deps:** update memcached:1.6 docker digest to 7556bda ([#680](https://github.com/davidsneighbour/dotfiles/issues/680)) ([d4c0c59](https://github.com/davidsneighbour/dotfiles/commit/d4c0c59fc97a2491ee540c7e126a57cc0917756f))
* **deps:** update npm tool dependencies ([f7aa035](https://github.com/davidsneighbour/dotfiles/commit/f7aa035647986ea9a427abc854eb9e8be80504be)), references [#678](https://github.com/davidsneighbour/dotfiles/issues/678) [#679](https://github.com/davidsneighbour/dotfiles/issues/679) [#681](https://github.com/davidsneighbour/dotfiles/issues/681) [#682](https://github.com/davidsneighbour/dotfiles/issues/682) [#683](https://github.com/davidsneighbour/dotfiles/issues/683) [#684](https://github.com/davidsneighbour/dotfiles/issues/684)
* **deps:** update postgres:17 docker digest to 00bac32 ([#687](https://github.com/davidsneighbour/dotfiles/issues/687)) ([0e49e32](https://github.com/davidsneighbour/dotfiles/commit/0e49e3276e509e2fabfb60f3c76fa49a9ba54243))
* **deps:** update postgres:18 docker digest to 5bf055c ([#676](https://github.com/davidsneighbour/dotfiles/issues/676)) ([13c711e](https://github.com/davidsneighbour/dotfiles/commit/13c711e365292b7ed86a1d892f53cb413f180c1d))
* **deps:** update valkey/valkey:9.1 docker digest to 9ab374a ([#677](https://github.com/davidsneighbour/dotfiles/issues/677)) ([4ae8a5b](https://github.com/davidsneighbour/dotfiles/commit/4ae8a5b52cbf6babdd6202782d77ad08eabb960c))

## [3.10.0](https://github.com/davidsneighbour/dotfiles/compare/v3.9.2...v3.10.0) (2026-12-22)

### Feat

* **bashrc:** add dnb_ui_status live status line ([fd03d87](https://github.com/davidsneighbour/dotfiles/commit/fd03d87a8376699fe49a6ee7f39851afcf17fa6e))
* **configs:** add confirmed Google Drive pushes ([1ad5bcf](https://github.com/davidsneighbour/dotfiles/commit/1ad5bcf015a6f8055c2fa12d623b28b4423deb25))
* **configs:** review Drive duplicate copies before removal ([e3169a0](https://github.com/davidsneighbour/dotfiles/commit/e3169a097f413c3f744bfc15f170b4fd8dcc1807))
* **storage:** sync one Google Drive folder or file with gdrive-pull ([3abfbc6](https://github.com/davidsneighbour/dotfiles/commit/3abfbc605794f4f2c80a5845d8cb832be03a2428))
* **workspace:** add tiered vault backup retention ([dea1964](https://github.com/davidsneighbour/dotfiles/commit/dea19646c84a3a2f2e2bd249221bd3d195be87f5))
* **workspace:** update the monthly Accounting bookmark ([6c0d44f](https://github.com/davidsneighbour/dotfiles/commit/6c0d44ff49b5900357b7dea7ff1da2130108d672))

### Fix

* **configs:** preserve native documents during Drive pushes ([dbb4736](https://github.com/davidsneighbour/dotfiles/commit/dbb47367eaf8fb328a4b4e2358134035bf5f4713))
* **storage:** replace control characters in rclone output lines ([d57eaaf](https://github.com/davidsneighbour/dotfiles/commit/d57eaaf585ebfeebc2f997c8893b1bddf7a90c44))
* **workspace:** handle blocked Drive downloads with per-file acknowledgement ([d8d0bae](https://github.com/davidsneighbour/dotfiles/commit/d8d0baef93a6bfb058919b1752d3486ee641cc1b))
* **workspace:** preserve local GNOME Files bookmarks ([98e524c](https://github.com/davidsneighbour/dotfiles/commit/98e524c1baa726f05b2160183ca28e8ef268fdd1))

### Docs

* **fix:** update first steps ([98be79e](https://github.com/davidsneighbour/dotfiles/commit/98be79e7ee9538a6bc599fa0aaa9853fd38dedc4))
* **general:** correct hal2025 prompt filename and heading ([0456547](https://github.com/davidsneighbour/dotfiles/commit/04565472a1d2d2032843027ba98206e868684321))

### Build

* **deps:** update penpotapp/frontend:2.18 docker digest to 65109ce ([#672](https://github.com/davidsneighbour/dotfiles/issues/672)) ([c29cf38](https://github.com/davidsneighbour/dotfiles/commit/c29cf3823fa4536389213cf7c91cd54d73b8f48a))
* **deps:** update penpotapp/mcp:2.18 docker digest to e882a74 ([#673](https://github.com/davidsneighbour/dotfiles/issues/673)) ([33396ee](https://github.com/davidsneighbour/dotfiles/commit/33396ee2dfcb54db69f61ff87b5bc5a5c720eb34))
* **deps:** update postgres:15 docker digest to dc40939 ([#674](https://github.com/davidsneighbour/dotfiles/issues/674)) ([7986247](https://github.com/davidsneighbour/dotfiles/commit/7986247f49f2d6490341632f696bf3700c58d939))
* **deps:** update postgres:17 docker digest to 1b1eb5b ([#675](https://github.com/davidsneighbour/dotfiles/issues/675)) ([811505b](https://github.com/davidsneighbour/dotfiles/commit/811505ba08abd86cceb6bfd20941d72c1d30de69))

## [3.9.2](https://github.com/davidsneighbour/dotfiles/compare/v3.9.1...v3.9.2) (2026-12-21)

### Build

* **deps:** update louislam/uptime-kuma:2 docker digest to d4cc60d ([#668](https://github.com/davidsneighbour/dotfiles/issues/668)) ([0337361](https://github.com/davidsneighbour/dotfiles/commit/03373612101eabf464781cb2a4cc9bb6971678a3))
* **deps:** update memcached:1.6 docker digest to fce598f ([#669](https://github.com/davidsneighbour/dotfiles/issues/669)) ([e27db58](https://github.com/davidsneighbour/dotfiles/commit/e27db58f711ccc85dfcb9f15916b7a516333c8b7))
* **deps:** update penpotapp/backend:2.18 docker digest to 431f253 ([#670](https://github.com/davidsneighbour/dotfiles/issues/670)) ([e084229](https://github.com/davidsneighbour/dotfiles/commit/e0842292261918d6b4a4692c4bcba538d9a6c2df))
* **deps:** update penpotapp/exporter:2.18 docker digest to 60679fc ([#671](https://github.com/davidsneighbour/dotfiles/issues/671)) ([77f3eac](https://github.com/davidsneighbour/dotfiles/commit/77f3eacf87e452c9e575ce70eb53874856640f7e))

## [3.9.1](https://github.com/davidsneighbour/dotfiles/compare/v3.9.0...v3.9.1) (2026-12-21)

### Docs

* document Raspberry Pi maintenance and vault setup ([62d32d1](https://github.com/davidsneighbour/dotfiles/commit/62d32d16714769e4a5a61ebaade30abc9c75cb47))

## [3.9.0](https://github.com/davidsneighbour/dotfiles/compare/v3.8.0...v3.9.0) (2026-12-20)

### Feat

* **workspace:** replace Unsplash wallpaper ([46ce382](https://github.com/davidsneighbour/dotfiles/commit/46ce382f9f3cd7567f908e66c1ef70feb48a151c))

### Fix

* **containers:** update compatible Gotenberg image ([87f4dfe](https://github.com/davidsneighbour/dotfiles/commit/87f4dfe16ecc52e6895c5014cc7cf4b894818907))
* **containers:** update Paperless stack image pins ([066e9c4](https://github.com/davidsneighbour/dotfiles/commit/066e9c4bc375bf6918b049d622d0b9bdefd919cb))
* **workspace:** refresh followed sync status continuously ([e3c2648](https://github.com/davidsneighbour/dotfiles/commit/e3c264868e6813c1af44730ae3c1c7013e85f55d))
* **workspace:** restore Discord tray startup during setup ([efe9a74](https://github.com/davidsneighbour/dotfiles/commit/efe9a745383b6cc89e7ab233ebe2c33f02bee385))

### Build

* **deps:** update budtmo/docker-android:emulator_14.0 docker digest to 777bdf6 ([#666](https://github.com/davidsneighbour/dotfiles/issues/666)) ([506e571](https://github.com/davidsneighbour/dotfiles/commit/506e5719e8496fc109c9c9df007ee44797f38795))
* **deps:** update docker.io/apache/tika:latest docker digest to 12c38d0 ([#667](https://github.com/davidsneighbour/dotfiles/issues/667)) ([eb75fa1](https://github.com/davidsneighbour/dotfiles/commit/eb75fa1d0dea32cce64b7fdcf25ce9a5e3b21fce))

## [3.8.0](https://github.com/davidsneighbour/dotfiles/compare/v3.7.0...v3.8.0) (2026-12-20)

### Feat

* **agents:** use independent AI tooling installer ([22c897d](https://github.com/davidsneighbour/dotfiles/commit/22c897d67a536095ed11ee15d06b6862981550a7))
* **workspace:** add Tasks to the Argos work menu ([d47b9db](https://github.com/davidsneighbour/dotfiles/commit/d47b9db8f52875321d6b414f7869748ae560764e))
* **workspace:** add Unsplash wallpaper skill and apply motel photo ([38b421c](https://github.com/davidsneighbour/dotfiles/commit/38b421c7e085b130f0334fc8f480fd447b2a5959))
* **workspace:** centre window in Unsplash wallpaper ([a454099](https://github.com/davidsneighbour/dotfiles/commit/a454099cccc296661af37da8115e42de63ff199c))
* **workspace:** follow Google Drive sync status ([ef8333f](https://github.com/davidsneighbour/dotfiles/commit/ef8333f2f25fdf7b2a0ff3afa8b356a7ea8e4a03))
* **workspace:** replace wallpaper with local Unsplash+ photo ([fbe50f5](https://github.com/davidsneighbour/dotfiles/commit/fbe50f542ed29bc98d59068e3a5b14c27441cfc5))
* **workspace:** report Google Drive sync differences and errors ([96067aa](https://github.com/davidsneighbour/dotfiles/commit/96067aaea35c66211a6861b30d6bebd04f398f31))

### Fix

* **dotbot:** add taskbar icon saturation setting ([5be2f52](https://github.com/davidsneighbour/dotfiles/commit/5be2f52042bf7375d46fbc351624f76fecbcf3f2))
* **nanny:** preserve the current package version ([0b6e854](https://github.com/davidsneighbour/dotfiles/commit/0b6e8543999c45e9f309a58086cc81910010bdd3))
* **workspace:** encode wallpaper once and bound image diagnostics ([90d91ae](https://github.com/davidsneighbour/dotfiles/commit/90d91ae2f45068485e00e343f7ccab13277e91b6))
* **workspace:** start Discord minimised at login ([491b19a](https://github.com/davidsneighbour/dotfiles/commit/491b19aef169cdd283e7f58ec70836d9b78aa105))
* **workspace:** support authorised Unsplash Plus wallpaper downloads ([c6f13f5](https://github.com/davidsneighbour/dotfiles/commit/c6f13f58145a60db276157738f44aa8ef07a3c25))

### Docs

* **agents:** require hash comparison for wallpaper image checks ([0379728](https://github.com/davidsneighbour/dotfiles/commit/0379728b17116c6d578e03b3378e02439abc3096))
* **general:** record current machines and legacy policy ([fcd4f78](https://github.com/davidsneighbour/dotfiles/commit/fcd4f780fba2b5838d8af654ccd282ab95c44b9b))

### Build

* **deps:** update dependencies ([f32cfce](https://github.com/davidsneighbour/dotfiles/commit/f32cfce5231df2389afefa83115ad8ba2694c96e))
* **nanny:** sync the TypeScript fragment version ([432f60b](https://github.com/davidsneighbour/dotfiles/commit/432f60b04a777c36073ba13f8573622434d59320))

### Chore

* **agents:** refresh skill lock hashes ([d61b40a](https://github.com/davidsneighbour/dotfiles/commit/d61b40a1007cf585558d3c45dffdd4aa01708237))
* **agents:** track 2 skills from latent-spaces/brag ([ce5bb30](https://github.com/davidsneighbour/dotfiles/commit/ce5bb30bf42eb778d84ad272d4ff30848dea63ca))
* **agents:** track 23 skills from emilkowalski/skills ([7a270da](https://github.com/davidsneighbour/dotfiles/commit/7a270da3d2300fb18634b5553a3e5507e84187b4))
* **agents:** track 53 skills from coreyhaines31/marketingskills ([d087843](https://github.com/davidsneighbour/dotfiles/commit/d0878439f5cd2875d3159142c4ce244e0e58eb57))
* **agents:** track the antialgorithm skill ([64227fc](https://github.com/davidsneighbour/dotfiles/commit/64227fc57d8a6c79c8e225ab44a4107c73e23659))
* **agents:** track the prompt-master skill ([5640900](https://github.com/davidsneighbour/dotfiles/commit/5640900c20f2e753b20e5aee261bd753cbaf07c9))

## [3.7.0](https://github.com/davidsneighbour/dotfiles/compare/v3.6.0...v3.7.0) (2026-12-18)

### Feat

* **storage:** sync Google Drive down to the Storage drive ([fed32f7](https://github.com/davidsneighbour/dotfiles/commit/fed32f7087ec34d7a66b418c3431d315262fb78c))

## [3.6.0](https://github.com/davidsneighbour/dotfiles/compare/v3.5.0...v3.6.0) (2026-12-18)

### Feat

* **bashrc:** list optional programs that the startup skips ([f25dfd7](https://github.com/davidsneighbour/dotfiles/commit/f25dfd71a981e18c564754ebe2614e355077958e))
* **bashrc:** load Bash completions installed by Homebrew packages ([36f8b87](https://github.com/davidsneighbour/dotfiles/commit/36f8b8702ff8d207afbddf9b9e3ed39ebf2ec66b))
* **bashrc:** set up fzf key bindings and fuzzy completion ([8df774f](https://github.com/davidsneighbour/dotfiles/commit/8df774fead4a9ae8800970823db9a07b5c58ee80))
* **dotbot:** hide the trash icon and mounted drives in the GNOME dock ([20b7acd](https://github.com/davidsneighbour/dotfiles/commit/20b7acd2de9a6a11bd9ec4898af04fa16f166ba6))

### Fix

* **autostart:** add discord autostart ([e35fabc](https://github.com/davidsneighbour/dotfiles/commit/e35fabc964d447214eae68b501269f5783a08323))
* **bashrc:** keep grep colour automatic in pipes ([ae52be6](https://github.com/davidsneighbour/dotfiles/commit/ae52be6f4ea09bd974e427ed61da691223a9bc1b))
* **bashrc:** load codex completion after nvm puts codex on PATH ([673ebe6](https://github.com/davidsneighbour/dotfiles/commit/673ebe6b325082d49ceb9ff0490203fac813050f))
* **bashrc:** set DNB_IS_INTERACTIVE from the real shell mode ([f79bb57](https://github.com/davidsneighbour/dotfiles/commit/f79bb57a3e23ebb05b00e5b9318602fa70483ca6))
* **brew:** add shfmt to brew package installs ([ca2c31f](https://github.com/davidsneighbour/dotfiles/commit/ca2c31fe67d7f5396e82a514a000aaff2fca9d94))

### Refactor

* **bashrc:** order completion files by number prefix ([2c5004d](https://github.com/davidsneighbour/dotfiles/commit/2c5004da341de30b1efb4dd3b0dfd178c2dd92e5))
* **bashrc:** run startup steps once, in numbered stages ([65b8af5](https://github.com/davidsneighbour/dotfiles/commit/65b8af50d4d71f36f84323707efe4d354219e05f))

### Docs

* **fix:** update first steps docs ([4917aff](https://github.com/davidsneighbour/dotfiles/commit/4917aff514e0e82c3d67df24699e8aa5c0aeeac3))

### Build

* **deps:** update dependencies ([a5fa837](https://github.com/davidsneighbour/dotfiles/commit/a5fa83799ad8295848ceb3326a3cbb106525413b))
* **nanny:** sync the version in the package fragment ([47de3d7](https://github.com/davidsneighbour/dotfiles/commit/47de3d75f708d71d64d891ae8bbca7a0d6d8ef9b))

## [3.5.0](https://github.com/davidsneighbour/dotfiles/compare/v3.4.1...v3.5.0) (2026-12-17)

### Feat

* **clockify:** open the form from a click on the tracking reminder ([9c2eb67](https://github.com/davidsneighbour/dotfiles/commit/9c2eb67e70609385fd897e8e3af73f3d6b9087df))
* **dotbot:** set the GNOME top bar clock format ([8a23b58](https://github.com/davidsneighbour/dotfiles/commit/8a23b589cb1b029390df9d150a77e9723f8cb2ca))
* **dotbot:** start Discord and Signal in the tray at login ([ed04208](https://github.com/davidsneighbour/dotfiles/commit/ed0420854d4bd55c052bc08de102656af4b3c00d))
* **installs:** add Blur my Shell to the GNOME extension list ([5f6f512](https://github.com/davidsneighbour/dotfiles/commit/5f6f512f6c1d136c45581b4f5af98159e251159e))
* **installs:** install GNOME Shell extensions from a list ([237e270](https://github.com/davidsneighbour/dotfiles/commit/237e270006f72f7dd7cdbf47c315702b06652ded))

### Fix

* **rofi:** sort Chrome profiles by the number in their name ([1a07055](https://github.com/davidsneighbour/dotfiles/commit/1a070553b37c15232569f1871761c3ec56672e1f))

## [3.4.1](https://github.com/davidsneighbour/dotfiles/compare/v3.4.0...v3.4.1) (2026-12-16)

### Fix

* **rofi:** show recently selected projects first ([70ada69](https://github.com/davidsneighbour/dotfiles/commit/70ada696c19988851bd5f86ebb53f15f0e69d0e7))

### Build

* **deps:** update dependencies ([a4c086e](https://github.com/davidsneighbour/dotfiles/commit/a4c086e51a4bb4fba7b3e100f3d56241b8099755))
* **deps:** update dependencies ([53af86e](https://github.com/davidsneighbour/dotfiles/commit/53af86e7a537c9bc8fb35b5b016a58ea663c51dd))

## [3.4.0](https://github.com/davidsneighbour/dotfiles/compare/v3.3.0...v3.4.0) (2026-12-16)

### Feat

* **clockify:** add an Argos top bar plugin ([b05702b](https://github.com/davidsneighbour/dotfiles/commit/b05702b2b51e1a9954b7238aeae75963c0575db1))

### Fix

* **storage:** keep the desktop trash off the Google Drive mounts ([dd68b9a](https://github.com/davidsneighbour/dotfiles/commit/dd68b9ab88618762a38cc2e725cb5113c121d964))

### Docs

* **clockify:** explain the Argos edit item in the plugin menu ([2bf2448](https://github.com/davidsneighbour/dotfiles/commit/2bf2448eb630be42025ab001f8e97a115c6e4098))

## [3.3.0](https://github.com/davidsneighbour/dotfiles/compare/v3.2.0...v3.3.0) (2026-12-15)

### Feat

* **storage:** share the storage drive over Samba ([2443101](https://github.com/davidsneighbour/dotfiles/commit/24431010ab7da0b98a07103d2960cacf5a5bf650))

### Fix

* **bashrc:** keep the directory search path out of scripts ([4e4eea8](https://github.com/davidsneighbour/dotfiles/commit/4e4eea818db56931e3c89fc38fb9dbe6e72e6596))

### Chore

* **vale:** accept more network and media tool names ([9496496](https://github.com/davidsneighbour/dotfiles/commit/9496496eede5659d3ed0b7e4df2ea05074886478))

## [3.2.0](https://github.com/davidsneighbour/dotfiles/compare/v3.1.0...v3.2.0) (2026-12-15)

### Feat

* **nanny:** add the nanny agent skill ([870e229](https://github.com/davidsneighbour/dotfiles/commit/870e229f564f1a7fcc6dc09b04d061a363fbc291))

### Fix

* **storage:** keep the Google Drive mounts connected ([4d99a6a](https://github.com/davidsneighbour/dotfiles/commit/4d99a6a68dd0465fe8e5f3137ff3efc0dbf5aed2))

### Build

* **deps:** update the development dependencies ([6b304c9](https://github.com/davidsneighbour/dotfiles/commit/6b304c9c278f656766a954a9b2e1b5cd48fc5393))
* **lint:** skip Vale for agent skills from skills-lock.json ([250a0e9](https://github.com/davidsneighbour/dotfiles/commit/250a0e98fe96096cceba3f39d9398643fd44095f))
* **nanny:** generate package.json from fragments in configs/packages ([e3d0397](https://github.com/davidsneighbour/dotfiles/commit/e3d039754c0c17310297c20c943412830c58a96f))

### Chore

* **vale:** accept systemd ([a6799ce](https://github.com/davidsneighbour/dotfiles/commit/a6799ce5ad03aea935b3e2e8ef485b2fc1ec4aa1))

## [3.1.0](https://github.com/davidsneighbour/dotfiles/compare/v3.0.1...v3.1.0) (2026-12-14)

### Feat

* **checkup:** check that the Cryptomator vault is unlocked ([885812d](https://github.com/davidsneighbour/dotfiles/commit/885812df991334cd34330b011d6cd46253217c2f))
* **dotbot:** copy licensed fonts instead of linking them ([46f5d21](https://github.com/davidsneighbour/dotfiles/commit/46f5d21340febe6056264cd8acaf87b2fce3764c))
* **storage:** back up the encrypted Cryptomator vault ([eb6f23a](https://github.com/davidsneighbour/dotfiles/commit/eb6f23a1a3731465059bdd06f88ac1af05a1f8b2))
* **storage:** back up the vault to the Google Drive mount ([d176092](https://github.com/davidsneighbour/dotfiles/commit/d176092e38259b256dff968151eb4ec81da150c7))
* **storage:** move the protected folder into the Cryptomator vault ([f72ceb3](https://github.com/davidsneighbour/dotfiles/commit/f72ceb3bb6b8d65d5e1e36bca5fe2faff47eef97))
* **storage:** start Cryptomator with umask 077 ([65f7303](https://github.com/davidsneighbour/dotfiles/commit/65f73039eab7df5e792f53ba41f4ad2511d20f7c))

### Fix

* **bash:** stop changing SSH background colours ([41f4339](https://github.com/davidsneighbour/dotfiles/commit/41f433914e1270e379e78ba2868037da267e869a))
* **checkup:** fail the AI config link check for missing targets ([4eb24bc](https://github.com/davidsneighbour/dotfiles/commit/4eb24bca49c88bb53e8794bf4954b01c6bfacad9))
* **containers:** exclude private monitoring data from Git ([a895e3b](https://github.com/davidsneighbour/dotfiles/commit/a895e3be676f6fa45cb0fa621e4bbd8c1da7a51f))

### Refactor

* **checkup:** require the Cryptomator FUSE type ([e58f613](https://github.com/davidsneighbour/dotfiles/commit/e58f613f3e8ff9cd8d6ec5d9f6abca8815edbe12))

### Docs

* merge setup notes into first steps ([ea17cd0](https://github.com/davidsneighbour/dotfiles/commit/ea17cd0286b62269d50386c51118cbb0f6ab8411))
* remove INDEX.md files ([b799802](https://github.com/davidsneighbour/dotfiles/commit/b799802c2223855b8212518b508fb48fe5f46604))
* rewrite first steps for new installations ([087968e](https://github.com/davidsneighbour/dotfiles/commit/087968e1e394cdd5e6e5503a516ee7e9fa498876))
* **storage:** mark the old protected repository as retired ([b8b396e](https://github.com/davidsneighbour/dotfiles/commit/b8b396e8688c7962685ebcd9f0590e304602cbee))

### Chore

* **containers:** retire the Homepage stack ([77f0f7f](https://github.com/davidsneighbour/dotfiles/commit/77f0f7f6398e4184da8a6cb2e5a96449d0458955))
* **filezilla:** update the layout cache for FileZilla 3.71.0 ([d24968b](https://github.com/davidsneighbour/dotfiles/commit/d24968b1d25970203b60ad5a1718fa9bd53dd584))
* remove legacy vault settings ([f934e18](https://github.com/davidsneighbour/dotfiles/commit/f934e18f2a8b4a6674053d8e3c251b616d45983f))
* **vale:** accept more tool and host names ([0fc6ef6](https://github.com/davidsneighbour/dotfiles/commit/0fc6ef6b647cfe55d37cf394254dc694b554bfaf))

## [3.0.1](https://github.com/davidsneighbour/dotfiles/compare/v3.0.0...v3.0.1) (2026-12-13)

### Fix

* **msgvault:** restore scheduled sync and backup ([028ac37](https://github.com/davidsneighbour/dotfiles/commit/028ac377c9b95745d7d9d331652c514913412701))
* **paperless:** configure trusted private HTTPS ([bcb5005](https://github.com/davidsneighbour/dotfiles/commit/bcb500509ecfebad78674ff68dce8258f20c118f))
* **paperless:** require a persistent secret key ([56a05c2](https://github.com/davidsneighbour/dotfiles/commit/56a05c2974a53e292c49eedb0b077a0f598e9e38))

### Docs

* add Tailscale to workstation first steps ([f53914d](https://github.com/davidsneighbour/dotfiles/commit/f53914df25c8e95540ca41e5ad34f03d563d9738))
* complete workstation CLI installation steps ([ad48805](https://github.com/davidsneighbour/dotfiles/commit/ad48805f8b8b70e74ebc059997bacff3126edf63))
* record client certificate authentication ([ab18a15](https://github.com/davidsneighbour/dotfiles/commit/ab18a1545c19a70a36b53d826eaf9a090e892aa6))
* record keyboard sharing recovery ([045ba3d](https://github.com/davidsneighbour/dotfiles/commit/045ba3dbdd0c420277b3554503847f6fb28a6fb9))

### Style

* normalise GitHub CLI configuration indentation ([b1927df](https://github.com/davidsneighbour/dotfiles/commit/b1927df2a6cdddaa144e47381e0af931581e351e))

### Build

* **deps:** update binwiederhier/ntfy:latest docker digest to 921f9ad ([#664](https://github.com/davidsneighbour/dotfiles/issues/664)) ([a5b915f](https://github.com/davidsneighbour/dotfiles/commit/a5b915f2d537f7f3331da1a1a659c4639ee8ff97))
* **deps:** update caddy:2 docker digest to ba5419d ([#665](https://github.com/davidsneighbour/dotfiles/issues/665)) ([df71802](https://github.com/davidsneighbour/dotfiles/commit/df718029d07ada7d9eb1bf7a4d0573f69b530441))

## [3.0.0](https://github.com/davidsneighbour/dotfiles/compare/v2.46.2...v3.0.0) (2026-12-13)

### Feat

* **agents:** add Vale vocabulary skill ([4fb5d1d](https://github.com/davidsneighbour/dotfiles/commit/4fb5d1dd3638319f71eecb9c8b2af40c5ff25863))
* **bash:** add manual global npm package installer ([ed04343](https://github.com/davidsneighbour/dotfiles/commit/ed04343de1739474b8ce55dfc36d41d32846e867))
* migrate workstation setup to Ubuntu 26.10 and GNOME ([2b44dcb](https://github.com/davidsneighbour/dotfiles/commit/2b44dcb20a819861a3725611eb242a5cb1b6e179))
* restore GNOME Chrome profile menu ([bbc11f5](https://github.com/davidsneighbour/dotfiles/commit/bbc11f538e38cb62912e5d1fe18a2f69eda92f2c))
* restore GNOME VS Code workspace picker ([824912d](https://github.com/davidsneighbour/dotfiles/commit/824912d6d5a7cf95eff78f11634528f17cbaa19a))
* **storage:** restore Google Drive mounts on GNOME ([d069739](https://github.com/davidsneighbour/dotfiles/commit/d06973968fbfe2f4a358ff1cb639e6cde34d7478))
* track Nautilus bookmarks ([e9c6106](https://github.com/davidsneighbour/dotfiles/commit/e9c6106f820862a59514dd8a259872798f34bc9a))

### Fix

* **accounting:** use desktop notification actions ([cdf229f](https://github.com/davidsneighbour/dotfiles/commit/cdf229fd092165410ae3d9aed7f289be1d14662a))
* **android:** restore emulator commands on GNOME ([4c244ba](https://github.com/davidsneighbour/dotfiles/commit/4c244bab7ec7d48ff3486ddcd85c01d73173ac94))
* **backup:** use current workstation paths ([240b9df](https://github.com/davidsneighbour/dotfiles/commit/240b9dfc415c0db90f0cee042115052c04cb062c))
* **bashrc:** initialise Starship in child shells ([e78689a](https://github.com/davidsneighbour/dotfiles/commit/e78689ab5b4eab30106c662a99990da7f99b55a1))
* **bashrc:** stop exporting DO_NOT_TRACK and DISABLE_TELEMETRY ([87b428f](https://github.com/davidsneighbour/dotfiles/commit/87b428f00c1dcda2c4dda5639f77620ffc1e494a))
* move retired workstation docker setups to anansi ([32bbf83](https://github.com/davidsneighbour/dotfiles/commit/32bbf83f1ed2585f112ce0588d49e5ce9f78954a))
* **ntfy:** use workstation hostname ([288759e](https://github.com/davidsneighbour/dotfiles/commit/288759ef4b657a1d001bdc760a261c2eda5575b8))
* open workspace on single click ([95f46d8](https://github.com/davidsneighbour/dotfiles/commit/95f46d8a9c9b18d417c0a86a434d3bb79c0209e8))
* restore workspace picker theme and focus ([cb9fc7b](https://github.com/davidsneighbour/dotfiles/commit/cb9fc7b99b56e6300abbbb7eb1a97deb93063d80))

### Refactor

* **checkup:** remove retired panel output ([de5c175](https://github.com/davidsneighbour/dotfiles/commit/de5c175aeaf5fab744b6954fd00913963d3ee3ef))
* **clockify:** remove retired panel integration ([017fb38](https://github.com/davidsneighbour/dotfiles/commit/017fb386753bfc27faf080f7964adb9bbea2e1e4))
* consolidate workstation system fonts ([a739843](https://github.com/davidsneighbour/dotfiles/commit/a739843be9379ada0600d6407735fa971fd41e19))
* migrate Eza theme to workspace ([b6aa1c5](https://github.com/davidsneighbour/dotfiles/commit/b6aa1c531f8b3466da2916d42bfdd6c8b0960ded))
* migrate FileZilla configuration ([ce8d88c](https://github.com/davidsneighbour/dotfiles/commit/ce8d88c30dd92908c16e2c16e139d7bde1f911c3))
* migrate workstation configuration files ([4e85b9d](https://github.com/davidsneighbour/dotfiles/commit/4e85b9dc6c183a1693a9a1668945cffaea5c496d))
* **msgvault:** retire desktop status integration ([b43bd2b](https://github.com/davidsneighbour/dotfiles/commit/b43bd2bad226a28809a21b098daee68bfe6df7ba))
* **npm:** move global package list to workspace ([b5f8d9d](https://github.com/davidsneighbour/dotfiles/commit/b5f8d9db16fc36a598189a0ee8869e9898c79f31))
* remove obsolete Chrome app launcher ([ffae2fa](https://github.com/davidsneighbour/dotfiles/commit/ffae2fad352f38b21090c5ad629feeb1847b2bdb))
* remove obsolete i3 browser starter ([c24c8af](https://github.com/davidsneighbour/dotfiles/commit/c24c8afeaad927cd3a73ad4e0bf185571a679d45))
* remove obsolete i3 Rofi configuration ([95132e4](https://github.com/davidsneighbour/dotfiles/commit/95132e46309edcf51c51ff03224106d082392696))
* retire i3 browser menu shortcut ([4eb8e39](https://github.com/davidsneighbour/dotfiles/commit/4eb8e397b00eee49a98c5d0bcebb078571db1c9f))
* **session:** remove retired desktop setup ([d7b30ee](https://github.com/davidsneighbour/dotfiles/commit/d7b30ee170664326a55f9a8f15c318ace8bbc132))
* **session:** retire legacy desktop configuration ([267b453](https://github.com/davidsneighbour/dotfiles/commit/267b4533eff6e9cd2f066c8df098e0ab00e9e8ca))

### Docs

* add temporary Claude migration instruction ([40fd9f7](https://github.com/davidsneighbour/dotfiles/commit/40fd9f7f1378dd3b767480abae34c7a46a8b8046))
* **agents:** identify FWM in global instructions ([45fb913](https://github.com/davidsneighbour/dotfiles/commit/45fb9136d48dd17104b4e292b36676bfad1478d8))
* complete workstation migration cleanup ([98bd0aa](https://github.com/davidsneighbour/dotfiles/commit/98bd0aab8cf652c53ebeb5f8def2706fd60fb76c))
* mark i3 session reference as historical ([87d5a45](https://github.com/davidsneighbour/dotfiles/commit/87d5a4577d97e7342eb8268ac05c14ba3b5b36ee))
* migrate keyboard shortcut guidance to GNOME ([c151d9e](https://github.com/davidsneighbour/dotfiles/commit/c151d9ee057faf0755a10f25002daeaf59d7c0ea))
* note completed Dropbox installation ([a784d01](https://github.com/davidsneighbour/dotfiles/commit/a784d01435990af14603bd3215762dc673f6df2a))
* note GNOME Google Drive monitor ([4b082af](https://github.com/davidsneighbour/dotfiles/commit/4b082afa26387e61f35c20b970ccd77da909f115))
* record retirement of the i3 session ([161915d](https://github.com/davidsneighbour/dotfiles/commit/161915d0d11acbc8869eed98b71dfcdf8ca34c96))
* remove old Chrome app session notes ([4a38ea0](https://github.com/davidsneighbour/dotfiles/commit/4a38ea0870b1eca533dd08e7d02728f9dd186139))
* restore the Ubuntu and Wayland workstation migration plan ([1a16c0d](https://github.com/davidsneighbour/dotfiles/commit/1a16c0dd88353ba974303d62ec5feab8f0bc93ca))
* update session browser menu reference ([b3153ff](https://github.com/davidsneighbour/dotfiles/commit/b3153ffd0c17bd853771f484555e6b91d28cd987))
* update system font paths ([9fad8b9](https://github.com/davidsneighbour/dotfiles/commit/9fad8b988d3ba185a609f399c65b8c742c983a53))

### Chore

* **mcp:** remove Ubuntu Wiki server ([6bc7539](https://github.com/davidsneighbour/dotfiles/commit/6bc753901f62bcdd413e68c43fa7a7419eb06989))

## [2.46.2](https://github.com/davidsneighbour/dotfiles/compare/v2.46.1...v2.46.2) (2026-12-10)

### Refactor

* **bashrc:** move data files out of the log folder ([a854cd0](https://github.com/davidsneighbour/dotfiles/commit/a854cd0ea190bc5ad8f6fbc44440a3ce41296692)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)

### Build

* **deps:** override css-what and minimatch for security fixes ([9af065c](https://github.com/davidsneighbour/dotfiles/commit/9af065ccad2e30c1ae8fe7315c6fde8706995d98)), references [#337](https://github.com/davidsneighbour/dotfiles/issues/337) [#334](https://github.com/davidsneighbour/dotfiles/issues/334)

## [2.46.1](https://github.com/davidsneighbour/dotfiles/compare/v2.46.0...v2.46.1) (2026-12-10)

### Fix

* **bashrc:** run the log clean-up when it is started through a symlink ([8855802](https://github.com/davidsneighbour/dotfiles/commit/88558022e0abc8747b0763d56b391d0700a24505)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)
* **docker:** run backup-runner when it is started through a symlink ([6a2af14](https://github.com/davidsneighbour/dotfiles/commit/6a2af14f558a681f8cbadedb06f080e70c3fc680)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)

### Refactor

* **bashrc:** move Node and TypeScript writers to the shared daily logfile ([ce6bec9](https://github.com/davidsneighbour/dotfiles/commit/ce6bec99fb5e27af1d37092a3e2992687676a89a)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)
* **bashrc:** move standalone log writers to the shared daily logfile ([bac4e16](https://github.com/davidsneighbour/dotfiles/commit/bac4e1605dc8ccd3f377adb91a7bef7fbc2ccf8a)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)
* **bashrc:** prune and lint the shared daily logfiles ([461e7d7](https://github.com/davidsneighbour/dotfiles/commit/461e7d779eeac2eedac7e0caa41f62e0d41691a5)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)
* **dotbot:** run cron jobs through dnb-log ([cc6a740](https://github.com/davidsneighbour/dotfiles/commit/cc6a740d29ec9cca6758682f2b066714bdc631f7)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)

### Style

* **docker:** format backup-runner.ts with Biome ([78f13a6](https://github.com/davidsneighbour/dotfiles/commit/78f13a60d4ba3a15afaac1edcb21163e72488e09))

### Chore

* **agents:** track the cinematic-film skill ([cfe4494](https://github.com/davidsneighbour/dotfiles/commit/cfe4494bd0f1c391c3bd76ad5cecca21544beb92))

## [2.46.0](https://github.com/davidsneighbour/dotfiles/compare/v2.45.0...v2.46.0) (2026-12-08)

### Feat

* **browser:** open URLs by profile label ([7a3b752](https://github.com/davidsneighbour/dotfiles/commit/7a3b7521de3b7c33f19056c854e2cc6d9af2f0e8))

### Fix

* **workspace:** update icons for chat agents ([ac0a2c8](https://github.com/davidsneighbour/dotfiles/commit/ac0a2c8626046d12e07f0454ac0c88ee5f24cff6))

### Build

* **deps:** bump lucide-react from 1.79.0 to 1.83.0 ([#656](https://github.com/davidsneighbour/dotfiles/issues/656)) ([37d4fd1](https://github.com/davidsneighbour/dotfiles/commit/37d4fd1e3b355a162ac6bcc7df4e3711760716d4))
* **dev-deps:** bump @commitlint/cli from 21.2.4 to 21.3.0 ([#662](https://github.com/davidsneighbour/dotfiles/issues/662)) ([ab40c12](https://github.com/davidsneighbour/dotfiles/commit/ab40c12ae6e6e86834f9f96c883522365bce3a51))
* **dev-deps:** bump @davidsneighbour/nanny from 0.6.0 to 0.7.0 ([#661](https://github.com/davidsneighbour/dotfiles/issues/661)) ([2b3b929](https://github.com/davidsneighbour/dotfiles/commit/2b3b929a4e377d13bf48f0ccf1205674f6cdceb9))
* **dev-deps:** bump @types/node from 26.6.5 to 26.6.11 ([#660](https://github.com/davidsneighbour/dotfiles/issues/660)) ([9cbe81c](https://github.com/davidsneighbour/dotfiles/commit/9cbe81cdfdb8a5dab1e016c69978e62bc1c1681a))
* **dev-deps:** bump cspell from 10.5.2 to 10.6.0 ([#659](https://github.com/davidsneighbour/dotfiles/issues/659)) ([d055ade](https://github.com/davidsneighbour/dotfiles/commit/d055ade4dbbe4813c0dd2193029d74a534e895b2))
* **dev-deps:** bump lint-staged from 17.6.2 to 17.6.3 ([#663](https://github.com/davidsneighbour/dotfiles/issues/663)) ([c2c665d](https://github.com/davidsneighbour/dotfiles/commit/c2c665d7b5baf5282e8bf7c3fed647b338f4199b))
* **dev-deps:** bump vite from 8.3.8 to 8.4.0 ([#655](https://github.com/davidsneighbour/dotfiles/issues/655)) ([d958da8](https://github.com/davidsneighbour/dotfiles/commit/d958da8d152620cd193a1094b3555580230d4427))

## [2.45.0](https://github.com/davidsneighbour/dotfiles/compare/v2.44.0...v2.45.0) (2026-12-06)

### Feat

* **session:** track dmarcery configuration ([b95f670](https://github.com/davidsneighbour/dotfiles/commit/b95f670963f313374ca23d5f12ffb216c062f9a3))

### Chore

* **fonts:** update Lucide icon font ([52006f6](https://github.com/davidsneighbour/dotfiles/commit/52006f66cefef982dba707974edd66267e335020))

## [2.44.0](https://github.com/davidsneighbour/dotfiles/compare/v2.43.0...v2.44.0) (2026-12-06)

### Feat

* **configs:** add Varlock with pass integration ([d1142e7](https://github.com/davidsneighbour/dotfiles/commit/d1142e76c69ef39332a82b1d68f0c6952bab0df1))
* **session:** add Samui? Samui! profile to browser starter ([1b6d073](https://github.com/davidsneighbour/dotfiles/commit/1b6d073262634df4256bf9c0d91706f591592b89))
* **session:** add send-to-accounting file action ([dbd5b14](https://github.com/davidsneighbour/dotfiles/commit/dbd5b143a6857a36ed65cdfcd2a35ffaa2e5b414))

### Fix

* update commit message for dependabot ([fe43544](https://github.com/davidsneighbour/dotfiles/commit/fe435441acbf7199e33b8a9477a1398a033e8688))

### Refactor

* **bashrc:** move library callers to the shared daily logfile ([7691d3b](https://github.com/davidsneighbour/dotfiles/commit/7691d3b9a0c9e02bf91717670809e4799eccb0ac)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)
* **bashrc:** write all logs to one shared logfile per day ([bd9333c](https://github.com/davidsneighbour/dotfiles/commit/bd9333c905427e41aaa23a341519d015ce91a314)), references [#654](https://github.com/davidsneighbour/dotfiles/issues/654)

### Docs

* **configs:** document GPG key backup and recovery ([133c1e9](https://github.com/davidsneighbour/dotfiles/commit/133c1e9f56a9ef96bc9934f72692fc04f61b4579))

### Build

* **deps:** update dependencies ([9091ff2](https://github.com/davidsneighbour/dotfiles/commit/9091ff2e5879ec218ba80c62a44ab70853c16c4a))
* **deps:** update ghcr.io/alexta69/metube:latest docker digest to c423654 ([#650](https://github.com/davidsneighbour/dotfiles/issues/650)) ([c0cbfe4](https://github.com/davidsneighbour/dotfiles/commit/c0cbfe4963d79969502bb8b08b234d1215978bd6))
* **deps:** update ghcr.io/dgtlmoon/changedetection.io:latest docker digest to abac7e5 ([#651](https://github.com/davidsneighbour/dotfiles/issues/651)) ([e6837eb](https://github.com/davidsneighbour/dotfiles/commit/e6837eba7455562d1c376fc82c591552fa55215c))
* **deps:** update ghcr.io/gethomepage/homepage:latest docker digest to 62d91aa ([#652](https://github.com/davidsneighbour/dotfiles/issues/652)) ([f7a0466](https://github.com/davidsneighbour/dotfiles/commit/f7a0466748aecbb94efda7b0b6e773f696162f96))
* **deps:** update ghcr.io/paperless-ngx/paperless-ngx:latest docker digest to 8508853 ([#653](https://github.com/davidsneighbour/dotfiles/issues/653)) ([3cf83b7](https://github.com/davidsneighbour/dotfiles/commit/3cf83b78999da625ba755c7f6c1324bfac8b7f10))

## [2.43.0](https://github.com/davidsneighbour/dotfiles/compare/v2.42.0...v2.43.0) (2026-12-01)

### Feat

* **agents:** add agent-skills --remove ([0086579](https://github.com/davidsneighbour/dotfiles/commit/008657996166ec26422e67d4261e66237a7c46b4))
* **agents:** commit the skills lockfile after agent-skills --add ([2f0553d](https://github.com/davidsneighbour/dotfiles/commit/2f0553d8709ce182e98ffe8bb00668aed5964c9f))

### Build

* **config:** accept lockfile in the vale vocabulary ([b85cbd7](https://github.com/davidsneighbour/dotfiles/commit/b85cbd7ac5fbb30900c20e51c810c060d9414a89))

### Chore

* **agents:** remove the unslop skill ([c050ade](https://github.com/davidsneighbour/dotfiles/commit/c050ade29cf5639fd3fe59107f7cb97993771375))
* **agents:** track the unslop skill ([0525667](https://github.com/davidsneighbour/dotfiles/commit/052566763cdb86526b1ea1701c98834c79b86a14))
* **agents:** track the unslop skill ([1bbf2a3](https://github.com/davidsneighbour/dotfiles/commit/1bbf2a314d3f1f36def8ddbb6e907735dd2063f6))

## [2.42.0](https://github.com/davidsneighbour/dotfiles/compare/v2.41.0...v2.42.0) (2026-12-01)

### Feat

* **bashrc:** add find-launcher helper to search desktop launcher files ([344ffcf](https://github.com/davidsneighbour/dotfiles/commit/344ffcf5fd858b51962c5d0c87f73ff71bb2f8ec))
* **lint:** lint changed Markdown lines with Vale before commit ([f6c3741](https://github.com/davidsneighbour/dotfiles/commit/f6c37419f3131cc711c286aa75fd5589e32f0a5b))
* **session:** accept more words and drop the polysyllables rule in Vale ([999133e](https://github.com/davidsneighbour/dotfiles/commit/999133e00d0042a79085d52285c5265aad6389d4))
* **session:** add a local Vale vocabulary ([8d60340](https://github.com/davidsneighbour/dotfiles/commit/8d60340550a38bfa6d63d4d6268fa1f67a7be3ff))
* **session:** replace browser starter side bar with a Rofi menu ([1cd3661](https://github.com/davidsneighbour/dotfiles/commit/1cd36616efd1735c7c60aeae1879ef6237b7a62c))

### Fix

* **bashrc:** stop pointing Vale at a missing styles folder ([0bada39](https://github.com/davidsneighbour/dotfiles/commit/0bada3974697b63f02964d943bb476323b4e8cf9))
* **launcher:** keep the Claude desktop app from overwriting its launcher ([521bc1a](https://github.com/davidsneighbour/dotfiles/commit/521bc1afc8bd6c523fbe4472c84ad207c26713f6))
* **launcher:** update local Claude launcher ([3c0b8e0](https://github.com/davidsneighbour/dotfiles/commit/3c0b8e0d390c15a77872a35b81ad3bbbf4ad29ef))
* **session:** stop Vale and cspell from checking each other's word lists ([8895e58](https://github.com/davidsneighbour/dotfiles/commit/8895e58d50090aa972b6432656dc1db03c7cd944))
* update claude mimeinfo.cache changes ([22f4c1e](https://github.com/davidsneighbour/dotfiles/commit/22f4c1e671a3ad8c013f776d2cd3f4bcb399d354))

### Docs

* update documentation ([b023f54](https://github.com/davidsneighbour/dotfiles/commit/b023f546a9102d1fefcde132f01bf0825975d2f2))

### Build

* **config:** update vale vocabulary ([7b7fb9e](https://github.com/davidsneighbour/dotfiles/commit/7b7fb9e26eba57ab79501e4961519d874dff683f))
* **deps-dev:** bump @commitlint/cli from 21.2.2 to 21.2.4 ([#640](https://github.com/davidsneighbour/dotfiles/issues/640)) ([1cfde5a](https://github.com/davidsneighbour/dotfiles/commit/1cfde5a94bef4f7e920e2bf5024947c59244dd7d))
* **deps-dev:** bump @commitlint/config-conventional ([#632](https://github.com/davidsneighbour/dotfiles/issues/632)) ([e7c7380](https://github.com/davidsneighbour/dotfiles/commit/e7c73803c0b4f1ece77d4820975a649a2a0091b7))
* **deps-dev:** bump @davidsneighbour/nanny from 0.5.0 to 0.6.0 ([#642](https://github.com/davidsneighbour/dotfiles/issues/642)) ([7cecae0](https://github.com/davidsneighbour/dotfiles/commit/7cecae04940feaebe13d22d586a90b6a7ca241c9))
* **deps-dev:** bump @dnbhq/release-config from 1.1.3 to 2.0.1 ([#634](https://github.com/davidsneighbour/dotfiles/issues/634)) ([78b3c11](https://github.com/davidsneighbour/dotfiles/commit/78b3c11a4865b5e39645869f147450023d22e9b8))
* **deps-dev:** bump @release-it/conventional-changelog ([#633](https://github.com/davidsneighbour/dotfiles/issues/633)) ([2c04db2](https://github.com/davidsneighbour/dotfiles/commit/2c04db2bf05a18995e34483bb0b413d02ec7257d))
* **deps-dev:** bump @tailwindcss/vite from 4.3.3 to 4.3.5 ([#638](https://github.com/davidsneighbour/dotfiles/issues/638)) ([7d80be1](https://github.com/davidsneighbour/dotfiles/commit/7d80be19d1eed61eef50a6db42db2d480e634393))
* **deps-dev:** bump @vitejs/plugin-react from 6.1.2 to 6.3.0 ([#643](https://github.com/davidsneighbour/dotfiles/issues/643)) ([e152b98](https://github.com/davidsneighbour/dotfiles/commit/e152b98223d49d5d0d8295a2d7fa34142145020f))
* **deps-dev:** bump cross-spawn ([#649](https://github.com/davidsneighbour/dotfiles/issues/649)) ([cf1f001](https://github.com/davidsneighbour/dotfiles/commit/cf1f001fbe801158b7bdfca6820694d766434809))
* **deps-dev:** bump cspell from 10.1.1 to 10.5.2 ([#635](https://github.com/davidsneighbour/dotfiles/issues/635)) ([0ca545c](https://github.com/davidsneighbour/dotfiles/commit/0ca545cd36b00702ac56d491cd64f6a7cc12b591))
* **deps-dev:** bump glob ([#648](https://github.com/davidsneighbour/dotfiles/issues/648)) ([5832bc8](https://github.com/davidsneighbour/dotfiles/commit/5832bc852d25df08b5a053af0470d2fbdf0b0dc0))
* **deps-dev:** bump lint-staged from 17.3.0 to 17.6.2 ([#629](https://github.com/davidsneighbour/dotfiles/issues/629)) ([f952c70](https://github.com/davidsneighbour/dotfiles/commit/f952c7009f83b8fc9a56aab92041a86396f00236))
* **deps-dev:** bump npm-check-updates from 23.1.0 to 23.1.1 ([#646](https://github.com/davidsneighbour/dotfiles/issues/646)) ([c6139ca](https://github.com/davidsneighbour/dotfiles/commit/c6139ca194da0d145c31468127288b9c056c3755))
* **deps-dev:** bump release-it from 21.1.2 to 21.1.3 ([#636](https://github.com/davidsneighbour/dotfiles/issues/636)) ([d6f8dfb](https://github.com/davidsneighbour/dotfiles/commit/d6f8dfb2a8bcc3eeda70ed14876ee6dc96bf9f54))
* **deps-dev:** bump stylelint from 17.16.0 to 18.1.0 ([#631](https://github.com/davidsneighbour/dotfiles/issues/631)) ([31c1801](https://github.com/davidsneighbour/dotfiles/commit/31c1801573ca9f807dd2b2c3976808bf7ea917dc))
* **deps-dev:** bump stylelint-config-standard from 40.0.0 to 41.1.0 ([#639](https://github.com/davidsneighbour/dotfiles/issues/639)) ([06eb50c](https://github.com/davidsneighbour/dotfiles/commit/06eb50cdfbbff1c99f16e7b48edffe731ae04f1b))
* **deps-dev:** bump tailwindcss from 4.3.3 to 4.3.5 ([#637](https://github.com/davidsneighbour/dotfiles/issues/637)) ([07f86d6](https://github.com/davidsneighbour/dotfiles/commit/07f86d6ff992d6639987d18cb9f00116e92e9c3a))
* **deps-dev:** bump vite from 8.3.5 to 8.3.8 ([#630](https://github.com/davidsneighbour/dotfiles/issues/630)) ([5e95ef0](https://github.com/davidsneighbour/dotfiles/commit/5e95ef0c9ccd78d31073dc63be794bd250d44b26))
* **deps:** bump @dnbhq/biome-config from 0.2.3 to 1.1.3 ([2be1f25](https://github.com/davidsneighbour/dotfiles/commit/2be1f259be72a0016dedb267db873200239592cb)), references [#628](https://github.com/davidsneighbour/dotfiles/issues/628)
* **deps:** bump lucide-react from 1.62.0 to 1.79.0 ([#647](https://github.com/davidsneighbour/dotfiles/issues/647)) ([924a04d](https://github.com/davidsneighbour/dotfiles/commit/924a04d7a46eb8adebb790a5c93226737ac03054))
* **deps:** bump playwright from 1.64.1 to 1.65.1 ([#645](https://github.com/davidsneighbour/dotfiles/issues/645)) ([14f8947](https://github.com/davidsneighbour/dotfiles/commit/14f894788261dfbb316850a89db8a332a797e043))
* **deps:** bump tailwind-merge from 3.7.0 to 3.7.1 ([#644](https://github.com/davidsneighbour/dotfiles/issues/644)) ([dab64f9](https://github.com/davidsneighbour/dotfiles/commit/dab64f9746b78abbd8bcac57f007e1ddfc0bf030))
* **deps:** pin playwright to an exact version in google-alerts-manager ([6099082](https://github.com/davidsneighbour/dotfiles/commit/60990821e49611ba6a837850669e3e66d1ee7ab7)), references [#645](https://github.com/davidsneighbour/dotfiles/issues/645)
* **deps:** raise the nodemon minimatch override to 11.0.10 ([fc350e1](https://github.com/davidsneighbour/dotfiles/commit/fc350e1e355471d67e1b1806906de93308768805))

## [2.41.0](https://github.com/davidsneighbour/dotfiles/compare/v2.40.1...v2.41.0) (2026-11-30)

### Feat

* **theme:** add dnb-repoimage skill for the repository header image ([7fc62ce](https://github.com/davidsneighbour/dotfiles/commit/7fc62ce7c40688508fd3891728a69435f70818d0))

### Fix

* **theme:** keep the main repository image unoptimised ([9f20e6b](https://github.com/davidsneighbour/dotfiles/commit/9f20e6bfd870f239e4b88cbac56316192555fa01))

### Docs

* **theme:** keep the dnb-repoimage skill free of photo-specific values ([5de27ed](https://github.com/davidsneighbour/dotfiles/commit/5de27edbb9339d3965aaf383497f4178f51fab26))
* **theme:** record where the social and blog header images are used ([5fb4861](https://github.com/davidsneighbour/dotfiles/commit/5fb4861b4396dbc7d5c00ed521b5cafae6c2fb8f))
* **theme:** replace repository header image with abstract orange circles ([d332e62](https://github.com/davidsneighbour/dotfiles/commit/d332e62dfca0aaa3cb0b16f11613f4af25f90d35))

## [2.40.1](https://github.com/davidsneighbour/dotfiles/compare/v2.40.0...v2.40.1) (2026-11-30)

### Docs

* **theme:** replace header image with forest fire photo ([b9cc1e6](https://github.com/davidsneighbour/dotfiles/commit/b9cc1e6ff8709b703fe538e587ab90bf23a95c2b))

## [2.40.0](https://github.com/davidsneighbour/dotfiles/compare/v2.39.0...v2.40.0) (2026-11-30)

### Feat

* **agents:** add workspace-window-icon skill ([aca4ceb](https://github.com/davidsneighbour/dotfiles/commit/aca4ceb7fd8a1362682f0711b7b289b9b3f482ea))
* **session:** add Chrome profile browser starter on Ctrl+Shift+Alt+B ([f599570](https://github.com/davidsneighbour/dotfiles/commit/f59957020ed982185e9a183688acc1b9429de381))
* **session:** add Signal workspace icon ([d6ae4d8](https://github.com/davidsneighbour/dotfiles/commit/d6ae4d8f797818f59ab153acaf8d32aa104aafd6))
* **session:** show browser starter labels below the icons ([070550e](https://github.com/davidsneighbour/dotfiles/commit/070550e80d78be8ff17a11ca4bd6f0ac090cc4d5))
* **tools:** add Google Alerts manager ([218c7e3](https://github.com/davidsneighbour/dotfiles/commit/218c7e3aa06c9a51eefd46d7db6e000081004b72))

### Fix

* **dotbot:** keep ~/.agents as a real folder ([82acded](https://github.com/davidsneighbour/dotfiles/commit/82acded873646a9c18a0980e5624dc19512ff0ee))
* **dotbot:** stop the AI profile from deleting real files and folders ([ecaab9b](https://github.com/davidsneighbour/dotfiles/commit/ecaab9bafbc455ff556f33499143540cf5cc88f9))
* **session:** start the browser starter timer without a shell ([b75c1a4](https://github.com/davidsneighbour/dotfiles/commit/b75c1a45d8cec380acfa34eafd5c6291961472f5))
* **session:** write the ChatGPT workspace icon as an escape ([d5a06e9](https://github.com/davidsneighbour/dotfiles/commit/d5a06e95507fbffe33819c475a25fbed1ae6a3bd))
* set browser starter to disappear faster ([d8c35a5](https://github.com/davidsneighbour/dotfiles/commit/d8c35a5b66abb1dc97d89962ba04fa5f7ff8197d))

### Docs

* **agents:** offer the per-project VS Code icon in workspace-window-icon ([6db8d1b](https://github.com/davidsneighbour/dotfiles/commit/6db8d1bd71281ae2ed5a0d5f0fc231051dd4f87d))
* **ai:** update skills and agent instructions ([0d227bb](https://github.com/davidsneighbour/dotfiles/commit/0d227bb477d531ac333723eb82d8d793461650f4))

### Build

* **deps:** update binwiederhier/ntfy:latest docker digest to 874299b ([#626](https://github.com/davidsneighbour/dotfiles/issues/626)) ([47d668b](https://github.com/davidsneighbour/dotfiles/commit/47d668b11a9093864ad19b44cf27e8ae6823c4db))
* **deps:** update dependencies ([6ed060b](https://github.com/davidsneighbour/dotfiles/commit/6ed060b98d7d45230d0316e1637d1a6f5f19125c))
* **deps:** update docker.io/library/redis:8 docker digest to 56a1737 ([#627](https://github.com/davidsneighbour/dotfiles/issues/627)) ([5732a45](https://github.com/davidsneighbour/dotfiles/commit/5732a4517ff2d8d6ad68c877d01e03878c383faa))
* **fonts:** add changa one font ([ba2dc79](https://github.com/davidsneighbour/dotfiles/commit/ba2dc795f0d4350afb13f76bc2daf402e4196b2f))

### Chore

* **dotbot:** drop the ignore rule for the old skillz profile path ([e768eb0](https://github.com/davidsneighbour/dotfiles/commit/e768eb07ffdcf446c51a8b4482baefd4d1cc3b2b))
* **fonts:** update Lucide icon font ([d256277](https://github.com/davidsneighbour/dotfiles/commit/d256277cc131d29d73eacb2c949ebad08e184a86))
* **session:** write the dotfiles workspace icon as an escape ([081eed3](https://github.com/davidsneighbour/dotfiles/commit/081eed3dc0a1c0994171b8e3046761d12a0b31f5))

## [2.39.0](https://github.com/davidsneighbour/dotfiles/compare/v2.38.0...v2.39.0) (2026-11-24)

### Feat

* add copy file path command to thunar right click menu ([c5d449b](https://github.com/davidsneighbour/dotfiles/commit/c5d449bb32a25a15d090a8a5d390ecea297f63cc))
* **session:** add global Vale configuration ([d8f73af](https://github.com/davidsneighbour/dotfiles/commit/d8f73af275e23f3c7299ecb249eb615307d2f4b2))
* **session:** follow the latest vale-config release ([858ffdd](https://github.com/davidsneighbour/dotfiles/commit/858ffdd8b5bc6cab1076375894fdcb896058c372))
* **session:** sync Vale packages on npm install ([90e702e](https://github.com/davidsneighbour/dotfiles/commit/90e702ed028aab2005c3f1ef6f2783d48cf384da))

### Build

* **deps:** update dependencies ([a2c3398](https://github.com/davidsneighbour/dotfiles/commit/a2c339881f0d1873eadd4b7bc3a1690a9a961de2))

## [2.38.0](https://github.com/davidsneighbour/dotfiles/compare/v2.37.3...v2.38.0) (2026-11-22)

### Feat

* **bashrc:** add checked rebase and push helper ([9506ad6](https://github.com/davidsneighbour/dotfiles/commit/9506ad6c87a38f30e079e4afffbd9e6974d316a5))
* **bashrc:** default rebase checks to npm ([bcab059](https://github.com/davidsneighbour/dotfiles/commit/bcab059759b423807c4ff785dfe2552a71441b21))

### Fix

* **deps:** patch FTP listing denial of service ([d94db09](https://github.com/davidsneighbour/dotfiles/commit/d94db099b1c23ca3573ede033edbb9b30b269602))

### Build

* **deps:** update binwiederhier/ntfy:latest docker digest to 038da2b ([#620](https://github.com/davidsneighbour/dotfiles/issues/620)) ([ab363e8](https://github.com/davidsneighbour/dotfiles/commit/ab363e8bd461e4f409ec709b6181c03c00dd1f31))
* **deps:** update caddy:2 docker digest to 4851e54 ([#621](https://github.com/davidsneighbour/dotfiles/issues/621)) ([1e59fef](https://github.com/davidsneighbour/dotfiles/commit/1e59fef8c87879f2d798f67daf1b952b0038a800))
* **deps:** update dependencies ([ab2293e](https://github.com/davidsneighbour/dotfiles/commit/ab2293ead51fea8a1d57bbecdb6f3d5f4d5be7e2))
* **deps:** update dgtlmoon/sockpuppetbrowser:latest docker digest to 6f681d4 ([#622](https://github.com/davidsneighbour/dotfiles/issues/622)) ([6ad7b00](https://github.com/davidsneighbour/dotfiles/commit/6ad7b00667ef0834cc385e2671b4e795fceb5dd3))
* **deps:** update docker.io/apache/tika:latest docker digest to 0f0fbd7 ([#623](https://github.com/davidsneighbour/dotfiles/issues/623)) ([240d360](https://github.com/davidsneighbour/dotfiles/commit/240d360d9e34ad95241fa76a92cd4a5b18b7f7d0))
* **deps:** update ghcr.io/alexta69/metube:latest docker digest to be802df ([#624](https://github.com/davidsneighbour/dotfiles/issues/624)) ([6a5392b](https://github.com/davidsneighbour/dotfiles/commit/6a5392b7e640f961b73de571b5d410ab6240a7e3))
* **deps:** update ghcr.io/dgtlmoon/changedetection.io:latest docker digest to b6aae25 ([#625](https://github.com/davidsneighbour/dotfiles/issues/625)) ([a69f912](https://github.com/davidsneighbour/dotfiles/commit/a69f912b520df42734e200380af17e61c98e03bb))

## [2.37.3](https://github.com/davidsneighbour/dotfiles/compare/v2.37.2...v2.37.3) (2026-11-19)

### Fix


### Build

* **deps:** update dependencies ([5c9d691](https://github.com/davidsneighbour/dotfiles/commit/5c9d6914073d0018f7724992c1932c260031d658))

### Chore

* **agents:** record logo-design skill ([15642cf](https://github.com/davidsneighbour/dotfiles/commit/15642cf5109a61ce865098254efb64c087efb8f2))
* **session:** update VoiceStudio launcher ([a2433d2](https://github.com/davidsneighbour/dotfiles/commit/a2433d246d8a1586cbb02eda308848a767769586))

## [2.37.2](https://github.com/davidsneighbour/dotfiles/compare/v2.37.1...v2.37.2) (2026-11-16)

### Fix

* **agents:** explain broken-link conflicts and how to remove them ([bf207ff](https://github.com/davidsneighbour/dotfiles/commit/bf207ff7f5e545142ffb78aee7acee1eb15e20ca))
* **bashrc:** remove skillz links into deleted skill repositories ([8d69912](https://github.com/davidsneighbour/dotfiles/commit/8d699127b9e53b84c0e56cc1c6811d953c171ebe))

### Chore

* **agents:** track the hallmark skill in the skills lockfile ([32bc079](https://github.com/davidsneighbour/dotfiles/commit/32bc079f7f45b0ebd8599b5e9bd6203952d61c65))
* **bashrc:** stop linking the removed skills repository through skillz ([0114a8b](https://github.com/davidsneighbour/dotfiles/commit/0114a8b4d4e77955fa7f912a9290d44e930b79d7))

## [2.37.1](https://github.com/davidsneighbour/dotfiles/compare/v2.37.0...v2.37.1) (2026-11-16)

### Build

* **deps:** update budtmo/docker-android:emulator_14.0 docker digest to 8ee678c ([#618](https://github.com/davidsneighbour/dotfiles/issues/618)) ([673df80](https://github.com/davidsneighbour/dotfiles/commit/673df802565b8a5ddaf220e7f2517dbd18bc1fb1))
* **deps:** update caddy:2 docker digest to 4e2425f ([#619](https://github.com/davidsneighbour/dotfiles/issues/619)) ([fecfed4](https://github.com/davidsneighbour/dotfiles/commit/fecfed4438665c795615deb5150be552b0d7f1f9))
* **deps:** update dependencies ([8297f29](https://github.com/davidsneighbour/dotfiles/commit/8297f29158e6d72325cae3a6e9824f3809c41eac))

## [2.37.0](https://github.com/davidsneighbour/dotfiles/compare/v2.36.1...v2.37.0) (2026-11-13)

### Feat

* **clockify:** show form load errors in the app design ([25ac6ed](https://github.com/davidsneighbour/dotfiles/commit/25ac6edd21c298d36ea1bbb6e9d95b3cd9c553a6))
* **containers:** add on-demand Android emulator for mobile browser tests ([0d76c53](https://github.com/davidsneighbour/dotfiles/commit/0d76c53fc1e787292e0a48bdf4cc5e07d72421e3))
* **containers:** tile the Android emulator window at the right edge ([c776fd5](https://github.com/davidsneighbour/dotfiles/commit/c776fd565b51a2ee937c7cab2570772364053f0b))

### Fix

* **bashrc:** load the completion engine before registrations ([b4befa3](https://github.com/davidsneighbour/dotfiles/commit/b4befa3af9eb46c8f4f5b79e90706c15c369a2e5))
* **clockify:** keep status and reminders local to respect the API rate limit ([0c79b67](https://github.com/davidsneighbour/dotfiles/commit/0c79b67b572c56f45220c77999e172175dcf1347))

## [2.36.1](https://github.com/davidsneighbour/dotfiles/compare/v2.36.0...v2.36.1) (2026-11-13)

### Build

* **deps:** update caddy:2 docker digest to 9c1b76f ([#616](https://github.com/davidsneighbour/dotfiles/issues/616)) ([efaf3c2](https://github.com/davidsneighbour/dotfiles/commit/efaf3c2222bd26f19e33ff9e21fdddf6422f1204))
* **deps:** update dgtlmoon/sockpuppetbrowser:latest docker digest to 453381b ([#617](https://github.com/davidsneighbour/dotfiles/issues/617)) ([4ceccf7](https://github.com/davidsneighbour/dotfiles/commit/4ceccf7067a7bd71ae3697752b8eb242263946cf))

## [2.36.0](https://github.com/davidsneighbour/dotfiles/compare/v2.35.1...v2.36.0) (2026-11-13)

### Feat

* add hourly tracking reminders ([77deef4](https://github.com/davidsneighbour/dotfiles/commit/77deef47fb4869d5b66351b7276d86b80e541bde))
* **bashrc:** add help-driven command completion ([5fdb0dd](https://github.com/davidsneighbour/dotfiles/commit/5fdb0dd94f13510de6385d1acd0fcc1e013447ed))
* **bashrc:** register help-driven completion for dmarc ([b951d87](https://github.com/davidsneighbour/dotfiles/commit/b951d87f628e9708c8b2202e97053c3d147986c1))
* **configs:** establish local npm CLI linking ([75e5cff](https://github.com/davidsneighbour/dotfiles/commit/75e5cff046543cee3ade34914efdc3edeb006950))

### Refactor

* **ai:** modularise global agent instructions ([088e066](https://github.com/davidsneighbour/dotfiles/commit/088e0668a77d2a2825783b4283daad07cec5ab3d))
* **ai:** move decision adjudication rules to a topic file ([70edb0e](https://github.com/davidsneighbour/dotfiles/commit/70edb0e1271d25007a1a7893260750d4949bd7d7))

### Build

* **skills:** add gh skills ([a999ff6](https://github.com/davidsneighbour/dotfiles/commit/a999ff6c82f07cda55319c26b8c89f4969e2aa71))

## [2.35.1](https://github.com/davidsneighbour/dotfiles/compare/v2.35.0...v2.35.1) (2026-11-12)

### Fix

* **ai:** update humanizer skill hash in skills lockfile ([2e2208d](https://github.com/davidsneighbour/dotfiles/commit/2e2208dfcfd7ca59c554e1e0ceb4137313b0d546))

### Docs

* **ai:** write "front matter" in global agent instructions ([62d6c74](https://github.com/davidsneighbour/dotfiles/commit/62d6c749246aca00c8a760dcde9d94a5b2837d40))
* remove pre-2.0.0 releases from changelog ([677941e](https://github.com/davidsneighbour/dotfiles/commit/677941eb3bf34f7c2a359ba89e5578b68440105d))

## [2.35.0](https://github.com/davidsneighbour/dotfiles/compare/v2.34.2...v2.35.0) (2026-11-11)

### Feat

* **session:** configure wallpaper and lock screen images centrally ([ef9087d](https://github.com/davidsneighbour/dotfiles/commit/ef9087d77db8b3516b3899b6556a4bf15d2d0380))

### Fix

* add DO_NOT_TRACK env variable ([523a76a](https://github.com/davidsneighbour/dotfiles/commit/523a76ac8ddf84de492e9b9ee530df3554bd796c))
* **ai:** update global skills ([1452020](https://github.com/davidsneighbour/dotfiles/commit/1452020f4b1c977a2aab0585996cf169ae257337))
* **session:** scale lock screen image to cover each screen ([fe35a6c](https://github.com/davidsneighbour/dotfiles/commit/fe35a6c18e912f131f39da958818fb5fdd3b2d27))
* update lockscreen and background wallpaper ([a015f3a](https://github.com/davidsneighbour/dotfiles/commit/a015f3a2aded1f90ed6d916f3af4f305460eaa05))

### Chore

* **session:** resize wallpaper and lock screen images to 2000px ([5035f02](https://github.com/davidsneighbour/dotfiles/commit/5035f026191634ed50288661e470960249ea78de))

## [2.34.2](https://github.com/davidsneighbour/dotfiles/compare/v2.34.1...v2.34.2) (2026-11-10)

### Fix

* **tools:** stop echoing non-Error values in storage server responses ([fbbc76f](https://github.com/davidsneighbour/dotfiles/commit/fbbc76f14fbb94bdb1367759a5c391441cf4251a))

### Build

* **deps:** fix vulnerable dependencies via updates and overrides ([e186444](https://github.com/davidsneighbour/dotfiles/commit/e18644497f043e06a643d6f7c3b92f3adb779929))
* **deps:** remove unused deepmerge ([02c4af4](https://github.com/davidsneighbour/dotfiles/commit/02c4af42269d875b483fc1bcb48af326c5d77214))

### Chore

* **configs:** disable heading case lint and skip scratch directories ([8b4568f](https://github.com/davidsneighbour/dotfiles/commit/8b4568f29afc3c28dd89603d4b1324b7ca0a52de))

## [2.34.1](https://github.com/davidsneighbour/dotfiles/compare/v2.34.0...v2.34.1) (2026-11-10)

### Fix

* **bashrc:** guard missing state entries in OpenRouter helper ([88310da](https://github.com/davidsneighbour/dotfiles/commit/88310da940a44bd953188da522dee5a451adec3a))
* **configs:** skip Node.js pre-releases in the Current update job ([eb69afb](https://github.com/davidsneighbour/dotfiles/commit/eb69afb4b218fa1b47df06a8ab1692fcd20c60f1))

### Chore

* **configs:** remove mise and use nvm as the only Node manager ([fd27256](https://github.com/davidsneighbour/dotfiles/commit/fd27256ae0427ac563a363302e451f15a8eb9bb8))
* **deps:** update caddy:2 docker digest to ce773ec ([#610](https://github.com/davidsneighbour/dotfiles/issues/610)) ([b6be16e](https://github.com/davidsneighbour/dotfiles/commit/b6be16e280b04dab9b64d3cce329d4f5179f04dc))
* **deps:** update docker.io/library/redis:8 docker digest to 1f88291 ([#614](https://github.com/davidsneighbour/dotfiles/issues/614)) ([6a2172f](https://github.com/davidsneighbour/dotfiles/commit/6a2172fe5200d49f273291bc9e17e8f06a4fbe31))
* **deps:** update ghcr.io/alexta69/metube:latest docker digest to 96dfbf0 ([#611](https://github.com/davidsneighbour/dotfiles/issues/611)) ([4d1faba](https://github.com/davidsneighbour/dotfiles/commit/4d1faba94e7cc72cc3dfd54a2ccc264134ae704f))
* **deps:** update ghcr.io/dgtlmoon/changedetection.io:latest docker digest to 47b1e9c ([#612](https://github.com/davidsneighbour/dotfiles/issues/612)) ([8dc5b38](https://github.com/davidsneighbour/dotfiles/commit/8dc5b384f0eb6a8917b829285a18b5d831abfcaf))
* **deps:** update ghcr.io/paperless-ngx/paperless-ngx:latest docker digest to d704e84 ([#613](https://github.com/davidsneighbour/dotfiles/issues/613)) ([d29b14a](https://github.com/davidsneighbour/dotfiles/commit/d29b14a13a151f50dc2b675648cea3d3bac4b0ef))
* **deps:** update louislam/uptime-kuma:2 docker digest to e88415a ([#615](https://github.com/davidsneighbour/dotfiles/issues/615)) ([d35c749](https://github.com/davidsneighbour/dotfiles/commit/d35c74998668f68e4cc481e95ee74e203e07c16f))

## [2.34.0](https://github.com/davidsneighbour/dotfiles/compare/v2.33.1...v2.34.0) (2026-11-09)

### Feat

* add Paper Mono font ([3e95034](https://github.com/davidsneighbour/dotfiles/commit/3e9503463cf12f8648b64b7340df2c95b737eb6f))
* **agents:** add and adopt skills with the agent-skills command ([9747e95](https://github.com/davidsneighbour/dotfiles/commit/9747e9513eeb4e7648c7f9aa8085ccc03334e76c))
* **agents:** manage third-party skills through a tracked lockfile ([c762db3](https://github.com/davidsneighbour/dotfiles/commit/c762db30f919b4a2c555c624824bf12032b4ddb7))
* **bashrc:** use eza with icons and long listings for ls shortcuts ([ac64d54](https://github.com/davidsneighbour/dotfiles/commit/ac64d54a9ec330fb05ea22f5053544bbaf8c96d3))
* **containers:** add OpenSEO and OpenProject stacks for hal2026 ([13ae372](https://github.com/davidsneighbour/dotfiles/commit/13ae372ae9e2795beed553f49a0b42376bd417bc))
* **containers:** serve FreshRSS over HTTPS on the LAN address ([a706aee](https://github.com/davidsneighbour/dotfiles/commit/a706aeecc2ac2505b010c3ac86536905f9df4724))
* **session:** manage eza theme through dotbot ([65973c3](https://github.com/davidsneighbour/dotfiles/commit/65973c3e20160016256b6c542eb5e11ae35ff755))

### Fix

* **bashrc:** clearout unused particles in bashrc ([28233f2](https://github.com/davidsneighbour/dotfiles/commit/28233f29df20fb40e0edd064f1d3d77501fab14a))
* **bashrc:** keep the skillz cleanup step from failing on managed links ([a53201c](https://github.com/davidsneighbour/dotfiles/commit/a53201c2a22222e3f701fddaf94b55e856ebbbdc))
* **bashrc:** report all skillz name conflicts in one run ([26bc369](https://github.com/davidsneighbour/dotfiles/commit/26bc36969fe698b47cc5240ea83ddf375015a900))
* **dotbot:** use cron Node runtime for log cleanup ([3808558](https://github.com/davidsneighbour/dotfiles/commit/3808558e75cc0067baaeb04a387dfc773e384e4f))
* **session:** normalise Thunar accelerator map header in Git ([ab52318](https://github.com/davidsneighbour/dotfiles/commit/ab52318e272e4fabd94bdfaf8231e736aaffd137))

### Docs

* **agents:** commit completed changes without asking ([94c7a81](https://github.com/davidsneighbour/dotfiles/commit/94c7a81022ccfe3e9298d6c82b2980018c0ff076))

### Build

* **deps:** update dependencies ([354d7e5](https://github.com/davidsneighbour/dotfiles/commit/354d7e5ba5350f9f8d2dd4fa8729074124a12ff5))
* **vscode:** use Monaspace Argon NF for terminal icons ([551f2e3](https://github.com/davidsneighbour/dotfiles/commit/551f2e31b8404b494d8871f6141680324a06ef2e))

### Chore

* **agents:** track 229 more third-party skills ([a5139c8](https://github.com/davidsneighbour/dotfiles/commit/a5139c8d0ea2b60d6ad9037307543386b7d449f6))
* **agents:** track the GSAP skills in the skills lockfile ([5539ca9](https://github.com/davidsneighbour/dotfiles/commit/5539ca9a9c97dcac8bc6a27821496da85e62f0df))
* **bashrc:** link the skills repository through skillz again ([f4e6469](https://github.com/davidsneighbour/dotfiles/commit/f4e6469f32220bfc5501b81d58b8d41e94271a67))
* **containers:** remove OpenSEO stack from hal2026 ([88f6fca](https://github.com/davidsneighbour/dotfiles/commit/88f6fca01b954f45d22ce6dd349dbd61b8702a34))

## [2.33.1](https://github.com/davidsneighbour/dotfiles/compare/v2.33.0...v2.33.1) (2026-11-05)

### Chore

* **deps:** pin dependencies ([#606](https://github.com/davidsneighbour/dotfiles/issues/606)) ([29219bb](https://github.com/davidsneighbour/dotfiles/commit/29219bb198b09d0b7ed66bd58bcb27f4c1281cd3))
* **deps:** update binwiederhier/ntfy:latest docker digest to 1875ddc ([#607](https://github.com/davidsneighbour/dotfiles/issues/607)) ([c4c885d](https://github.com/davidsneighbour/dotfiles/commit/c4c885dacee22cb02df5c5168cf33fb0aaa68ca9))
* **deps:** update docker.io/library/redis:8 docker digest to f245f4c ([#608](https://github.com/davidsneighbour/dotfiles/issues/608)) ([8236876](https://github.com/davidsneighbour/dotfiles/commit/82368767c8746f4abec32e6558bbe8cef931ad2e))
* **deps:** update ghcr.io/alexta69/metube:latest docker digest to a97f455 ([#609](https://github.com/davidsneighbour/dotfiles/issues/609)) ([687f8b3](https://github.com/davidsneighbour/dotfiles/commit/687f8b3419f814e0f77649357fc05bd658c72bea))

## [2.33.0](https://github.com/davidsneighbour/dotfiles/compare/v2.32.0...v2.33.0) (2026-11-05)

### Feat

* **tools:** add Clockify tag classes ([d6b3ea6](https://github.com/davidsneighbour/dotfiles/commit/d6b3ea61d1cdadcd6fdffc69f56f3e3694a8017e))

### Fix


## [2.32.0](https://github.com/davidsneighbour/dotfiles/compare/v2.31.2...v2.32.0) (2026-11-04)

### Feat

* **config:** add central configuration tools ([af2ceea](https://github.com/davidsneighbour/dotfiles/commit/af2ceea3262c34727d06de2f98a262f613ba3d10))

### Fix


### Refactor

* **agents:** rename global instruction source ([25f183d](https://github.com/davidsneighbour/dotfiles/commit/25f183de76087932e8625c0cc6ef3537ad75667c))

### Docs

* **agents:** update global working instructions ([2d6cd7a](https://github.com/davidsneighbour/dotfiles/commit/2d6cd7a8c22061244cda0d8ada4d078a65b33ccc))

### Build

* **deps:** update development dependencies ([859d204](https://github.com/davidsneighbour/dotfiles/commit/859d2040dcd118e2ab80d7e029ccf219dd0b9c01))

### Chore

* **editor:** configure schema and workspace colour ([aab8fc6](https://github.com/davidsneighbour/dotfiles/commit/aab8fc667cfd69f7ffd2654c7e4303b3736d3ca1))

## [2.31.2](https://github.com/davidsneighbour/dotfiles/compare/v2.31.1...v2.31.2) (2026-11-03)

### Fix

* purge atuin docs ([50b86ee](https://github.com/davidsneighbour/dotfiles/commit/50b86eee26b7c22192d31c8f8f87cab3c5c89435))
* **session:** detach browser during gdrive reauth ([c665c83](https://github.com/davidsneighbour/dotfiles/commit/c665c8350a6c5a63a45f92e0fbff0229f7526033))

### Refactor

* keep shared agent instructions in dotfiles ([ba3ca0c](https://github.com/davidsneighbour/dotfiles/commit/ba3ca0c86baa8c2f4b646c43d53514478c7e9543))

### Test

* redirect colour checks explicitly ([96ac92f](https://github.com/davidsneighbour/dotfiles/commit/96ac92f875d68e5fb69abb4ac4820aa634410c48))

## [2.31.1](https://github.com/davidsneighbour/dotfiles/compare/v2.31.0...v2.31.1) (2026-11-01)

### Docs

* **ai:** add ubuntu wiki mcp setup ([e41fa4c](https://github.com/davidsneighbour/dotfiles/commit/e41fa4cdc227c570db5cbf6f14d34f4eac0192bc))

### Build

* **deps:** update dependencies ([17c43d5](https://github.com/davidsneighbour/dotfiles/commit/17c43d5007653abd4ac10e94465b9dd96594b5da))

## [2.31.0](https://github.com/davidsneighbour/dotfiles/compare/v2.30.1...v2.31.0) (2026-10-31)

### Feat

* **bashrc:** add a row counter to git-repos-status ([bab23f8](https://github.com/davidsneighbour/dotfiles/commit/bab23f83b8d07983879aaa74124f58417ea9cfa8))
* **bashrc:** default git-repos-status to the current directory ([f8c1953](https://github.com/davidsneighbour/dotfiles/commit/f8c19539f9c66300c40d80505240df4651df4ae2))
* **bashrc:** let git-repos-status check a single repository root ([cab73d7](https://github.com/davidsneighbour/dotfiles/commit/cab73d7266d02f78b995be251bd85958c5c72094))

### Build

* **containers:** pin hal2025 images by digest and let Renovate update them ([eeb0fae](https://github.com/davidsneighbour/dotfiles/commit/eeb0fae1b8460fbf28de51c40f4fc84d37f52a7f))

### Chore

* **configs:** archive hal2026 Argon ONE V2 setup scripts ([7e09acd](https://github.com/davidsneighbour/dotfiles/commit/7e09acd2e9dc0c425bba0ba4439ff4942bba200a))
* **deps:** update dependency lucide-react to v1.62.0 ([#605](https://github.com/davidsneighbour/dotfiles/issues/605)) ([b538038](https://github.com/davidsneighbour/dotfiles/commit/b538038b22f73a886a4fba7bd7408d43b4547bc9))
* **linting:** remove markdownlint ignore for deleted theme folder ([c4accf2](https://github.com/davidsneighbour/dotfiles/commit/c4accf2d13c4bea6460f27b4f46fbbb3b5ee3a62))

## [2.30.1](https://github.com/davidsneighbour/dotfiles/compare/v2.30.0...v2.30.1) (2026-10-30)

### Fix

* **workspaces:** add icon rules for new VS Code class and ChatGPT app ([662aa8a](https://github.com/davidsneighbour/dotfiles/commit/662aa8a8abae2f355f6994fbcedcf091ff537166))

### Docs

* **fix:** update tools README.md ([7ed138f](https://github.com/davidsneighbour/dotfiles/commit/7ed138f2d836ff564dc0c44167895b6ed34f33f9))

### Build

* **deps:** update lockfile dependencies ([#604](https://github.com/davidsneighbour/dotfiles/issues/604)) ([6db509a](https://github.com/davidsneighbour/dotfiles/commit/6db509ac6397d5d4280d646d02de4b75598b8401))

### Chore

* **git:** align delta syntax theme with the DNB terminal theme ([dc08306](https://github.com/davidsneighbour/dotfiles/commit/dc08306904324a8ebce12848010e82e9d5513773)), closes [#602](https://github.com/davidsneighbour/dotfiles/issues/602)

## [2.30.0](https://github.com/davidsneighbour/dotfiles/compare/v2.29.0...v2.30.0) (2026-10-29)

### Feat

* add gdrive PATH wrapper and profile listing ([471dd09](https://github.com/davidsneighbour/dotfiles/commit/471dd098a960439dfdb13184cc4e09a4f9004618))
* **bashrc:** add DNB terminal UI facade with Dracula Pro theme ([2f7d11f](https://github.com/davidsneighbour/dotfiles/commit/2f7d11faffa61356103d73398005aaff1c47d3f2)), references [#602](https://github.com/davidsneighbour/dotfiles/issues/602)
* **bashrc:** add OpenRouter model catalogue helper ([d0ea4e0](https://github.com/davidsneighbour/dotfiles/commit/d0ea4e0bc685ae141c981916c1f024c3e7a966f8))
* **bashrc:** keep mailbox history in a gitignored data directory ([fa7380f](https://github.com/davidsneighbour/dotfiles/commit/fa7380f8995b90495a4486b0d954760df356f5ad))
* **bashrc:** log mailbox quota history and add history analyser ([2e4b26f](https://github.com/davidsneighbour/dotfiles/commit/2e4b26f0e79cd19d906452433ea0a0ca7d06494e))
* **bashrc:** switch to the Dracula Pro Nosferatu palette ([57f8d98](https://github.com/davidsneighbour/dotfiles/commit/57f8d987c0bf557ad1dcbad9d8877e83be4ca279))
* **configs:** maintain a stable LTS runtime for cron ([f4a25f8](https://github.com/davidsneighbour/dotfiles/commit/f4a25f81f9ccd96492fe584a38e367505b309372))

### Fix

* **starship:** use Nosferatu colours for git status dots ([0d06471](https://github.com/davidsneighbour/dotfiles/commit/0d06471f5095ae2e608e1dea5ff08e79546a0572))
* **workspace:** launch WhatsApp on a dynamic workspace ([2c284a9](https://github.com/davidsneighbour/dotfiles/commit/2c284a96026025369f695a6c702313a01734ea95))

### Docs

* add Tailscale network reference ([02b5cb4](https://github.com/davidsneighbour/dotfiles/commit/02b5cb42a99e22c6a0c83d201d760c859dd0d552))
* align and optimise agent instructions ([2c24f3e](https://github.com/davidsneighbour/dotfiles/commit/2c24f3e01c43fd1baef7c9ee92f4d2a7ad136320))

### Build

* **deps:** update dependencies ([77f0cc0](https://github.com/davidsneighbour/dotfiles/commit/77f0cc0164f38b9bdec4ca2a092a5cca79a34259))
* **deps:** update secretlint to 13.1.0 and @types/node to 26.6.6 ([5668f92](https://github.com/davidsneighbour/dotfiles/commit/5668f923396cf38c1158974b531c30aa354ec1bb))

### Chore

* **bashrc:** remove mailbox monitor export.html ([9ef6ca7](https://github.com/davidsneighbour/dotfiles/commit/9ef6ca75217f95f5fc64248e4bf1037ba39a0823))
* **fonts:** update Lucide icon font ([b4af093](https://github.com/davidsneighbour/dotfiles/commit/b4af093e392357c21319220109f97c1cd6884c1a))

## [2.29.0](https://github.com/davidsneighbour/dotfiles/compare/v2.28.2...v2.29.0) (2026-10-27)

### Feat

* **session:** add dedicated WhatsApp browser app ([0f852a8](https://github.com/davidsneighbour/dotfiles/commit/0f852a8ade82068c2f1204e484a871e300eab911))

### Style


## [2.28.2](https://github.com/davidsneighbour/dotfiles/compare/v2.28.1...v2.28.2) (2026-10-25)

### Fix

* update package.json for mailbox monitor ([59104f9](https://github.com/davidsneighbour/dotfiles/commit/59104f92e4619f7007ece57e4c2d458a871f77c7))

### Refactor

* **bashrc:** read mailbox quotas over SSH instead of the Pair panel ([7ba59b8](https://github.com/davidsneighbour/dotfiles/commit/7ba59b8c3ab85d28ba9bd73289ebf355bd66c4c4))

## [2.28.1](https://github.com/davidsneighbour/dotfiles/compare/v2.28.0...v2.28.1) (2026-10-25)

### Docs

* **session:** document the current desktop setup only ([70861bc](https://github.com/davidsneighbour/dotfiles/commit/70861bc575baaea40ac909fbe416553b6d1e52ae))

## [2.28.0](https://github.com/davidsneighbour/dotfiles/compare/v2.27.0...v2.28.0) (2026-10-25)

### Feat

* **packages:** add --depends-only option to tree and why ([a6078c0](https://github.com/davidsneighbour/dotfiles/commit/a6078c097733c3944daef6efb641491e7b92e9bb)), closes [#585](https://github.com/davidsneighbour/dotfiles/issues/585)
* **packages:** add --json, --version, history, and Graphviz export ([45726cf](https://github.com/davidsneighbour/dotfiles/commit/45726cfa3779691b139648a4817b4a70c9e5b009)), closes [#586](https://github.com/davidsneighbour/dotfiles/issues/586)

### Refactor


### Build

* **biome:** exclude markdown files ([079f3f1](https://github.com/davidsneighbour/dotfiles/commit/079f3f1fca14b9dde1d3a4c16bef595984bd4f9b))
* **deps:** bump the npm_and_yarn group across 1 directory with 2 updates ([#601](https://github.com/davidsneighbour/dotfiles/issues/601)) ([43ed310](https://github.com/davidsneighbour/dotfiles/commit/43ed3106e29745a40934ecee80dda2e023224a63))
* **deps:** update dependencies ([6bcfe94](https://github.com/davidsneighbour/dotfiles/commit/6bcfe9497024665e614a2fd9b5e6dbf67e7f06db))

### Chore

* **deps:** update dependency lucide-react to v1.61.0 ([#599](https://github.com/davidsneighbour/dotfiles/issues/599)) ([85f78f7](https://github.com/davidsneighbour/dotfiles/commit/85f78f7ac0caf6201b78703c03c60f99495eb5ba))
* **deps:** update dependency vite to v8.3.5 ([#600](https://github.com/davidsneighbour/dotfiles/issues/600)) ([899cac2](https://github.com/davidsneighbour/dotfiles/commit/899cac25a14d6593886803b65e1e370793726c50))
* **deps:** update react monorepo to v19.3.1 ([#598](https://github.com/davidsneighbour/dotfiles/issues/598)) ([28dab00](https://github.com/davidsneighbour/dotfiles/commit/28dab00c72f812ac8a18885e5a46d4e463ff44d2))

## [2.27.0](https://github.com/davidsneighbour/dotfiles/compare/v2.26.0...v2.27.0) (2026-10-25)

### Feat

* **git-collection:** accept expected missing repositories ([eff1f95](https://github.com/davidsneighbour/dotfiles/commit/eff1f95116250ff8f7f68f7f1730c57e7a241c6a))
* **session:** start Obsidian with gnome-libsecret password store ([2a68804](https://github.com/davidsneighbour/dotfiles/commit/2a68804c9e2a50094f50c4bf3796a4aaf7a819a6))

### Fix

* update lucide font preview list ([af0581d](https://github.com/davidsneighbour/dotfiles/commit/af0581d6a2317767e5db75c43abe26acd41cf017))

### Build

* **deps:** update dependencies ([4e76f2e](https://github.com/davidsneighbour/dotfiles/commit/4e76f2ee6d8d1f06bf8108b5f2654343b7f7fcd2))

### Chore

* **fonts:** link Nagasaki font from protected repository ([e5bfdbe](https://github.com/davidsneighbour/dotfiles/commit/e5bfdbe27569c8b68ccc1eeb94d22db887bba585))
* **fonts:** update Lucide icon font ([cabd297](https://github.com/davidsneighbour/dotfiles/commit/cabd297755550af37afbe86a8333256220bf1e00))
* **session:** add VoiceStudio 0.5.6 launcher ([6908397](https://github.com/davidsneighbour/dotfiles/commit/690839795134f8a44bea538b4895438b67454f0c))
* **session:** register Claude launcher for MCP bundle and skill files ([69ad7e9](https://github.com/davidsneighbour/dotfiles/commit/69ad7e90036f8484f95581ee3c323ee922789c55))

## [2.26.0](https://github.com/davidsneighbour/dotfiles/compare/v2.25.0...v2.26.0) (2026-10-23)

### Feat

* **session:** start Discord minimised at login ([2c26901](https://github.com/davidsneighbour/dotfiles/commit/2c26901a2646d7d8c5d11bf5b828264df7bda342))
* **tools:** add storage catalogue and search ([9f459ba](https://github.com/davidsneighbour/dotfiles/commit/9f459ba153281be817ac172a0988326d690a8b13))

### Fix

* **bashrc:** restore Pair mailbox monitoring with 2FA ([0698e7b](https://github.com/davidsneighbour/dotfiles/commit/0698e7bb5e6ea53713d94b19fb9eabbb985c7475))

### Chore

* **session:** update Recordly launcher to 1.4.0 ([64190ae](https://github.com/davidsneighbour/dotfiles/commit/64190ae9394af0509a89f80ddd2622fb434bbd02))

## [2.25.0](https://github.com/davidsneighbour/dotfiles/compare/v2.24.0...v2.25.0) (2026-10-21)

### Feat

* **session:** add floating tasks app window on Ctrl+Shift+Alt+P ([d631bff](https://github.com/davidsneighbour/dotfiles/commit/d631bffb5958defa703d1cac20f7b77d60529c4e))

### Build


### Chore

* **containers:** stop tracking stirling data directory ([9baf693](https://github.com/davidsneighbour/dotfiles/commit/9baf693c8d04daff6d15e03cb864b2114358212a))
* **mise:** pin node 26 for mise ([950e9f7](https://github.com/davidsneighbour/dotfiles/commit/950e9f73bde6ad714d5c53d28a20ce2f91a57980))
* **vscode:** sort dictionary and add truecolor terms ([63e6955](https://github.com/davidsneighbour/dotfiles/commit/63e6955b790c9edc41b37b4af7afa6513b7cf203))

## [2.24.0](https://github.com/davidsneighbour/dotfiles/compare/v2.23.1...v2.24.0) (2026-10-18)

### Feat

* **git:** add git-repos-status helper for multi-repository overview ([f2f33f5](https://github.com/davidsneighbour/dotfiles/commit/f2f33f50724fc0da8fca7f17ad86c5f70b8c248d))

### Build

* **deps:** bump source-map-js ([#592](https://github.com/davidsneighbour/dotfiles/issues/592)) ([1ca5b61](https://github.com/davidsneighbour/dotfiles/commit/1ca5b61c1022c8197f21b1555147339cd9d7d256))
* **deps:** update dependencies ([cb32579](https://github.com/davidsneighbour/dotfiles/commit/cb32579ca33f0b03f59d32c9028e0ce00f5725ae))
* **deps:** update dependency @types/node to v26.6.5 ([#593](https://github.com/davidsneighbour/dotfiles/issues/593)) ([b121217](https://github.com/davidsneighbour/dotfiles/commit/b121217791b643bf39376235f3d65d4a10915bb4))
* **deps:** update dependency @types/node to v26.6.5 ([#594](https://github.com/davidsneighbour/dotfiles/issues/594)) ([5c9b1ca](https://github.com/davidsneighbour/dotfiles/commit/5c9b1cabd399c8f1680ddab1dec0215f7334dcf0))
* **deps:** update dependency @vitejs/plugin-react to v6.1.2 ([#588](https://github.com/davidsneighbour/dotfiles/issues/588)) ([421c647](https://github.com/davidsneighbour/dotfiles/commit/421c64795216bd86038a053d0d2729c7a85caee9))
* **deps:** update dependency lucide-react to v1.57.0 ([#590](https://github.com/davidsneighbour/dotfiles/issues/590)) ([1cb8e68](https://github.com/davidsneighbour/dotfiles/commit/1cb8e686fd276269b5fefe851c18fe3d3df524cb))
* **deps:** update dependency playwright to v1.64.1 ([#595](https://github.com/davidsneighbour/dotfiles/issues/595)) ([fc22329](https://github.com/davidsneighbour/dotfiles/commit/fc223290b3f8d746e4c1c76eb5dba2ab02cad560))
* **deps:** update dependency playwright to v1.64.1 ([#596](https://github.com/davidsneighbour/dotfiles/issues/596)) ([2096533](https://github.com/davidsneighbour/dotfiles/commit/2096533e3998200dc74d284de90778aa5f9ec28f))
* **deps:** update dependency vite to v8.3.4 ([#589](https://github.com/davidsneighbour/dotfiles/issues/589)) ([acf3482](https://github.com/davidsneighbour/dotfiles/commit/acf3482c315e4591aab4b5d445971e18d39ca6cd))
* **deps:** update radix-ui-primitives monorepo ([#591](https://github.com/davidsneighbour/dotfiles/issues/591)) ([6da0ac7](https://github.com/davidsneighbour/dotfiles/commit/6da0ac7f5b3e8be010179f120c9a1956111fa781))

## [2.23.1](https://github.com/davidsneighbour/dotfiles/compare/v2.23.0...v2.23.1) (2026-10-18)

### Fix

* **dotbot:** update node version for cronjobs ([bfc87aa](https://github.com/davidsneighbour/dotfiles/commit/bfc87aae2d9d13a2c50d5f441a8efb351a4762d0))

## [2.23.0](https://github.com/davidsneighbour/dotfiles/compare/v2.22.0...v2.23.0) (2026-10-15)

### Feat


### Fix

* **containers:** remove readeck ([0c322de](https://github.com/davidsneighbour/dotfiles/commit/0c322de96a33a7e73a9420b025cf7517e960abf3))

### Style

* **workspaces:** remove trailing blank line in cookie clicker launcher ([f28eaa1](https://github.com/davidsneighbour/dotfiles/commit/f28eaa1c05aeb032343a5f32d84b7d53cd82252a))

### Chore


## [2.22.0](https://github.com/davidsneighbour/dotfiles/compare/v2.21.0...v2.22.0) (2026-10-14)

### Feat

* lucide font downloader ([76de8a6](https://github.com/davidsneighbour/dotfiles/commit/76de8a608a3c32e6239cc77fdec9d1550275cfe4))
* **packages:** add read-only APT package inspection tool ([7995ca4](https://github.com/davidsneighbour/dotfiles/commit/7995ca4595604f96abc68855ad6bd54324c74879))
* **session:** move session health checks into system checkup ([aed95cd](https://github.com/davidsneighbour/dotfiles/commit/aed95cd9fb9dffee25a3ccca5ff31056a9ad3f84))

### Fix

* add ai file check to system checkup ([a41727d](https://github.com/davidsneighbour/dotfiles/commit/a41727d3cd55f14aca556ebe5b8b52c51651ff18))
* commit without linting contents of lucide font package ([747ad54](https://github.com/davidsneighbour/dotfiles/commit/747ad54921a80114317f400ff1cb87f8feaa7ff9))
* open new window on subl call ([8a9b1f7](https://github.com/davidsneighbour/dotfiles/commit/8a9b1f794360d883f29e243b4ccc3cc4db5173d0))
* remove obsolete interface restart ([44f3a4e](https://github.com/davidsneighbour/dotfiles/commit/44f3a4e85e499954fd7822a8a6f0eaa2a46dc6d1))
* **session:** stop stale gdrive auth process blocking reauth ([725c158](https://github.com/davidsneighbour/dotfiles/commit/725c158a0c651aaf78d0c1da7ee93b2256baea1c))
* **subl:** update sublime edit configuration ([9891430](https://github.com/davidsneighbour/dotfiles/commit/98914301ccb30a24beca579e976f2dc93da933d3))
* **workspaces:** cookieclicker icon ([6e4d233](https://github.com/davidsneighbour/dotfiles/commit/6e4d2330be18c0a900ce0cf26a1bd238c86dff30))
* **workspaces:** update enpass icon setup ([a9fd077](https://github.com/davidsneighbour/dotfiles/commit/a9fd077ada76b3a818f9ba0236b02402c0d2c4ff))
* **workspaces:** write icons as escapes and add a Chrome icon ([9a525c3](https://github.com/davidsneighbour/dotfiles/commit/9a525c3199b23a48ea4c10f62304ede05743bdf4))

### Docs

* **packages:** link the planned additions to their issues ([d5e3667](https://github.com/davidsneighbour/dotfiles/commit/d5e36670080165db46a0d067e75ecd98b1e650e7))

### Build

* **deps:** update dependencies ([f30ce6c](https://github.com/davidsneighbour/dotfiles/commit/f30ce6cac4069bc45c52bb9e00e5ba5132433e3c))
* **deps:** update dependencies ([38fe15d](https://github.com/davidsneighbour/dotfiles/commit/38fe15d4a5c523f712ba206a2132802f69f8c1df))
* **deps:** update dependencies ([8d69545](https://github.com/davidsneighbour/dotfiles/commit/8d695454702a2f2699c221a8191d387c75959dd8))
* **deps:** update dependencies ([56fac02](https://github.com/davidsneighbour/dotfiles/commit/56fac029657bf07e0a2fc99e924ac90356cdfdb3))

### Chore

* **fonts:** update Lucide icon font ([f7a31d8](https://github.com/davidsneighbour/dotfiles/commit/f7a31d8c88085e0758a8fc43bb6127a7ad645e85))

## [2.21.0](https://github.com/davidsneighbour/dotfiles/compare/v2.20.0...v2.21.0) (2026-10-05)

### Feat

* **skillz:** add typed skill sources with nested tree support ([5f6bc46](https://github.com/davidsneighbour/dotfiles/commit/5f6bc46bad66392796d6c0134428764232e730fe))

### Fix

* weird spelling change in thunar config ([1e6ec36](https://github.com/davidsneighbour/dotfiles/commit/1e6ec3651f4931b27d448abea27c2635c014e71f))

## [2.20.0](https://github.com/davidsneighbour/dotfiles/compare/v2.19.1...v2.20.0) (2026-10-04)

### Feat

* add Git catalogue and update workstation assets ([cf9e2ac](https://github.com/davidsneighbour/dotfiles/commit/cf9e2accef5d43883d8eab16c8a93ae20e011ff8))
* schedule dotfiles Git catalogue updates ([bcf828f](https://github.com/davidsneighbour/dotfiles/commit/bcf828f76a12672f4881bb2f3b85786583a903a2))
* **session:** add dark mode and Enpass overrides ([ac904dd](https://github.com/davidsneighbour/dotfiles/commit/ac904dde3fafc8a64b1926b65fa7ea27402c6bc5))

### Perf

* scale Git reports for the approved repository scope ([4ed1c54](https://github.com/davidsneighbour/dotfiles/commit/4ed1c54aa9ecf168407bfbee866418e3ebfba5ff))

## [2.19.1](https://github.com/davidsneighbour/dotfiles/compare/v2.19.0...v2.19.1) (2026-10-03)

### Fix


## [2.19.0](https://github.com/davidsneighbour/dotfiles/compare/v2.18.0...v2.19.0) (2026-10-03)

### Feat

* **workspace:** add Git commit archive and cron sync ([eefb033](https://github.com/davidsneighbour/dotfiles/commit/eefb033f67efa9076b2c5ad836389881e4a131ff))

### Fix

* remove git commit log event log ([04aa950](https://github.com/davidsneighbour/dotfiles/commit/04aa950b16b96a4de253fff00c757de3125e16ba))
* update session wallpaper ([fd46ced](https://github.com/davidsneighbour/dotfiles/commit/fd46ced7aa3d7a5abba34e0c652cbfb508170791))

### Build

* **deps:** update dependencies ([f5af07e](https://github.com/davidsneighbour/dotfiles/commit/f5af07ebbb5df2b26e58feb1ac84d1f1f5dbb644))
* **deps:** update dependencies ([2b7def0](https://github.com/davidsneighbour/dotfiles/commit/2b7def0a39908878eac7e6fe83957738d3f15678))

### Chore

* **deps:** update dependency vite to v8.3.1 ([#583](https://github.com/davidsneighbour/dotfiles/issues/583)) ([9726e8c](https://github.com/davidsneighbour/dotfiles/commit/9726e8c15b80024e4dcb8c94001327b1f0b01aba))

## [2.18.0](https://github.com/davidsneighbour/dotfiles/compare/v2.17.0...v2.18.0) (2026-10-02)

### Feat

* **gh:** add clone-all command to github-manager ([147e80c](https://github.com/davidsneighbour/dotfiles/commit/147e80ccd08224dd8e9b6179b89922d78beb9993))

### Fix

* **rofi:** update power menu design ([bbba32b](https://github.com/davidsneighbour/dotfiles/commit/bbba32b53e85143a9d6ff81a3846507afce0f3d0))

### Build

* **deps:** override basic-ftp to 6.2.1 for get-uri ([0374366](https://github.com/davidsneighbour/dotfiles/commit/037436659193bafbbc232278eab9db152eca459f))

### Chore

* **session:** add Claude desktop launcher and update Thunar shortcuts ([e83ab17](https://github.com/davidsneighbour/dotfiles/commit/e83ab1777815afcdc1239dbb82cf66f7df233aa7))

## [2.17.0](https://github.com/davidsneighbour/dotfiles/compare/v2.16.3...v2.17.0) (2026-09-30)

### Feat

* add interface sounds for notifications ([d5d37d0](https://github.com/davidsneighbour/dotfiles/commit/d5d37d031848ee3fceea9110888a5b360b9948a8))

### Fix

* add statuss alias to git config ([9bcb6dd](https://github.com/davidsneighbour/dotfiles/commit/9bcb6dd0276b3eaf85ec6e509feb096b5b2e8f60))
* **clockify:** hide new tag field behind toggle ([c137dab](https://github.com/davidsneighbour/dotfiles/commit/c137dabaf7f17945b0e8222ea84f188341dbadbb))

### Build

* **deps:** update dependencies ([c45dca1](https://github.com/davidsneighbour/dotfiles/commit/c45dca1d779ba25ee9fe1cd3cf04000e4d10f16a))
* **deps:** update dependencies and fix audit findings ([683aa19](https://github.com/davidsneighbour/dotfiles/commit/683aa19a1e6fc45d1e07b9034b71a831de4110f3)), closes [#286](https://github.com/davidsneighbour/dotfiles/issues/286) [#287](https://github.com/davidsneighbour/dotfiles/issues/287) [#290](https://github.com/davidsneighbour/dotfiles/issues/290)

### Chore

* **session:** remove Kando pie menu and helper ([7849def](https://github.com/davidsneighbour/dotfiles/commit/7849def9702e968d3fd26c01bce0776680fb042e))

## [2.16.3](https://github.com/davidsneighbour/dotfiles/compare/v2.16.2...v2.16.3) (2026-09-30)

### Fix


## [2.16.2](https://github.com/davidsneighbour/dotfiles/compare/v2.16.1...v2.16.2) (2026-09-29)

### Fix

* **msgvault:** keep synch terminal in the top left ([7baffab](https://github.com/davidsneighbour/dotfiles/commit/7baffab53c373101d5ac285758d2728e9a82ed75))

## [2.16.1](https://github.com/davidsneighbour/dotfiles/compare/v2.16.0...v2.16.1) (2026-09-29)

### Fix

* **clockify:** stop exposing stack trace data in form error responses ([32e45db](https://github.com/davidsneighbour/dotfiles/commit/32e45dbbc8d5cdc01ba2051eca78ba377a8d537d)), closes [#7](https://github.com/davidsneighbour/dotfiles/issues/7)

## [2.16.0](https://github.com/davidsneighbour/dotfiles/compare/v2.15.1...v2.16.0) (2026-09-28)

### Feat

* **session:** manage notification daemon config with dotbot ([7edb17c](https://github.com/davidsneighbour/dotfiles/commit/7edb17c6731fd7356657a098c4ca82e1f8e7f877))

### Fix

* **gdrive:** fix re-authentication process for gdrive ([8248ad4](https://github.com/davidsneighbour/dotfiles/commit/8248ad4b497ee8e428e34904c455daf376975bb5))
* remove conky setup ([275e47b](https://github.com/davidsneighbour/dotfiles/commit/275e47b2d15bf150f7d26583e4979a031d6d1a97))
* **rofi:** header image sizing for all dialogues ([7d8b906](https://github.com/davidsneighbour/dotfiles/commit/7d8b9063fa85480b7ff57d3c8429168f619ad698))
* **skillz:** adapt skillz to new skillwerk repo format ([e387f6d](https://github.com/davidsneighbour/dotfiles/commit/e387f6d1187d2a3716a95a33830be544c0c4e02e))
* use flatter aspect ratio for rofi menu header image ([21a9590](https://github.com/davidsneighbour/dotfiles/commit/21a959053efc6273fd3df98a924422b9b4001609))

### Docs


### Build

* **deps:** update dependencies ([45a2a14](https://github.com/davidsneighbour/dotfiles/commit/45a2a148b2ca97078e3105d574f4183a7f4d8fb6))
* **deps:** update dependencies ([5dbf2fc](https://github.com/davidsneighbour/dotfiles/commit/5dbf2fc964be9f12e97cc12e24d92c4dfdeac787))

### Chore

* **deps:** update dependency lucide-react to v1.48.0 ([#582](https://github.com/davidsneighbour/dotfiles/issues/582)) ([efcc6e9](https://github.com/davidsneighbour/dotfiles/commit/efcc6e9c9388bf0cc14bf4151bdaae4480f7c9eb))
* **thunar:** update accelerator map header written by thunar ([1c14b56](https://github.com/davidsneighbour/dotfiles/commit/1c14b560868fd92e02fd31500eb233ad53b8eb7c))

## [2.15.1](https://github.com/davidsneighbour/dotfiles/compare/v2.15.0...v2.15.1) (2026-09-24)

### Fix

* **msgvault:** float and centre manual-sync terminal ([0ddb0f3](https://github.com/davidsneighbour/dotfiles/commit/0ddb0f32789bbbd33d1bcb2a79c9b91a37040002))

## [2.15.0](https://github.com/davidsneighbour/dotfiles/compare/v2.14.1...v2.15.0) (2026-09-24)

### Feat

* **clockify:** add project/title typeahead, end-now button, and tag picker ([5b411ee](https://github.com/davidsneighbour/dotfiles/commit/5b411ee524f6598cc0591a2eb48eb83ca72da03e))

### Fix

* **launchers:** consolidate launchers ([2e421f9](https://github.com/davidsneighbour/dotfiles/commit/2e421f973f75f7cb4de72f2eebfe41c7636dcf18))
* **msgvault:** export PATH in backup script for cron runs ([6da449d](https://github.com/davidsneighbour/dotfiles/commit/6da449dc35a5c8156d42acea17e1dcd36e6a3ef3))

### Build

* **deps:** update dependencies ([1a91dad](https://github.com/davidsneighbour/dotfiles/commit/1a91dad9dbd867586d3ad5a1e86fb94dad5b0db1))

## [2.14.1](https://github.com/davidsneighbour/dotfiles/compare/v2.14.0...v2.14.1) (2026-09-22)

### Fix

* **clockify:** stop leaking internal error details to form clients ([cf4cbae](https://github.com/davidsneighbour/dotfiles/commit/cf4cbae1721dc51548e7234fd63bb543894aa2ac)), references [#7](https://github.com/davidsneighbour/dotfiles/issues/7)

### Chore

* **deps:** add overrides to close npm vulnerability alerts ([d82a9be](https://github.com/davidsneighbour/dotfiles/commit/d82a9be6e908c2620d25d26ae497693eb2069b0f))
* **deps:** update dependency @types/node to v26.6.2 ([#581](https://github.com/davidsneighbour/dotfiles/issues/581)) ([74f0c4c](https://github.com/davidsneighbour/dotfiles/commit/74f0c4c947df0e133f5059b6c5240228c592830c))
* **deps:** update dependency playwright to v1.63.0 ([#572](https://github.com/davidsneighbour/dotfiles/issues/572)) ([d58acd8](https://github.com/davidsneighbour/dotfiles/commit/d58acd85283dc76645f7605933e30a5fe359c4dc))

## [2.14.0](https://github.com/davidsneighbour/dotfiles/compare/v2.13.0...v2.14.0) (2026-09-22)

### Feat

* **clockify:** add client and project management to the form and CLI ([1faac87](https://github.com/davidsneighbour/dotfiles/commit/1faac8708b32ac08ee996ce398324fc5ba5e1340))
* **msgvault:** back up every 3 hours, include config and tokens ([06d9b46](https://github.com/davidsneighbour/dotfiles/commit/06d9b46f12501f7e3b25566e5e49f6ad19d1c320))
* **tools:** add single-page unsplash downloader and untrack state ([dd8fc72](https://github.com/davidsneighbour/dotfiles/commit/dd8fc7280f56280b0cf7666ed8b2248889abdf9c))

### Fix

* **clockify:** exit form --restart immediately instead of blocking ([202f401](https://github.com/davidsneighbour/dotfiles/commit/202f401ea527965c2049a50cfca845c07c10dafc))

### Refactor

* **msgvault:** drop script-level lock, daemon serializes now ([6b2e211](https://github.com/davidsneighbour/dotfiles/commit/6b2e211941b4c2c0932940ffe93a6fa2f8b96e3e))
* **msgvault:** move bashrc/helpers/msgvault to tools/msgvault ([32673a9](https://github.com/davidsneighbour/dotfiles/commit/32673a9267a57815dd05a88ac57036722f32c6f1))
* **msgvault:** retire dead rsync backup path, track backup duration ([2feff4f](https://github.com/davidsneighbour/dotfiles/commit/2feff4f1ecbb9f2370a0bee6101e208713734710))

### Chore

* cleanup launchers ([5eb8b47](https://github.com/davidsneighbour/dotfiles/commit/5eb8b4788a16aad7f027d7858290d7519ef115d6))

## [2.13.0](https://github.com/davidsneighbour/dotfiles/compare/v2.12.0...v2.13.0) (2026-09-16)

### Feat

* **clockify:** add a --restart flag to the local form server ([4c3dca3](https://github.com/davidsneighbour/dotfiles/commit/4c3dca3a7f1147669a1dffb5c4ef58f43ac97b36)), closes [#578](https://github.com/davidsneighbour/dotfiles/issues/578)
* **clockify:** add quick-fill start date links to the local form ([1605c6e](https://github.com/davidsneighbour/dotfiles/commit/1605c6e04d169f0bede8c70501451f0d16a12a9b)), closes [#579](https://github.com/davidsneighbour/dotfiles/issues/579)
* **clockify:** check the running timer eagerly when the form server starts ([f40db3a](https://github.com/davidsneighbour/dotfiles/commit/f40db3a7e1e04013609c6a9faca927ce51a67e52))
* **clockify:** rebuild local form with shadcn/ui and a Dracula dark theme ([cb9ecdf](https://github.com/davidsneighbour/dotfiles/commit/cb9ecdfc7c3f40933aba0ead636133d500a3e61a)), closes [#576](https://github.com/davidsneighbour/dotfiles/issues/576)
* **clockify:** tag entries opened or closed via the form with via:form ([ff7c1dc](https://github.com/davidsneighbour/dotfiles/commit/ff7c1dc6ffb4c82660c908181e625c291ca0804d))

### Fix

* **clockify:** add a close button to the local form ([66bad1a](https://github.com/davidsneighbour/dotfiles/commit/66bad1a96695b3f0362a92736ff092330cc01247)), closes [#575](https://github.com/davidsneighbour/dotfiles/issues/575)
* **clockify:** escape inline JSON in the local form page ([60af727](https://github.com/davidsneighbour/dotfiles/commit/60af727f758f575b980ce963cc3fa2b21fab995a))
* **clockify:** lay out start and end date fields 50/50 in the local form ([8f8f953](https://github.com/davidsneighbour/dotfiles/commit/8f8f95372ee755ef93f5b03e84728e37aab53cf0)), closes [#577](https://github.com/davidsneighbour/dotfiles/issues/577)
* remove stray scratch file ([b3daae1](https://github.com/davidsneighbour/dotfiles/commit/b3daae1e5476632447e4ccbebe4fc0286d68df2a))
* **rofi:** share one theme between the power menu and other rofi surfaces ([1047b29](https://github.com/davidsneighbour/dotfiles/commit/1047b295efe7bc6600c9d32f3e6284e366b516a5)), references [window/#mainbox](https://github.com/davidsneighbour/dotfiles/issues/mainbox) [#header](https://github.com/davidsneighbour/dotfiles/issues/header)

### Build

* **vscode:** update workspace colour-set ([90b9430](https://github.com/davidsneighbour/dotfiles/commit/90b9430ead1c71f5eaf7ce50dbcc66bf2c8ab03f))

### Chore

* **clockify:** remove PLAN.md handoff doc ([e2ec57d](https://github.com/davidsneighbour/dotfiles/commit/e2ec57d5a8bbe82564ce5e55894b4599d5dcd647))

## [2.12.0](https://github.com/davidsneighbour/dotfiles/compare/v2.11.1...v2.12.0) (2026-09-15)

### Feat

* **applications:** add Hermes desktop launcher ([16db422](https://github.com/davidsneighbour/dotfiles/commit/16db422c19b46cfed7d023ff71d614b26748cf85))
* **clockify:** add workstation tracking integration ([7c99a64](https://github.com/davidsneighbour/dotfiles/commit/7c99a64c5ac55fdedd8689dd17865852018b00d3))

### Fix

* **clockify:** reset nudge counter on status cache clear ([e9f00e1](https://github.com/davidsneighbour/dotfiles/commit/e9f00e171dde58a3cbedd91d6ece281e1659c15d))
* **clockify:** show explicit saved state and force-close the form window ([fb3ca4c](https://github.com/davidsneighbour/dotfiles/commit/fb3ca4c19362e4733cd249ddd6e510b8a779ac29))

### Docs

* **clockify:** mention nudge counter reset on form submit ([0d60043](https://github.com/davidsneighbour/dotfiles/commit/0d6004310654e6dda9b18ee8d30b9c3ca1c00c3b))
* **fonts:** add font comparison specimen pages ([e48e4a0](https://github.com/davidsneighbour/dotfiles/commit/e48e4a09eb82394d314630496132d27e26f9853a))

### Chore

* **codex:** add MCP Docs and Netlify MCP servers ([a291fbf](https://github.com/davidsneighbour/dotfiles/commit/a291fbf681805d60ef351531a776c9cb5de4cc0a))
* **thunar:** normalize accelerator map header casing ([c2c8c99](https://github.com/davidsneighbour/dotfiles/commit/c2c8c99f9403b8fb22e92248884e7fe6d9ea3a47))

## [2.11.1](https://github.com/davidsneighbour/dotfiles/compare/v2.11.0...v2.11.1) (2026-09-12)

### Fix

* **fonts:** move session fonts into session directory ([4a2f22f](https://github.com/davidsneighbour/dotfiles/commit/4a2f22f6f9bb56fa60fcb8d2504ae59067200e26))
* **rofi:** switch rofi font to Monaspace ([7548fe3](https://github.com/davidsneighbour/dotfiles/commit/7548fe3282fb55a9806c1f8a6a87a4323629a59b))

## [2.11.0](https://github.com/davidsneighbour/dotfiles/compare/v2.10.0...v2.11.0) (2026-09-12)

### Feat

* add font system ([0d1e8bd](https://github.com/davidsneighbour/dotfiles/commit/0d1e8bdfb2b9614896392f8566de10a6feac037f))
* add launchers to session setup and set up launchers splitting ([47e23fb](https://github.com/davidsneighbour/dotfiles/commit/47e23fb354586faf52e03659fc2cf594351bea6e))
* **thunar:** add config to sessions setup ([a29d890](https://github.com/davidsneighbour/dotfiles/commit/a29d890517104450a0f373263f630d19ebf53c23))

### Fix

* **barrier:** move barrier configuration into session setup ([a9e82ce](https://github.com/davidsneighbour/dotfiles/commit/a9e82cee4e161bfabcaf4577c0b7879d5eeb6bd3))
* **thunar:** capitalise Thunar in accelerator map header comment ([212f0a5](https://github.com/davidsneighbour/dotfiles/commit/212f0a5b1fdf23c80c29382dcdf0a4ede696ecc9))

### Docs

* **fix:** update font instructions ([e503984](https://github.com/davidsneighbour/dotfiles/commit/e50398417ea52a1e8b0e4f7442598da8e15d6003))

### Build

* **vscode:** add mcp configuration for codex ([62c65f7](https://github.com/davidsneighbour/dotfiles/commit/62c65f744e5b425c3e9e6adb92aa30035e974d95))

### Chore

* **repository-updates:** drop stale Wonderland GitLab repos ([68d9f47](https://github.com/davidsneighbour/dotfiles/commit/68d9f47866e163fb2b1f2bfe3c1bb22a15de94c9))

## [2.10.0](https://github.com/davidsneighbour/dotfiles/compare/v2.9.0...v2.10.0) (2026-09-09)

### Feat


### Fix

* **filemanager:** stop i3_cmd warnings leaking into captured con ids ([71c5169](https://github.com/davidsneighbour/dotfiles/commit/71c5169e887650614172476df39d6b965cc3c877))

### Docs

* **ai:** restructure agent instructions and fix markdownlint repo-wide ([9e21cc5](https://github.com/davidsneighbour/dotfiles/commit/9e21cc5526b73007ae6e4ace00a332fd591a9871))

### Chore

* update unsplash plus collection data ([88f432c](https://github.com/davidsneighbour/dotfiles/commit/88f432cd50fa972459106fc99a949424d73ef78e))

## [2.9.0](https://github.com/davidsneighbour/dotfiles/compare/v2.8.0...v2.9.0) (2026-09-09)

### Feat

* **bash:** add wrapper to change background color in ssh command ([83c8356](https://github.com/davidsneighbour/dotfiles/commit/83c83564657f2e70975ae3fe8da0dd31749fb532))
* **dotbot:** add Node updater to host profiles ([f8d5848](https://github.com/davidsneighbour/dotfiles/commit/f8d58482959ae8b4b4a946072760a5bc70364513))
* **dotbot:** schedule weekly Node current update ([e4885c9](https://github.com/davidsneighbour/dotfiles/commit/e4885c91e10727ee97e2ec024bf74431dcf5e507))
* **storage:** add gdrive mounts via ocamlfuse ([7c5f2f8](https://github.com/davidsneighbour/dotfiles/commit/7c5f2f8231bf09f08567d1f8ed4230dbbfa9fcc5))
* **terminator:** configuration added ([2e389de](https://github.com/davidsneighbour/dotfiles/commit/2e389deeecff54310cf5c33636b5c16ab6a9dbcc))

### Fix

* **rofi:** update header image ([33adeac](https://github.com/davidsneighbour/dotfiles/commit/33adeac7b7ccd70d1aa01a0298751b4f2735d2b1))
* **storage:** add gdrive mounts to session start ([623addd](https://github.com/davidsneighbour/dotfiles/commit/623adddfa6470c7373e5058d3990fa2209bc5a3a))
* **terminator:** add dotbot mount ([f5312fe](https://github.com/davidsneighbour/dotfiles/commit/f5312fe32beea8be86c3631ff4415c53b0c8832d))

### Build

* **vscode:** update workspace configuration ([954ec4c](https://github.com/davidsneighbour/dotfiles/commit/954ec4cbeaf983394ccf6e3ae680b507ac46151e))

## [2.8.0](https://github.com/davidsneighbour/dotfiles/compare/v2.7.1...v2.8.0) (2026-09-09)

### Feat

* add argon one config ([f7cee1b](https://github.com/davidsneighbour/dotfiles/commit/f7cee1b014bd83a310c1c983c5e92f3cd330db78))
* **git:** symlink gh CLI config via dotbot ([d552cac](https://github.com/davidsneighbour/dotfiles/commit/d552cac46a2654a5b7107d0337c96af648bf138a))
* **rofi:** unify rounded header-image design across rofi surfaces ([3d70277](https://github.com/davidsneighbour/dotfiles/commit/3d70277d65bba80e0d721d9baedf3bd1b7a52574))

### Fix

* add check for requirements and fix README.md in argon one config ([9c676ac](https://github.com/davidsneighbour/dotfiles/commit/9c676ac50a6124149b24f644cc61f82bb8a418af))
* generate skill dotbot config in cache ([f1c0206](https://github.com/davidsneighbour/dotfiles/commit/f1c0206ba9ab879d089ad4c3fddcde4331980e11))

### Build

* **deps:** update dependencies ([e18cf11](https://github.com/davidsneighbour/dotfiles/commit/e18cf112c2ef7c7b45395ab8bb5e8fa2048d6412))
* **vscode:** remove eslint extensions from recommendations ([2fa8a77](https://github.com/davidsneighbour/dotfiles/commit/2fa8a77a54a6783e3212dc1a62504234dbd9ca94))

## [2.7.1](https://github.com/davidsneighbour/dotfiles/compare/v2.7.0...v2.7.1) (2026-09-05)

### Fix


## [2.7.0](https://github.com/davidsneighbour/dotfiles/compare/v2.6.0...v2.7.0) (2026-09-04)

### Feat


## [2.6.0](https://github.com/davidsneighbour/dotfiles/compare/v2.5.1...v2.6.0) (2026-09-04)

### Feat


### Fix


### Refactor

* comments in rules.conf ([108e9af](https://github.com/davidsneighbour/dotfiles/commit/108e9af3dbea0987023b4c9d9297b4fbb1f6d84c))

### Chore

* resize window-inspector floating window to 700x540 ([5ed3cb5](https://github.com/davidsneighbour/dotfiles/commit/5ed3cb5cf18baf77be65887feb7a548a868fac01))

## [2.5.1](https://github.com/davidsneighbour/dotfiles/compare/v2.5.0...v2.5.1) (2026-09-04)

### Build

* **fix:** update release configuration ([7feabdf](https://github.com/davidsneighbour/dotfiles/commit/7feabdf236eb4549a01f9ea12398839e0f6ef267))

## [2.5.0](https://github.com/davidsneighbour/dotfiles/compare/v2.4.1...v2.5.0) (2026-09-04)

### Feat

* **session:** support project workspace icons ([4b47305](https://github.com/davidsneighbour/dotfiles/commit/4b473057dd55dde3a2193425e5bb190c844b7a09))

### Instructions


### Chore

* remove protected submodule ([50820ef](https://github.com/davidsneighbour/dotfiles/commit/50820effad7c2fb62dbc8bef3e308305c4c7fdcd))

## [2.4.1](https://github.com/davidsneighbour/dotfiles/compare/v2.4.0...v2.4.1) (2026-09-04)

### Config


## [2.4.0](https://github.com/davidsneighbour/dotfiles/compare/v2.3.1...v2.4.0) (2026-09-04)

### Feat

* **session:** use icon workspace labels ([4ba73ec](https://github.com/davidsneighbour/dotfiles/commit/4ba73ecdfa182772d535806612e9826e1879b7f6))

### Fix

* remove dnbhq skills directory from skillz ([17dcd48](https://github.com/davidsneighbour/dotfiles/commit/17dcd48cd05bf0f496cae6239dc548572b1a6b24))
* remove vale configuration ([041eced](https://github.com/davidsneighbour/dotfiles/commit/041ecedf0d2f7aeebe88fd449c6b01d4db0998f0))

### Build

* **deps-dev:** bump cspell from 10.0.1 to 10.1.1 ([#568](https://github.com/davidsneighbour/dotfiles/issues/568)) ([247d1ca](https://github.com/davidsneighbour/dotfiles/commit/247d1cabd9dc590c061d29dac546df3c50ce3e08))
* **deps-dev:** bump npm-check-updates from 23.0.2 to 23.1.0 ([#569](https://github.com/davidsneighbour/dotfiles/issues/569)) ([e13fc8e](https://github.com/davidsneighbour/dotfiles/commit/e13fc8e556ecc401abae0e9cd5b58f234f4d966f))

## [2.3.1](https://github.com/davidsneighbour/dotfiles/compare/v2.3.0...v2.3.1) (2026-09-02)

### Fix

* remove actions helper and its config ([1ac1505](https://github.com/davidsneighbour/dotfiles/commit/1ac150552539aa18ae37666bcc14012dfb67d36a))
* remove bashrc/helpers/theme wallpaper scripts ([1c0cee8](https://github.com/davidsneighbour/dotfiles/commit/1c0cee89fb9438b40f02a028375e2116fcf7da24))
* remove color-steps theme script ([ad542b1](https://github.com/davidsneighbour/dotfiles/commit/ad542b103790e69d089db327072e78e142202e5a))
* remove package helper and config ([0620cf0](https://github.com/davidsneighbour/dotfiles/commit/0620cf0555bfb67cd2dc0658093290378a7d045c))
* remove tabdump extension into separate repo ([58550de](https://github.com/davidsneighbour/dotfiles/commit/58550deba2c47afbf4f8528241cb87d8bd11d36a))
* remove unused dnb-dotfiles-tools VS Code extension ([7eb0f51](https://github.com/davidsneighbour/dotfiles/commit/7eb0f51b818cb1b19a84140b960ee43c3ac17d2b))
* remove unused nanny setup ([ea140fa](https://github.com/davidsneighbour/dotfiles/commit/ea140fa736ed8964d71108b5b0bdfcad9e5daa04))
* start barrier server only once at the session start ([4b6e696](https://github.com/davidsneighbour/dotfiles/commit/4b6e696fd546f87443179cacb000c9b764a1028e))
* **theme:** background image ([662a56f](https://github.com/davidsneighbour/dotfiles/commit/662a56ffff005dcc0a1b14d55655b69d53be8a6e))

### Refactor

* **autostart:** remove XDG autostart pool and its actions.sh commands ([7aef239](https://github.com/davidsneighbour/dotfiles/commit/7aef2391071cae99630a3d183002474796a03d5b))
* **devilspie2:** remove Devilspie2 setup ([3f2652e](https://github.com/davidsneighbour/dotfiles/commit/3f2652e990a0e859432e61d470e0be73b296c6a6))

### Build

* **deps:** update dependencies ([917983d](https://github.com/davidsneighbour/dotfiles/commit/917983d51f4039f1b392ed3cf996014cc4b8e91a))

## [2.3.0](https://github.com/davidsneighbour/dotfiles/compare/v2.2.1...v2.3.0) (2026-09-02)

### Feat

* **containers:** add changedetection.io container ([4211358](https://github.com/davidsneighbour/dotfiles/commit/42113585a8021659d94550ca14373786ae7fc55c))

### Fix


## [2.2.1](https://github.com/davidsneighbour/dotfiles/compare/v2.2.0...v2.2.1) (2026-09-01)

### Fix


## [2.2.0](https://github.com/davidsneighbour/dotfiles/compare/v2.1.0...v2.2.0) (2026-09-01)

### Feat

* **session:** add VS Code workspace picker keybinding and set wallpaper on start ([7b08d77](https://github.com/davidsneighbour/dotfiles/commit/7b08d7743e61979a14ffca267f172ff49b974c0d))

### Fix

* add bin directory to path ([3abf4ea](https://github.com/davidsneighbour/dotfiles/commit/3abf4ea4591d09b4f30f2577aa9120efe21cdc89))

### Docs

* **ai:** update instructions to create completion file for any particle in _functions ([f0bbc11](https://github.com/davidsneighbour/dotfiles/commit/f0bbc11c4664f3237cf7c26168927a761a213aca))

### Chore

* remove savefiles ([4321f02](https://github.com/davidsneighbour/dotfiles/commit/4321f02c465946de6881650984cbb7b2f134a0d5))

## [2.1.0](https://github.com/davidsneighbour/dotfiles/compare/v2.0.0...v2.1.0) (2026-09-01)

### Feat


### Fix

* **launchers:** register Chrome as a handler for about: and unknown scheme links ([da8f7a4](https://github.com/davidsneighbour/dotfiles/commit/da8f7a4985a68b6294d4de228d92048c30dbc944))
* **rofi:** adapt power menu image to 2:1 aspect ratio ([43e8d07](https://github.com/davidsneighbour/dotfiles/commit/43e8d0766422c751f25356ef7075fd67b0012109))
* **rofi:** remove obsolete theme image ([6107667](https://github.com/davidsneighbour/dotfiles/commit/6107667872074e684bab2458a5a97b61968ddc78))

### Docs

* **ai:** add CLAUDE.md pointing to AGENTS.md ([f7afe43](https://github.com/davidsneighbour/dotfiles/commit/f7afe433a5f82e574beffef05b28acd7fab450bd))
* silence markdownlint title-case-style on the MIT License heading ([182f8d4](https://github.com/davidsneighbour/dotfiles/commit/182f8d487fde688c859c2dcf3ece5cd0c80aa29c))

### Style


### Chore


## [2.0.0](https://github.com/davidsneighbour/dotfiles/compare/v1.0.0...v2.0.0) (2026-08-31)

### Feat


### Fix


### Docs

* **fix:** update repo theme image ([2c5d213](https://github.com/davidsneighbour/dotfiles/commit/2c5d21370152493a6a4d8b7c7bbba388bf69d5d7))

## Older releases

Releases before 2.0.0 (versions 2024.x, 2025.x, and 3000.x to 3004.x) were removed from this file. The full history is in [CHANGELOG.md at commit 6fe676e](https://github.com/davidsneighbour/dotfiles/blob/6fe676e1822d/CHANGELOG.md).
