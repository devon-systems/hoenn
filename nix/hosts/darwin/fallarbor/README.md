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

Homebrew provides macmon. Its user LaunchAgent serves metrics on the Hoenn WireGuard address while Aly is logged in. Mauville scrapes it every 15 seconds.

To recreate the agent as Aly, run `/opt/homebrew/bin/macmon serve --install --agent --host 10.254.1.11 --port 9101`. After a Homebrew upgrade, check `curl -fsS http://10.254.1.11:9101/metrics` from Mauville. If requests connect but time out, check macOS Firewall permissions for the new macmon binary.
