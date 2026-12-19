{
  flake.nixosModules.vmMemory = {lib, ...}: {
    documentation.man.cache = {
      # NixOS enables the man-db cache by default; disable it to save VM RAM.
      enable = lib.mkForce false;
      generateAtRuntime = false;
    };

    # Keep Nix downloads and store retention tight on 8 GiB / 150 GiB VMs.
    nix = {
      gc.options = "--delete-older-than 3d";
      settings = {
        download-buffer-size = 128 * 1024 * 1024;
        keep-outputs = false;
      };
    };

    systemd.oomd.enableUserSlices = true;

    # Keep SSH, Tailscale, and the user session manager alive under heavy agent memory pressure
    # without pinning excess cold page cache, and keep background Comin deploys within VM RAM.
    systemd.services = {
      comin = {
        environment.NIX_CONFIG = "eval-cores = 1";
        serviceConfig = {
          IOSchedulingClass = "idle";
          MemoryHigh = "3G";
          Nice = 19;
        };
      };
      sshd.serviceConfig = {
        ManagedOOMPreference = "avoid";
        MemoryLow = "32M";
        OOMScoreAdjust = -900;
      };
      tailscaled.serviceConfig = {
        ManagedOOMPreference = "avoid";
        MemoryLow = "96M";
        OOMScoreAdjust = -900;
      };
    };

    systemd.slices.user.sliceConfig.MemoryLow = "1G";

    systemd.units = {
      "system.slice.d/90-t3code-protect.conf".text = ''
        [Slice]
        MemoryLow=192M
      '';
      "user-1000.slice.d/90-t3code-protect.conf".text = ''
        [Slice]
        MemoryLow=1G
      '';
      "user@1000.service.d/90-t3code-protect.conf".text = ''
        [Service]
        ManagedOOMPreference=avoid
        MemoryLow=1G
        OOMScoreAdjust=-900
      '';
    };
  };
}
