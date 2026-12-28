<!-- BEGIN GENERATED HOST SPECS -->

# 🖥️ Mossdeep

## Overview

Mac Studio Mac17,14 running nix-darwin.

## Specs

| Component | Details                     |
| --------- | --------------------------- |
| Platform  | nix-darwin                  |
| Model     | Mac Studio Mac17,14         |
| CPU       | Apple M5 Max — 18 cores     |
| Memory    | 36 GB                       |
| Storage   | APPLE SSD AP0512Z — 465 GiB |
| Graphics  | Apple M5 Max — 32 cores     |
| Display   | BenQ RD280UG — 3840 x 2560  |
| Firmware  | 20457.1.29                  |

<!-- END GENERATED HOST SPECS -->

All OpenCode clients, including Mossdeep itself, use Tailscale Serve for the OpenAI-compatible API. After a fresh Tailscale enrollment, run this once on Mossdeep to persist the tailnet-only proxy.

```sh
sudo tailscale serve --bg --http=8080 --set-path=/v1 http://127.0.0.1:8080/v1
```

## Networking

Mossdeep uses `10.254.1.15` on WireGuard and shares `~/Sync` through Syncthing. SOPS supplies both service identities.

## Monitoring

Homebrew runs node_exporter as Aly’s login service. Mauville scrapes it every 15 seconds over Hoenn WireGuard. Use the default Darwin collectors and limit filesystem metrics to the APFS Data volume.

On a new installation, configure the listener before starting the service.

```sh
cat > /opt/homebrew/etc/node_exporter.args <<'ARGS'
--web.listen-address=10.254.1.15:9100
--collector.filesystem.mount-points-include=^/System/Volumes/Data$
ARGS
/opt/homebrew/bin/brew services start node_exporter
```

Verify with `curl -fsS http://10.254.1.15:9100/metrics` from Mauville. If requests connect but time out after an upgrade, check the macOS firewall entry for the new node_exporter binary.
