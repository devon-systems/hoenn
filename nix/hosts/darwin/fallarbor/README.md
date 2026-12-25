<!-- BEGIN GENERATED HOST SPECS -->

# 🍃 Fallarbor

## Overview

Mac mini Mac16,10 running nix-darwin.

## Specs

| Component | Details                     |
| --------- | --------------------------- |
| Platform  | nix-darwin                  |
| Model     | Mac mini Mac16,10           |
| CPU       | Apple M4 — 10 cores         |
| Memory    | 16 GB                       |
| Storage   | APPLE SSD AP0256Z — 233 GiB |
| Graphics  | Apple M4 — 10 cores         |
| Display   | 27C1U-D — spdisplays_2160p  |
| Firmware  | 18000.120.36                |

<!-- END GENERATED HOST SPECS -->

## Monitoring

Homebrew runs node_exporter as Aly’s login service. Mauville scrapes it every 15 seconds over Hoenn WireGuard. Use the default Darwin collectors and limit filesystem metrics to the APFS Data volume.

On a new installation, configure the listener before starting the service.

```sh
cat > /opt/homebrew/etc/node_exporter.args <<'ARGS'
--web.listen-address=10.254.1.11:9100
--collector.filesystem.mount-points-include=^/System/Volumes/Data$
ARGS
/opt/homebrew/bin/brew services start node_exporter
```

Verify with `curl -fsS http://10.254.1.11:9100/metrics` from Mauville. If requests connect but time out after an upgrade, check the macOS firewall entry for the new node_exporter binary.
