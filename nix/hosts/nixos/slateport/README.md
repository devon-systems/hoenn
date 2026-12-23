# Slateport

Headless Framework Laptop for T3 Code development. The Intel i5-1135G7 has 16 GiB of RAM and a 500 GB NVMe. The machine boots unattended from unencrypted Btrfs and stays awake with the lid closed. Keep AC power connected. NetworkManager prefers USB Ethernet and falls back to the shared Wi-Fi profile.

Connect with `ssh aly@slateport`. T3 manages its own user service. Run `t3 service status` to check it and `t3 pair` to pair a client. Access port 3773 over Tailscale.

Comin reconciles `nixosConfigurations.slateport` from Hoenn's master branch.
