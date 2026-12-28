# Remote builders

Connect as `aly` through Tailscale SSH to build on either desktop. Tailscale SSH is enabled on both desktops.

| Builder   | Platform         | Jobs per client |
| --------- | ---------------- | --------------- |
| Lavaridge | `x86_64-linux`   | 12              |
| Fallarbor | `aarch64-darwin` | 2               |

`nix/modules/remote-builds.nix` owns both NixOS and Darwin builder declarations:

- NixOS clients (`lilycove`, `mauville`, `dewford`, `oldale`) use both builders; `lavaridge` uses `fallarbor`. `petalburg` builds locally without remote builders.
- Darwin clients write `/etc/nix/machines` and `/etc/ssh/ssh_known_hosts` via `darwinModules.remoteBuilds`. `verdanturf` uses both builders; `fortree`, `mossdeep`, and `fallarbor` use `lavaridge` only.

Local builds remain enabled. Job limits apply separately to each client. These are native builds on a remote machine, so request an output for the builder's platform.

## Determinate Nix Macs

The Macs' Nix configuration stays unmanaged (`nix.enable = false`), and `darwinModules.remoteBuilds` manages `/etc/nix/machines` and `/etc/ssh/ssh_known_hosts` directly. Determinate Nix reads `/etc/nix/machines` via Nix's default `builders = @/etc/nix/machines` setting.

In `/etc/nix/nix.custom.conf`, remove any manual `builders =` line so `/etc/nix/machines` takes effect, and keep:

```ini
builders-use-substitutes = true
```

Keep Fallarbor's existing `extra-trusted-users = aly` setting for trusted remote builds. Preserve each Mac's existing cache and trust settings and leave `/etc/nix/nix.conf` under Determinate's control.

## Verify access

Nix connects from the local daemon as root. Check access from that account, even if SSH already works as your user:

```sh
sudo ssh aly@lavaridge.narwhal-snapper.ts.net true
sudo ssh aly@fallarbor.narwhal-snapper.ts.net true
sudo nix store info --store ssh-ng://aly@lavaridge.narwhal-snapper.ts.net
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
