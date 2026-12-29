# reMarkable 2

SSH access over Wi-Fi was set up and verified from Anansi on 29 December 2026. The sync and conversion tools are not rebuilt yet; treat the [existing transfer helper](../../bashrc/helpers/remarkable/README.md) as a draft.

| Property | Observed value |
| --- | --- |
| Hardware | reMarkable 2.0 |
| Operating system | 3.30.0.121 |
| Wi-Fi address | `192.168.1.23`, assigned by DHCP |
| USB address | `10.11.99.1` |
| User | `root`, SSH key login |
| Documents | `/home/root/.local/share/remarkable/xochitl/` |
| `rsync` | Installed on the tablet |

## Connect

```bash
ssh remarkable
```

The host `remarkable` uses Wi-Fi, and `remarkable2` uses USB. Both are defined in `~/.ssh/conf.d/davidsneighbour` in the vault. If the tablet does not answer, wake it first.

The Wi-Fi address is `192.168.1.23`. If it changes, find the current address on the tablet under Settings > Help > Copyrights and licenses, and update `Hostname` for the host `remarkable` in `~/.ssh/conf.d/davidsneighbour`.

The address stays fixed only if the router (`http://192.168.1.1`) has a DHCP reservation for it. The reservation was not verified. Read the MAC address for the reservation from the tablet:

```bash
ssh remarkable cat /sys/class/net/wlan0/address
```

## Set up access again

1. Find the current IP address and the SSH password on the tablet: Menu > Settings > Help > Copyrights and licenses, below "GPLv3 Compliance".
2. If port 22 is closed on Wi-Fi, connect USB and run `ssh remarkable2 rm-ssh-over-wlan on`. According to the [reMarkable guide](https://remarkable.guide/guide/access/ssh.html), this setting survives system updates.
3. Install the key with `ssh-copy-id -i ~/.ssh/id_ed25519.pub remarkable`.

## Host key changes

The host key had changed when access was set up, probably because of a system update or reset. If SSH reports a changed key, first compare it with the key that the tablet shows over USB:

```bash
ssh-keyscan -t ed25519 10.11.99.1 | ssh-keygen -lf -
ssh-keyscan -t ed25519 192.168.1.23 | ssh-keygen -lf -
```

If both fingerprints are the same, remove the old key and connect again:

```bash
ssh-keygen -f ~/.local/state/ssh/known_hosts -R 192.168.1.23
```

The `known_hosts` file is [outside the vault](../workspace/storage/README.md#ssh-known-hosts) on purpose.
