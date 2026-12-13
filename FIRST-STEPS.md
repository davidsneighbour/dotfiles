# First steps on a new workstation

This list records the setup used on anansi during the Ubuntu and Wayland migration. Add manual steps and corrections as the setup progresses.

The previous Patrick profile is now at `/home/patrick/backup`. Its former location was `/home/patrick.pre-wayland`.

1. Install Ubuntu, create the user account, and make the dotfiles repository available. Keep the previous home directory and private data available for recovery.
2. Restore the private dotfiles repository to `protected/` and check that its required files are available. It contains private configuration and keys.
3. `sudo apt update && sudo apt upgrade && sudo apt autoremove`
4. `sudo apt install curl gnupg gimp inkscape net-tools build-essential eza deskflow rofi git gnome-shell-extension-prefs  gnome-shell-extension-manager gnome-tweaks`
5. install Google Chrome (via google.com/chrome), ChatGPT (via chatgpt.com/download), Claude (via claude.com/download), Enpass via enpass.com/download - if required, run `sudo apt install -f` to fix things
6. re-run update && upgrade && autoremove
7. `sudo apt modernize-sources`
8. run all four and login/configure once
9. Install Homebrew `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
10. Add the Sass and Dart taps, trust the required formulae, and install the tools.

   ```bash
   brew tap sass/sass
   brew tap dart-lang/dart
   brew trust --formula sass/sass/sass dart-lang/dart/dart
   brew install gh
   brew install bat biome dotbot fzf git-delta glow gmailctl gum llmfit lychee osv-scanner sass/sass/sass shellcheck snitch typos-cli vale msgvault yamllint zizmor
   ```

 1. Install nvm and Node.js, and make Node and npm available in the terminal. Anansi uses Node 26.
    `curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.42.0/install.sh | bash`
 2. Run `bashrc/helpers/dotfiles` from the repository. The current configuration runs the main, protected, and AI profiles in that order. It can replace existing files and directories. The AI profile also restores and links tracked third-party skills.
 3. Run `bashrc/helpers/skillz` to link skills from the local skillwerk repository for Claude, Codex, and other agents.
 4. Install the Codex CLI for the active Node version with `npm install -g @openai/codex@latest`. Check it with `codex --version`.
 5. `vale sync`
 6. Install Docker Engine from Docker's apt repository. See [Install using the apt repository](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository) and [Linux post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/). Ubuntu 26.10 is supported; the repository suite is `stonking`.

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

 7. Install Dropbox `sudo apt install nautilus-dropbox`.
 8. Install Sublime Text and Merge

    ```bash
    wget -qO - https://download.sublimetext.com/sublimehq-pub.gpg | sudo tee /etc/apt/keyrings/sublimehq-pub.asc > /dev/null
    echo -e 'Types: deb\nURIs: https://download.sublimetext.com/\nSuites: apt/stable/\nSigned-By: /etc/apt/keyrings/sublimehq-pub.asc' | sudo tee /etc/apt/sources.list.d/sublime-text.sources
    sudo apt update && sudo apt install sublime-text sublime-merge
    ```

 9. setup storage drive via fstab
 10. install Obsidian (via *.deb file [https://obsidian.md/download](https://obsidian.md/download))
 11. `https://github.com/astrada/google-drive-ocamlfuse` - `sudo add-apt-repository ppa:alessandro-strada/ppa && sudo apt update && sudo apt install google-drive-ocamlfuse`
 12. Install `tailscale`: `curl -fsSL https://tailscale.com/install.sh | sh`.

See [TODO.md](TODO.md) for work still to review. The todo file is local and ignored by Git.

## Manual notes

### Keyboard and mouse sharing

Anansi (`192.168.1.201`) runs Deskflow 1.27.0 as the server on GNOME Wayland. Dionysus (`192.168.1.202`) runs Barrier 2.4.0 as the client on X11. Deskflow uses the Barrier protocol, TLS, and a client screen named `192.168.1.202` to the right of Anansi.

On Dionysus, `~/.config/autostart/Barrier Client Connection.desktop` starts `/usr/bin/barrierc --name 192.168.1.202 192.168.1.201`. The explicit name must match the screen configured in Deskflow.

After replacing Anansi's server certificate, compare its SHA-256 fingerprint directly on Anansi with the fingerprint reported by Barrier before updating Dionysus's `~/.local/share/barrier/SSL/Fingerprints/TrustedServers.txt`. Obtain the local fingerprint with `openssl x509 -in ~/.config/Deskflow/tls/deskflow.pem -noout -fingerprint -sha256`. Barrier stores it as `v2:sha256:` followed by the lowercase fingerprint without colons. Back up the trust file before changing it.

For a connect/disconnect loop, inspect the client logs over SSH with `journalctl --user -b _COMM=barrierc`. On 13 December 2026, the saved server fingerprint was stale, and the client name did not match the server configuration. Updating the trust entry and client name restored the encrypted connection, screen entry, and clipboard updates. Barrier also reported a missing client certificate, but this did not block the connection with the current server settings.

Client authentication was then enabled. Dionysus now has a self-signed RSA 4096-bit certificate and private key in `~/.local/share/barrier/SSL/Barrier.pem`, with file mode `0600` and parent directory mode `0700`. The certificate expires on 13 December 2027. Keep this private file outside Git. On Anansi, `~/.config/Deskflow/tls/trusted-clients` contains the certificate's SHA-256 fingerprint in the same `v2:sha256:` format, and `~/.config/Deskflow/Deskflow.conf` has `checkPeerFingerprints=true`. When renewing the client certificate, verify and update its fingerprint on Anansi before reconnecting. The authenticated client connected over TLS 1.3, and a test connection without a client certificate was rejected.
