# Tailscale network reference

## Purpose and authority

Use this reference for all Tailscale-related networking, remote access, service exposure, scripts, and automation. Assume this topology unless explicitly stated otherwise. The network uses Tailscale mesh networking between workstations, Raspberry Pi systems, and mobile devices.

The architecture and device details below were supplied by the user, with a source update date of 26 October 2026. They are the expected configuration, not a live verification of device availability or network settings. Verify current state when a task depends on it; do not silently replace these defaults with assumptions.

## Tailnet and addressing

Tailnet domain: `trout-tortoise.ts.net`. MagicDNS is enabled. Device hostnames follow `<device>.trout-tortoise.ts.net`.

Agents MUST prefer DNS hostnames over raw IP addresses. Use this priority order:

1. Tailscale hostname, such as `hal2025.trout-tortoise.ts.net`.
2. Tailscale IP.
3. Local LAN IP, as a fallback only.

## Known devices

| Device | Hostname | Role |
| --- | --- | --- |
| Hal2025 | `hal2025.trout-tortoise.ts.net` | Raspberry Pi infrastructure node: Docker services, infrastructure services, and persistent compute. |
| Hal2026 | `hal2026.trout-tortoise.ts.net` | Raspberry Pi infrastructure node: Twenty. |
| Nothing-phone-2 | `phone.trout-tortoise.ts.net` | Mobile device: remote access, service testing, and monitoring. |
| patricks-s20-ultra | `patricks-s20-ultra.trout-tortoise.ts.net` | Mobile device: remote access, administration, and service interaction. |

## Network behaviour

The expected access model is a private, encrypted mesh network. Devices connect directly when possible, with automatic NAT traversal and no required router configuration.

Agents MUST assume devices may be outside the LAN or move between networks. Connectivity must work through Tailscale; do not depend on LAN-only access.

## Access rules

The rules are in the Tailscale admin console. The workstations and both Raspberry Pi hosts have full access. The phone has `tag:phone` and reaches only the web services, without SSH. When you add a service for the phone, add its port to the rules and to their tests.

If the phone is lost, remove it from the machine list in the admin console. This stops its access at once.

The sign-in keys of these devices expire. Sign in again before the date, or the device loses its Tailscale access:

| Device | Key expires |
| --- | --- |
| Phone | 2 March 2027 |
| Dionysus | 1 April 2027 |
| Anansi | 11 June 2027 |

The keys of `hal2025` and `hal2026` do not expire. Keep the expiry on the phone, because it can be lost.

## Mobile access

Mobile devices use the Tailscale application. The setup MUST preserve normal phone functionality while allowing infrastructure service access and remote administration.

On the phone, the Tailscale app uses split tunnelling. An app that is not in its list shows `NXDOMAIN` for `ts.net` addresses. Turn on "Always-on VPN" in Android, so that OwnTracks can send in the background, but do not block connections without VPN.

Use standard SSH over Tailscale unless Tailscale SSH is explicitly confirmed for the task. For workstation-to-Pi access:

```bash
ssh hal2025.trout-tortoise.ts.net
```

For web services, use the HTTPS address that Tailscale Serve publishes, such as `https://hal2025.trout-tortoise.ts.net:3010`. The [OwnTracks phone address](../../configs/devices/hal2025.md#services) is the only HTTP exception.

## Service exposure

Services SHOULD remain private. The preferred model is:

```text
Service -> Docker container on 127.0.0.1 -> Tailscale Serve -> tailnet
```

Unless explicitly requested, agents MUST NOT recommend public port exposure, router port forwarding, or insecure service publication.

## Expected feature state

| Feature | Supplied state | Agent requirement |
| --- | --- | --- |
| Subnet routing | Disabled | Do not assume the entire LAN is accessible through Tailscale. Only nodes running the Tailscale agent are reachable under this topology. |
| Exit nodes | None configured | Mobile internet traffic is not routed through the Tailnet under this configuration. |
| Tailscale Serve | Used on `anansi` for [Immich](../../containers/anansi/immich/README.md#tailnet) (port `3090`) and MeTube (port `3037`), on `hal2025` for its [web services](../../configs/devices/hal2025.md#services), and on `hal2026` for Twenty | Serve is private to the Tailnet. Check `tailscale serve status` before you change it. |
| Tailscale Funnel | Not used | No services are intentionally published to the public internet through Tailscale. |
| Tailscale SSH | Unknown | Assume standard SSH over Tailscale; do not assume Tailscale SSH is enabled. |

## Design principles

Preserve encrypted mesh networking, minimal public exposure, DNS-based access, and mobile-first accessibility. Future infrastructure additions SHOULD integrate into the Tailnet.
