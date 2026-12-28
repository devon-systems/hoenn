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

OpenCode on Mossdeep uses `127.0.0.1:8080` directly. Other hosts use Tailscale Serve for the OpenAI-compatible API. After a fresh Tailscale enrollment, run this once on Mossdeep to persist the tailnet-only proxy.

```sh
sudo tailscale serve --bg --http=8080 --set-path=/v1 http://127.0.0.1:8080/v1
```

## Enrollment

- Add Mossdeep’s user and host SSH public keys as `keys/aly_mossdeep.pub` and `keys/root_mossdeep.pub`, then run `just sops-rekey`. Switch from `opencodeBase` to `opencode` for Kanto and add `kubernetes` and `himalaya`.
- Register Mossdeep’s own Syncthing device and WireGuard peer and provision their secrets before enabling `syncthing` and `wireguardHoenn`.
