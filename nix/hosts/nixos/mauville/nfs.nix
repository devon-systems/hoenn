_: {
  flake.nixosModules.mauville = {
    # Clients connect over Tailscale (100.64.0.0/10), and tailscale0 is already
    # a trusted firewall interface, so NFS stays closed on the physical LAN.
    services.nfs.server = {
      enable = true;
      exports = ''
        /mnt/Storage 100.64.0.0/10(rw,sync,no_subtree_check,no_root_squash,fsid=0)
      '';
    };
  };
}
