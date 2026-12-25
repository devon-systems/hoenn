# Pacifidlog

Headless Hetzner auction server for T3 Code development with a Ryzen 5 3600 and 64 GiB of RAM. It boots unattended with BIOS GRUB from unencrypted Btrfs on Samsung NVMe S63CNX0Y527789. Root, home, swap and GRUB stay on that drive. The second Samsung NVMe (S675NX0RA07617) holds `/nix` on its own Btrfs filesystem. Disko identifies both drives by EUI.

The second drive reports a SMART reliability warning and 175% endurance used. Boot requires the Nix store. The original `@nix` subvolume on the root drive is a point-in-time fallback for the pre-migration generation. It does not receive subsequent updates. A fresh Disko install does not create this fallback.

Connect with `ssh aly@pacifidlog` over Tailscale or use `ssh aly@88.198.33.49` for key-only access over the public network. Use `t3 service status` to check the user service and `t3 pair` to pair a client.

Comin reconciles `nixosConfigurations.pacifidlog` from Hoenn's master branch.

Alloy sends metrics and journal logs to Mauville over the Hoenn WireGuard network. The SMART exporter monitors both NVMe drives.
