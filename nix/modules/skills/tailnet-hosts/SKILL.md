---
name: tailnet-hosts
description: Reference for Aly's Tailscale hosts, hardware, uptime, and compute offloading rules. Use when connecting over Tailscale SSH, inspecting another machine, or choosing a host for long or heavy jobs.
---

# Tailnet hosts

All hosts live on `narwhal-snapper.ts.net` and resolve over Tailscale by short name or `<host>.narwhal-snapper.ts.net`. SSH as `aly@<host>`, or `root@<host>` on Linux when needed.

| Host         | Class   | OS     | Specs           | Uptime          | Role                                                       |
| ------------ | ------- | ------ | --------------- | --------------- | ---------------------------------------------------------- |
| `lavaridge`  | desktop | NixOS  | 16c/32t, 64G    | Always on       | `x86_64-linux` Nix builder, local Lemonade inference       |
| `petalburg`  | desktop | NixOS  | 6c/12t, 32G     | Always on       | Primary desktop, Incus host for `dewford` and `oldale`     |
| `fallarbor`  | desktop | macOS  | M4 10c, 16G     | Always on       | Mac mini, `aarch64-darwin` Nix builder                     |
| `dewford`    | vm      | NixOS  | 4 vCPU, 8G      | With hypervisor | Incus dev VM on `petalburg`                                |
| `oldale`     | vm      | NixOS  | 4 vCPU, 8G      | With hypervisor | Incus dev VM on `petalburg`                                |
| `slateport`  | devbox  | NixOS  | 4c/8t, 16G      | Always on       | Headless Framework T3 Code devbox                          |
| `pacifidlog` | devbox  | NixOS  | 6c/12t, 64G     | Always on       | Hetzner T3 Code devbox, `/nix` on the worn NVMe            |
| `fortree`    | laptop  | macOS  | M5 Pro 18c, 24G | Intermittent    | Sleeps when closed                                         |
| `verdanturf` | laptop  | macOS  | A18 Pro 6c, 8G  | Intermittent    | Sleeps when closed                                         |
| `lilycove`   | laptop  | NixOS  | 10c/20t, 16G    | Intermittent    | Sleeps when closed                                         |
| `rustboro`   | laptop  | Ubuntu | 4c/8t, 8G       | Intermittent    | Sleeps when closed                                         |
| `mauville`   | server  | NixOS  | 4c/4t, 16G      | Always on       | Home k3s, household services, backups, telemetry           |
| `sunnyshore` | server  | NixOS  | 1 vCPU, 8G      | Always on       | Production k3s server, Hoenn WireGuard hub                 |
| `canalave`   | server  | NixOS  | 1 vCPU, 8G      | Always on       | Production k3s agent, Grafana and observability            |
| `olivine`    | server  | NixOS  | 1 vCPU, 4G      | Always on       | Homelab k3s server, public ingress, observability          |
| `goldenrod`  | server  | NixOS  | 6c/12t, 32G     | Always on       | Homelab k3s worker, media, NFS, Garage, storage            |
| `vermilion`  | server  | NixOS  | 16c/32t, 128G   | Always on       | Shared k3s and inference server: Ollama, Lemonade, ComfyUI |

## Heavy or long jobs

- Default to `lavaridge` for heavy Linux work and `fallarbor` for unattended macOS work. On `lavaridge`, unified memory is shared with local Lemonade inference. Use `petalburg` only as a secondary Linux fallback.
- Keep general compute off all `server` rows, including `vermilion`, and avoid long unattended jobs on `vm` and `laptop` rows.
- Nix builds already offload to `lavaridge` and `fallarbor` via `remoteBuilds`. Run long non-Nix SSH jobs inside `tmux` or `systemd-run --user` and remove `/tmp` scratch files when done.
