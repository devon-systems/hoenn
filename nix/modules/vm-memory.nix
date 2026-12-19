_: {
  flake.nixosModules.vmMemory = {
    config,
    lib,
    ...
  }: {
    systemd.oomd.enableUserSlices = true;

    # Keep SSH, Tailscale, and user sessions alive under memory pressure
    # without pinning excess cold page cache, and keep background Comin deploys within VM RAM.
    systemd.services = lib.mkMerge [
      (lib.mkIf (config.services.comin.enable or false) {
        comin = {
          environment.NIX_CONFIG = "eval-cores = 1";
          serviceConfig = {
            IOSchedulingClass = "idle";
            MemoryHigh = "3G";
            Nice = 19;
          };
        };
      })
      (lib.mkIf (config.services.openssh.enable or false) {
        sshd.serviceConfig = {
          ManagedOOMPreference = "avoid";
          MemoryLow = "32M";
          OOMScoreAdjust = -900;
        };
      })
      (lib.mkIf (config.services.tailscale.enable or false) {
        tailscaled.serviceConfig = {
          ManagedOOMPreference = "avoid";
          MemoryLow = "96M";
          OOMScoreAdjust = -900;
        };
      })
    ];

    systemd.slices.user.sliceConfig.MemoryLow = "1G";

    systemd.units = {
      "system.slice.d/90-vm-memory-protect.conf".text = ''
        [Slice]
        MemoryLow=192M
      '';
      "user-.slice.d/90-vm-memory-protect.conf".text = ''
        [Slice]
        MemoryLow=1G
      '';
      "user@.service.d/90-vm-memory-protect.conf".text = ''
        [Service]
        ManagedOOMPreference=avoid
        MemoryLow=1G
        OOMScoreAdjust=-900
      '';
    };
  };
}
