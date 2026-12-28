# hoenn

Nix configuration for personal machines and household services. Hoenn manages NixOS, nix-darwin, Home Manager, system-manager, and my k3s cluster.

See also [Johto](https://github.com/devon-systems/johto) for the homelab, [Sinnoh](https://github.com/devon-systems/sinnoh) for production services, and [Kanto](https://github.com/devon-systems/kanto) for shared inference.

## Architecture

| Host                                                      | Platform                | Flake output                      |
| --------------------------------------------------------- | ----------------------- | --------------------------------- |
| [`lavaridge`](nix/hosts/nixos/lavaridge/README.md)        | NixOS                   | `nixosConfigurations.lavaridge`   |
| [`lilycove`](nix/hosts/nixos/lilycove/README.md)          | NixOS                   | `nixosConfigurations.lilycove`    |
| [`mauville`](nix/hosts/nixos/mauville/README.md)          | NixOS                   | `nixosConfigurations.mauville`    |
| [`pacifidlog`](nix/hosts/nixos/pacifidlog/README.md)      | NixOS                   | `nixosConfigurations.pacifidlog`  |
| [`petalburg`](nix/hosts/nixos/petalburg/README.md)        | NixOS                   | `nixosConfigurations.petalburg`   |
| [`slateport`](nix/hosts/nixos/slateport/README.md)        | NixOS                   | `nixosConfigurations.slateport`   |
| [`rustboro`](nix/hosts/system-manager/rustboro/README.md) | Ubuntu (system-manager) | `systemConfigs.rustboro`          |
| [`fallarbor`](nix/hosts/darwin/fallarbor/README.md)       | nix-darwin              | `darwinConfigurations.fallarbor`  |
| [`fortree`](nix/hosts/darwin/fortree/README.md)           | nix-darwin              | `darwinConfigurations.fortree`    |
| [`mossdeep`](nix/hosts/darwin/mossdeep/README.md)         | nix-darwin              | `darwinConfigurations.mossdeep`   |
| [`verdanturf`](nix/hosts/darwin/verdanturf/README.md)     | nix-darwin              | `darwinConfigurations.verdanturf` |
| [`dewford`](nix/hosts/nixos/dewford/README.md)            | NixOS VM                | `nixosConfigurations.dewford`     |
| [`oldale`](nix/hosts/nixos/oldale/README.md)              | NixOS VM                | `nixosConfigurations.oldale`      |

Mauville is the k3s server and runs household services and backups. Internal cluster traffic uses the `hoenn` WireGuard interface. Homebridge uses Mauville's home LAN for HomeKit discovery. Mauville also collects desktop metrics and logs for Grafana on Sinnoh's Canalave host.

Comin reconciles host configurations from `master`. Flux reconciles the Kubernetes resources in `k8s/flux-system/` from the same branch.

The Hoenn WireGuard peer inventory and reusable modules live in [wg-hoenn](https://github.com/devon-systems/wg-hoenn). This repository keeps its private keys and host firewall policy. After changing the shared inventory, update the `wg-hoenn` input in both Hoenn and Sinnoh.

## Repository layout

```text
nix/
├── hosts/<platform>/  Host configuration and hardware state
├── modules/           One module per feature
├── devShells.nix      Development tools
└── treefmt.nix        Formatting and linting
k8s/                  Flux and application manifests
secrets/              SOPS-encrypted host secrets
keys/                 Public SOPS recipients
docs/                 Host and cluster runbooks
scripts/              Maintenance tools
```

`flake.nix` recursively imports the Nix files under `nix/`. Kubernetes secrets live in `k8s/secrets/`.

Keep each feature's platform implementations together. For example, [`nix.nix`](nix/modules/nix.nix) exports `nixosModules.nix`, `darwinModules.nix`, and `systemModules.nix`, while [`fish.nix`](nix/modules/fish.nix) exports `nixosModules.fish`, `darwinModules.fish`, and `homeModules.fish`. Use a feature directory when a module needs extra files. Select modules directly in each host's `default.nix`.

## Development

Enter the pinned development shell with `nix develop`, or run `direnv allow` to load it automatically. Then run:

```sh
nix fmt
nix flake check
```

Build every output affected by your change. For example:

```sh
nix build .#nixosConfigurations.<host>.config.system.build.toplevel
nix build .#darwinConfigurations.verdanturf.config.system.build.toplevel
nix build .#systemConfigs.rustboro
```

Shared validation and metrics helpers come from the pinned dvnpkgs input.

After Kubernetes changes, run `just check-k8s`. Run `just` to list the other maintenance commands.

## Deployment

Commit and push validated changes, then let Comin and Flux reconcile `master`. On Ubuntu hosts managed with `system-manager`, apply changes with `sudo system-manager switch --flake github:devon-systems/hoenn#<host>`. Run `just flux-status` to inspect the cluster through the `hoenn` context. Renovate merges routine dependency updates after the required checks pass.

See [cluster operations](docs/kubernetes.md) for bootstrap, backups, Homebridge, Tailscale access, and update procedures. The [development VM runbook](docs/development-vms.md) covers NixOS Incus guests managed with Home Manager. The [observability runbook](https://github.com/devon-systems/infra/blob/master/docs/observability.md) covers metrics and logs. Desktop shortcuts are in the [Niri keyboard reference](nix/modules/niri/README.md).

## Secrets

Run `just sops-bootstrap` once per machine to derive your local age key from your SSH key. Then edit secrets with SOPS:

```sh
just sops-edit tailscale.yaml
just sops-edit k8s/secrets/tailscale-operator-values.sops.yaml
```

After changing `keys/`, run `just sops-rekey`. Commit `.sops.yaml` and all re-encrypted files together. Never commit decrypted secrets or private keys.

This project is available under the [MIT License](LICENSE.md).
