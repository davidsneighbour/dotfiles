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

See [SETUP.md](docs/setup.md) for details.

## Protected configuration

Private configuration is kept in an external repository at `./protected`.
Clone it after cloning this repository:

```bash
git clone git@github.com:davidsneighbour/dotfiles-protected.git ./protected
```

The `protected/` directory is ignored by this repository and is not managed as
a submodule.

See [environment variables and recovery](docs/environment-variables.md) for Varlock, agent access to `.env.schema` files, and restoring secrets on another workstation.

## Desktop session

See [SESSION.md](SESSION.md) for the authoritative reference on how the
i3/Polybar/Rofi desktop session is assembled and started.

## LICENSE

As far as components of this project are licensable this is done so under the MIT License - see the [LICENSE](LICENSE.md) file for details. Again… use at your own risk.

## Session colour scheme

The i3 session maintains the dark preference, with isolated compatibility settings for Enpass. See [the colour-scheme guide](configs/session/colour-scheme/README.md) for usage and future app overrides.

## Central configuration

See [the configuration foundation](schema/README.md) for the canonical file, schema, CLI, and ownership rules.

## Bash command completion

See [help-driven completion](bashrc/partials/_completions/README.md) for the mandatory CLI help format, command registration, caching, and refresh instructions.

## Accounting receipts

[Send to accounting](tools/accounting/README.md) copies local files from Thunar, Nautilus, or the CLI into the current accounting month and reports the destination through dunst.
