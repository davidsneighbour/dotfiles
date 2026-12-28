# Bashrc/installs documentation

This folder contains installation scripts for a Linux Mint/Ubuntu-style workstation, run directly (e.g. `bash configs/installs/10-system.sh`). Most support `--help`, `--verbose` (traces each command via `set -x`), and `--dry-run` (prints the steps it would take without changing anything); scripts that don't are noted below. Many require `sudo` and network access.

## `10-system.sh`

Adds LibreOffice, Papirus, and OpenShot PPAs, then runs `apt update`, `apt upgrade`, `apt dist-upgrade`, `apt autoremove`, `apt clean`, installs the base workstation package set, installs the `vale` snap, and copies the `git-extras` Bash completion into this repo.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: Ubuntu-compatible `apt`, `add-apt-repository`, `sudo`, and network access.

## `20-brew.sh`

Installs Homebrew/Linuxbrew non-interactively, then installs `dotbot` (required before running `dotfiles`).

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: Bash, network access, and Homebrew's documented prerequisites.

## `20-cargo.sh`

Installs Rust/Cargo by downloading `https://sh.rustup.rs` to a temp file and
running it explicitly via `bashrc/helpers/fetch-and-run.sh`, instead of
piping curl directly into a shell. Rustup does not publish a checksum for
this installer, so no `--sha256` is passed.

Options: forwards all arguments to `fetch-and-run.sh` (`--verbose`, `--dry-run`, `--help`, `--sha256`, `--interpreter`).

Requirements: Bash, network access, and the Rust installer prerequisites.

## `50-argos.sh`

Installs the [Argos](https://github.com/p-e-w/argos) GNOME Shell extension, which shows the [Argos plugins](../workspace/argos/README.md) in the top bar. It clones the repository into `~/.local/share/argos`, checks out a pinned, reviewed commit, links the extension into `~/.local/share/gnome-shell/extensions/`, and enables it. On Wayland, GNOME Shell finds the extension only after the next login; the script then prints the enable command to run. Run the script again to move to a new pinned commit.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: `git`, `gnome-extensions`, GNOME Shell 45 to 51, and network access.

## `50-chrome.sh`

Downloads the latest Google Chrome stable `.deb` to a temp file and installs it with `dpkg`.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: `wget`, `dpkg`, `apt`, `sudo`, and network access.

## `50-github.sh`

Configures the GitHub CLI apt repository and installs `gh`.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: `wget`, `gpg`, `dpkg`, `apt`, `sudo`, and network access.

## `50-gnome-extensions.sh`

Installs and enables the GNOME Shell extensions in [`configs/workspace/gnome-extensions/extensions.txt`](../workspace/gnome-extensions/extensions.txt). The list has one extension UUID per line; a `#` starts a comment. To add an extension, copy its UUID from its page on extensions.gnome.org (or from `gnome-extensions list`) into the list, then run the script again.

For each extension, the script asks extensions.gnome.org for the release for the running GNOME Shell version, downloads it, and installs it with `gnome-extensions install`. It does not change extensions that are already installed, unless you use `--update`. It continues after a failed extension and exits with a non-zero code at the end. On Wayland, GNOME Shell finds a new extension only after the next login; the script then prints the enable command to run. Argos is not in the list, because `50-argos.sh` installs it at a pinned commit.

Options: `--list PATH`, `--update`, `--dry-run`, `--verbose`, `--quiet`, `--help`.

Requirements: `curl`, `jq`, `gnome-extensions`, `gnome-shell`, and network access.

## `50-gradia.sh`

Installs [Gradia](../workspace/gradia/README.md) from Flathub for the desktop user, installing Flatpak through APT first if needed. Registers Ctrl+Print in GNOME. Run again safely to restore the shortcut.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: Ubuntu-compatible APT, `sudo` (if Flatpak is missing), network access, Python 3, and a GNOME session.

## `50-obsidian.sh`

Downloads the latest Obsidian `.deb` from GitHub releases and optionally installs it with `dpkg`.

Options:

* `--download-dir=PATH` — directory for the downloaded `.deb`; defaults to the script's `DOWNLOAD_DIR`.
* `--no-install` — download only; do not run `dpkg`.
* `--keep` — keep the downloaded file after successful install.
* `-v` — verbose output.
* `-vv` — more verbose output.
* `-q` — quiet output.
* `--help` — show help.

Requirements: Bash, `curl`, `dpkg` for installation, optional `jq` for release JSON parsing, and optional `GITHUB_TOKEN` for authenticated GitHub API requests.

## `50-ollama.sh`

Installs Ollama by downloading `https://ollama.com/install.sh` to a temp
file and running it explicitly via `bashrc/helpers/fetch-and-run.sh`,
instead of piping curl directly into a shell. Ollama does not publish a
checksum for this installer, so no `--sha256` is passed.

Options: forwards all arguments to `fetch-and-run.sh` (`--verbose`, `--dry-run`, `--help`, `--sha256`, `--interpreter`).

Requirements: Bash, network access, and Ollama installer prerequisites.

## `50-signal.sh`

Adds the Signal Desktop apt key/repository and installs Signal Desktop.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: `wget`, `gpg`, `apt`, `sudo`, and network access.

## `50-sublime.sh`

Adds the Sublime HQ apt repository and installs Sublime Text and Sublime Merge.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: `wget`, `apt-get`, `sudo`, and network access.

## `50.gum.sh`

Adds Charm's apt repository key and installs `gum`.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: `curl`, `gpg`, `apt`, `sudo`, and network access.

## `50-zoxide.sh`

Installs zoxide by downloading `https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh` to a temp
file and running it explicitly via `bashrc/helpers/fetch-and-run.sh`,
instead of piping curl directly into a shell. zoxide does not publish a
checksum for this installer, so no `--sha256` is passed.

Options: forwards all arguments to `fetch-and-run.sh` (`--verbose`, `--dry-run`, `--help`, `--sha256`, `--interpreter`).

Requirements: Bash, `curl`, and network access.

## `90-brew-packages.sh`

Taps `dart-lang/dart` and installs the shared Homebrew CLI tool set.

Options: `--verbose`, `--dry-run`, `--help`.

Requirements: Homebrew/Linuxbrew (`brew`) and network access.
