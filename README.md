# The dot-files of @davidsneighbour

![The Dotfiles of @davidsneighbour](.github/images/header.jpg)

* [Introduction](#introduction)
* [Setup and update](#setup-and-update)
* [Protected configuration](#protected-configuration)
* [Desktop session](#desktop-session)
* [LICENSE](#license)
* [Session colour scheme](#session-colour-scheme)
* [Central configuration](#central-configuration)
* [Bash command completion](#bash-command-completion)

> [!CAUTION]
> While this repo is public and licensed under MIT you probably do NOT want to just clone it and use it as a template for your own project. Feel free to look around and take inspiration as I did with plenty of dotfile repository before me. This is my personal setup and it works for me. If you have questions or suggestions (or find me adding my own private keys to this repo) feel free to contact me or peruse the issues section.

## Introduction

See the preceding note. If you are still here, then you are interested in how I optimise my daily work with my system and these files are the result of that. I abide by a list of rules and principles to make my life easier:

* I use [GNU Bash](https://www.gnu.org/software/bash/) (on my system v5.2+). I use it because it's a widely used shell and it's the default shell on my system. I use it because all my linting tools and subscripts are written or configured for bash.
* If the capability is available within Bash itself, I use *that* feature.
* Speed is subjective. 1 second is not slow. 5 seconds is not slow. I don't optimise my scripts to save nanoseconds and enjoy the time spent waiting for my scripts to finish.
* Documentation for the features lives in the scripts themselves.

## Setup and update

Follow [the first steps](FIRST-STEPS.md) to set up a new workstation and to update an existing one. For the Raspberry Pis, follow the [device-specific maintenance guides](configs/devices/raspberry-pi.md) instead.

## Protected configuration

Private configuration is kept in the Cryptomator vault `protected`. `./protected` is a Git-ignored link to its decrypted mount. The vault is backed up to the Storage drive, Google Drive, and Dropbox; see [storage](configs/workspace/storage/README.md#cryptomator-vault). To restore it on a new workstation, follow [the first steps](FIRST-STEPS.md#4-private-data).

See [environment variables and recovery](docs/environment-variables.md) for Varlock, agent access to `.env.schema` files, and restoring secrets on another workstation.

## Desktop session

The workstation uses GNOME on Wayland. See [GNOME keyboard shortcuts](.agents/references/gnome-keybindings.md) for the workspace and browser pickers.

See the [machine inventory and legacy policy](configs/devices/README.md#machine-inventory) for the current computers, operating system constraints, and retired installation policy.

Use [`/unsplash-wallpaper URL`](.agents/skills/unsplash-wallpaper/SKILL.md) to replace the [desktop wallpaper](configs/workspace/wallpaper/README.md) and apply it to GNOME. Git ignores the wallpaper.

## LICENSE

As far as components of this project are licensable this is done so under the MIT License - see the [LICENSE](LICENSE.md) file for details. Again… use at your own risk.

## Session colour scheme

The `session-colour-scheme` helper can apply a dark preference or launch an app with isolated settings.

## Central configuration

See [the configuration foundation](docs/dotfiles-configuration.md) for the canonical file, schema, CLI, and ownership rules.

## Bash command completion

See [help-driven completion](bashrc/partials/_completions/README.md) for the mandatory CLI help format, command registration, caching, and refresh instructions.

## Accounting receipts

[Send to accounting](tools/accounting/README.md) copies local files from Thunar, Nautilus, or the CLI into the current accounting month and reports the destination through desktop notifications.
