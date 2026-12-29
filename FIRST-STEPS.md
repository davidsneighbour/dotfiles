# First steps on a new workstation

Follow these steps in order to set up a new workstation with Ubuntu and GNOME on Wayland. Many steps need tools from an earlier step. The steps were used on anansi with Ubuntu 26.10.

See [TODO.md](TODO.md) for work still to review. The todo file is local and ignored by Git.

## 1. Base system

1. Install Ubuntu and create the user account. Keep the previous home directory and private data available for recovery.
2. Update the system:

   ```bash
   sudo apt update && sudo apt upgrade && sudo apt autoremove
   ```

3. Install the base packages. Homebrew needs `build-essential`, `curl`, and `git`. The Dotbot setup needs `rofi`.

   ```bash
   sudo apt install curl gnupg git build-essential net-tools eza rofi deskflow gimp inkscape gnome-shell-extension-prefs gnome-shell-extension-manager gnome-tweaks
   ```

## 2. Desktop applications

1. Download the `.deb` packages for [Google Chrome](https://www.google.com/chrome/), [Enpass](https://enpass.com/download), [ChatGPT](https://chatgpt.com/download), and [Claude](https://claude.com/download). Install each one with `sudo dpkg -i <file>.deb`. If `dpkg` reports missing dependencies, run `sudo apt install -f`.
2. Start each application once and sign in. Set up Enpass first, because the later sign-in steps need its passwords.
3. These packages add their own apt sources. Update the system again, then convert all apt sources to the new format:

   ```bash
   sudo apt update && sudo apt upgrade && sudo apt autoremove
   sudo apt modernize-sources
   ```

## 3. Repository and Homebrew

1. Clone the dotfiles repository over HTTPS. The repository is public, so no SSH key is necessary. The SSH keys come from the Cryptomator vault in a later step.

   ```bash
   mkdir -p ~/github.com/davidsneighbour
   git clone https://github.com/davidsneighbour/dotfiles.git ~/github.com/davidsneighbour/dotfiles
   cd ~/github.com/davidsneighbour/dotfiles
   ```

   Run the commands in the next steps from this folder.

2. Install Homebrew and load it into the current shell. After the `dotfiles` run, the Bash setup of this repository loads Homebrew in each new shell.

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
   ```

3. Add the Sass and Dart taps, trust the required formulae, and install the tools. The `dotfiles` command needs `dotbot`. Later steps need `gh` and `vale`.

   ```bash
   brew tap sass/sass
   brew tap dart-lang/dart
   brew trust --formula sass/sass/sass dart-lang/dart/dart
   brew install gh zoxide shfmt bat biome dotbot fzf git-delta glow gmailctl gum llmfit lychee osv-scanner sass/sass/sass shellcheck snitch typos-cli vale msgvault yamllint zizmor go-jsonnet
   ```

## 4. Private data

Private configuration, SSH keys, and GPG keys are in the Cryptomator vault `protected`. `protected/` in this repository is a link to its decrypted mount. See [storage](configs/workspace/storage/README.md#cryptomator-vault) for the vault and its backups.

1. Install Cryptomator:

   ```bash
   sudo add-apt-repository ppa:sebastian-stenzel/cryptomator
   sudo apt install cryptomator
   ```

2. Get the newest vault archive `vault-YYYY-MM-DD.tar`: copy it from `/mnt/storage/Backup/Vault/`, or download it from `Backup/Vault` in Google Drive (account `pkollitsch`) or Dropbox in the browser. Unpack it:

   ```bash
   mkdir -p ~/.protected/protected
   tar -xf vault-YYYY-MM-DD.tar -C ~/.protected/protected
   ```

3. In Cryptomator, add the existing vault `~/.protected/protected/vault.cryptomator`, and unlock it with the vault password from Enpass. Use the volume type FUSE. In the vault options, turn on "Unlock vault when starting Cryptomator", and save the password in the system keychain. The vault mounts at `~/.local/share/Cryptomator/mnt/protected`.
4. Link the mount into the repository:

   ```bash
   ln -s ~/.local/share/Cryptomator/mnt/protected protected
   ```

5. Make sure that the files that [`configs/dotbot/config.protected.yaml`](configs/dotbot/config.protected.yaml) links are present, for example `protected/.env`, `protected/.ssh`, and `protected/.npmrc`.

## 5. Node.js

Install nvm and Node.js. The `dotfiles` run in step 7 needs Node.js to restore the agent skills. Anansi uses Node 26.

```bash
PROFILE=/dev/null bash -c 'curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.42.0/install.sh | bash'
export NVM_DIR="${HOME}/.nvm"
. "${NVM_DIR}/nvm.sh"
nvm install 26
```

`PROFILE=/dev/null` stops the installer from changing `~/.bashrc`. The Bash setup of this repository loads nvm.

## 6. Storage

1. Set up the storage drive in `/etc/fstab`.
2. Install [google-drive-ocamlfuse](https://github.com/astrada/google-drive-ocamlfuse). The `dotfiles` run in step 7 turns on a timer that mounts Google Drive with it.

   ```bash
   sudo add-apt-repository ppa:alessandro-strada/ppa
   sudo apt update
   sudo apt install google-drive-ocamlfuse
   ```

   For the mounts and the sign-in, see [the storage notes](configs/workspace/storage/README.md).

## 7. Dotfiles

1. Before the first full run, prepare the AI checkout and its selected sources as described in [AI tooling selection](configs/ai-tooling/README.md). Load Node.js on PATH. Then run the `dotfiles` helper. The current configuration runs the main, protected, and AI profiles in that order. It can replace existing files and directories. The AI profile also restores and links tracked third-party skills.

   ```bash
   bash bashrc/helpers/dotfiles
   ```

2. Open a new terminal. It loads the Bash setup of this repository, and `dotfiles` is now a command. To run one profile only, give its name, for example `dotfiles protected` or `dotfiles ai`. `dotfiles --list` shows a menu of the profiles, and `dotfiles --help` shows all options.
3. Change the repository remote to SSH, and test the SSH key from `protected/`:

   ```bash
   git remote set-url origin git@github.com:davidsneighbour/dotfiles.git
   ssh -T git@github.com
   ```

4. Install the Node.js tools of the repository with `npm install`. Do this after the `dotfiles` run, because the run links `~/.npmrc` from `protected/`.
5. Download the Vale styles with `vale sync`. The `dotfiles` run links the Vale configuration.

## 8. Agent tools

The full Dotbot run uses the [machine profile](configs/ai-tooling/README.md). Before that run, clone `ai-tooling` and skillwerk beside dotfiles, check out the approved AI tooling revision, and run `npm ci` in ai-tooling. Only Anansi currently has an agreed profile.

```bash
git clone git@github.com:davidsneighbour/ai-tooling.git ~/github.com/davidsneighbour/ai-tooling
git clone git@github.com:davidsneighbour/skillwerk.git ~/github.com/davidsneighbour/skillwerk
cd ~/github.com/davidsneighbour/ai-tooling
npm ci
./install.sh --profile "$HOME/.dotfiles/configs/ai-tooling/profiles/anansi.json" --dry-run
./install.sh --profile "$HOME/.dotfiles/configs/ai-tooling/profiles/anansi.json" --yes
```

Check `codex --version`. After changing the nvm runtime, run `codex-update` to restore the committed version. To relink only maintained skills, run `skillz --yes`.

## 9. Docker

Install Docker Engine from Docker's apt repository. See [Install using the apt repository](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository) and [Linux post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/). Ubuntu 26.10 is supported; the repository suite is `stonking`.

```bash
# remove conflicting distribution packages
sudo apt remove $(dpkg --get-selections docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker containerd runc | cut -f1)
sudo apt autoremove

# add Docker's GPG key and repository
sudo apt update
sudo apt install ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt update

# install Docker Engine
sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# use Docker without sudo (the group can already exist)
sudo groupadd docker
sudo usermod -aG docker $USER
newgrp docker
docker run hello-world

# start Docker on boot (on anansi, both services were already enabled)
sudo systemctl enable docker.service
sudo systemctl enable containerd.service
```

Membership in the `docker` group gives root-level access. Log out and in again so that all sessions get the group, not only the `newgrp` shell. If Docker reports `permission denied` for `~/.docker/config.json` after earlier `sudo docker` commands, run `sudo chown "$USER":"$USER" "$HOME/.docker" -R` and `sudo chmod g+rwx "$HOME/.docker" -R`.

Optional: anansi also has Docker Desktop. It was installed from a downloaded package with `sudo dpkg -i ~/Downloads/docker-desktop-amd64.deb`, followed by `sudo apt install -f` to install missing dependencies.

## 10. More services and applications

1. Install Tailscale, then connect the workstation to the private network:

   ```bash
   curl -fsSL https://tailscale.com/install.sh | sh
   sudo tailscale up
   ```

2. Install Dropbox with `sudo apt install nautilus-dropbox`.
3. Install Sublime Text and Sublime Merge with `bash configs/installs/50-sublime.sh`.
4. Install Obsidian with `bash configs/installs/50-obsidian.sh`. The script downloads the latest `.deb` package and installs it.
5. Find a nice wallpaper on [Unsplash](https://unsplash.com/), then run `/unsplash-wallpaper URL centre` in an agent session on the GNOME desktop. Git does not contain the [wallpaper](configs/workspace/wallpaper/README.md), so a new workstation has none.

## Updates

Update the repositories, then run the `dotfiles` helper again:

```bash
cd ~/github.com/davidsneighbour/dotfiles
git pull
dotfiles
```

Run `npm install` again when `package.json` or `package-lock.json` changed.

## Manual notes

### Anansi migration

On anansi, the previous Patrick profile is now at `/home/patrick/backup`. Its former location was `/home/patrick.pre-wayland`.

### Keyboard and mouse sharing

Anansi (`192.168.1.201`) runs Deskflow 1.27.0 as the server on GNOME Wayland. Dionysus (`192.168.1.202`) runs Barrier 2.4.0 as the client on X11. Deskflow uses the Barrier protocol, TLS, and a client screen named `192.168.1.202` to the right of Anansi.

On Dionysus, `~/.config/autostart/Barrier Client Connection.desktop` starts `/usr/bin/barrierc --name 192.168.1.202 192.168.1.201`. The explicit name must match the screen configured in Deskflow.

After replacing Anansi's server certificate, compare its SHA-256 fingerprint directly on Anansi with the fingerprint reported by Barrier before updating Dionysus's `~/.local/share/barrier/SSL/Fingerprints/TrustedServers.txt`. Obtain the local fingerprint with `openssl x509 -in ~/.config/Deskflow/tls/deskflow.pem -noout -fingerprint -sha256`. Barrier stores it as `v2:sha256:` followed by the lowercase fingerprint without colons. Back up the trust file before changing it.

For a connect/disconnect loop, inspect the client logs over SSH with `journalctl --user -b _COMM=barrierc`. On 13 December 2026, the saved server fingerprint was stale, and the client name did not match the server configuration. Updating the trust entry and client name restored the encrypted connection, screen entry, and clipboard updates. Barrier also reported a missing client certificate, but this did not block the connection with the current server settings.

Client authentication was then enabled. Dionysus now has a self-signed RSA 4096-bit certificate and private key in `~/.local/share/barrier/SSL/Barrier.pem`, with file mode `0600` and parent directory mode `0700`. The certificate expires on 13 December 2027. Keep this private file outside Git. On Anansi, `~/.config/Deskflow/tls/trusted-clients` contains the certificate's SHA-256 fingerprint in the same `v2:sha256:` format, and `~/.config/Deskflow/Deskflow.conf` has `checkPeerFingerprints=true`. When renewing the client certificate, verify and update its fingerprint on Anansi before reconnecting. The authenticated client connected over TLS 1.3, and a test connection without a client certificate was rejected.
