# Remote builders

Connect as `aly` through Tailscale SSH to build on the desktops.

| Builder   | Platform         | Jobs per client |
| --------- | ---------------- | --------------- |
| Lavaridge | `x86_64-linux`   | 12              |
| Mossdeep  | `aarch64-darwin` | 4               |
| Fallarbor | `aarch64-darwin` | 2               |

`nix/modules/remote-builds.nix` owns both NixOS and Darwin builder declarations:

- NixOS hosts with `remoteBuilds` use all three builders except themselves. Petalburg builds locally.
- Verdanturf uses all three builders. Fortree, Mossdeep, and Fallarbor build Darwin outputs locally and offload Linux builds to Lavaridge.

Local builds remain enabled. Job limits apply separately to each client. Nix gives Mossdeep twice Fallarbor's scheduling weight for native Darwin builds.

## Determinate Nix Macs

Determinate owns `/etc/nix/nix.conf`, while `darwinModules.nix` manages `/etc/nix/nix.custom.conf` via `determinateNix.customSettings` (including `extra-trusted-users = ["aly"]`). `darwinModules.remoteBuilds` configures `determinateNix.distributedBuilds`, `determinateNix.buildMachines`, `builders-use-substitutes = true`, and `/etc/ssh/ssh_known_hosts`; leave `builders` unset so Nix reads `/etc/nix/machines` by default.

Before switching a Mac that still has a hand-edited `/etc/nix/nix.custom.conf`, diff it against the generated file and move the unmanaged file aside:

```sh
host=$(scutil --get LocalHostName)
nix eval --raw ".#darwinConfigurations.${host}.config.environment.etc.\"nix/nix.custom.conf\".text" | diff -u /etc/nix/nix.custom.conf -
sudo mv /etc/nix/nix.custom.conf /etc/nix/nix.custom.conf.before-nix-darwin
```

On Mossdeep and Fallarbor, run `sudo tailscale set --ssh` for unattended access.

## Verify access

Nix connects from the local daemon as root. Check access from that account, even if SSH already works as your user:

```sh
sudo ssh aly@lavaridge.narwhal-snapper.ts.net true
sudo ssh aly@mossdeep.narwhal-snapper.ts.net true
sudo ssh aly@fallarbor.narwhal-snapper.ts.net true
sudo nix store info --store ssh-ng://aly@lavaridge.narwhal-snapper.ts.net
sudo nix store info --store ssh-ng://aly@mossdeep.narwhal-snapper.ts.net
sudo nix store info --store ssh-ng://aly@fallarbor.narwhal-snapper.ts.net
```

Both NixOS and Darwin clients trust the builders' host keys from `keys/root_<builder>.pub`. Tailscale SSH policy must allow unattended access as `aly`; an interactive approval requirement can block builds.

Inspect the settings read by a fresh root CLI. This does not query the running daemon:

```sh
sudo nix config show | rg '^(builders|builders-use-substitutes) ='
cat /etc/nix/machines
```

Build the desired flake output normally. To require remote execution for an uncached output, add `--max-jobs 0 -L`. The build log should name the remote builder. Already cached outputs do not exercise remote execution.

If a Mac keeps using old settings, check whether its Nix daemon has reloaded the configuration. Any manual restart is a separate, deliberate operation.

## References

- [Nix distributed builds](https://nix.dev/tutorials/nixos/distributed-builds-setup.html)
- [Determinate Nix with nix-darwin](https://docs.determinate.systems/guides/nix-darwin/)
