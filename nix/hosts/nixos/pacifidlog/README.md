# Pacifidlog

Headless Hetzner auction server for T3 Code development with a Ryzen 5 3600 and 64 GiB of RAM. It boots unattended with BIOS GRUB from unencrypted Btrfs on Samsung NVMe S63CNX0Y527789. Disko targets that drive by EUI. The second NVMe is outside the layout.

Connect with `ssh aly@pacifidlog` over Tailscale or use `ssh aly@88.198.33.49` for key-only access over the public network. Use `t3 service status` to check the user service and `t3 pair` to pair a client.

Comin reconciles `nixosConfigurations.pacifidlog` from Hoenn's master branch.

Alloy sends metrics and journal logs to Mauville over the Hoenn WireGuard network. The SMART exporter monitors both NVMe drives.
